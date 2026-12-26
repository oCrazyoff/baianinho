class_name MatchServer
extends RefCounted
## Quem manda na partida online: valida o que cada um pede, roda a física e as regras e
## avisa todo mundo. Código puro (sem rede e sem nós): recebe mensagens em `handle`,
## anda com `tick` e fala por `out`. Hoje roda no aparelho de quem criou a sala; o mesmo
## código serve para um servidor Godot sem tela.
##
## Cada pessoa tem um assento (1 = quem criou). `slots` diz quem joga em cada posição,
## na ordem dos turnos (A1, B1, A2, B2); 0 = bot. No torneio (`cup_on`) são 4 ou 8 vagas, e as
## partidas correm em outros MatchServer, um por confronto (CupServer). Quem está em `seats` mas não
## em `slots` só assiste. Quem cai é jogado por um bot até voltar.

enum Step { LOBBY, HUMAN, BOT, ROLLING, PAUSE, OVER, VOTE, CUP }

const C = preload("res://simulation/constants.gd")
const TURN_TIME: float = 75.0 # depois disso um bot taca no lugar
const TURN_WARNING: float = 15.0
const OFFLINE_WAIT: float = 12.0 # quem caiu na própria vez tem esse tempo para voltar
const OFFLINE_LIMIT: float = 85.0 # no 1v1, sumir por tanto tempo é desistir
const BOT_WALK: float = 2.0 # para o personagem chegar até a bola na tela
const BOT_REACT: float = 6.0 # a mais, se alguém tiver carta contra o bot
const BOT_PULL: float = 0.7
const BOT_SHOW: float = 5.0 # por carta do começo da vez: o aviso e o efeito dela na mesa aparecem antes da tacada
const BOT_THINK: int = 12 # passos da simulação por vez: o bot pensa sem travar a tela de quem criou a sala
const STEAL_TIME: float = 15.0 # para escolher a carta da Mão Leve; depois disso o jogo sorteia
const VOTE_TIME: float = 25.0 # quem não vota até aqui fica com a tacada de ouro
const BOT_VOTE: float = 1.8
const VOTE_SHOW: float = 1.6 # para ler os votos antes de seguir
const SETTLE: float = 0.35 # a tela dos outros está um tiquinho atrás
const RESULT_PAUSE: float = 1.3
const RESULT_PAUSE_LONG: float = 2.2

## func(seat: int, message: Dictionary) -> void
var out: Callable
var seats: Dictionary = {} # assento -> {"name", "level", "title", "character", "online", "away"}
var slots: Array[int] = [1, 0]
var map: String = "neon"
var difficulty: int = 1
var cards_on: bool = true
var balls: int = 7 # de cada lado, além da 8
var cup_on: bool = false
var cup: CupServer # o torneio em andamento
## Campeonato no próprio aparelho, uma pessoa contra bots: sem relógio na vez, e as cartas são as do nível dela.
var solo: bool = false
## Numa mesa de torneio: quem é quem (Cup.entrants) e o número da partida.
var in_cup: bool = false
var faces: Array[Dictionary] = []
var first_game: int = 0
var step: int = Step.LOBBY
var state: MatchState

var _rng := RandomNumberGenerator.new()
var _time: float = 0.0 # tempo na etapa atual
var _clock: float = 0.0 # tempo da partida inteira: vai no "start", para quem volta ver o relógio certo
var _wait: float = 0.0
var _warned: bool = false
var _events: Array[Dictionary] = []
var _params: ShotParams
var _ticks: int = 0
var _replay: Dictionary = {} # posição na mesa -> estado de antes da tacada que está rolando
var _shot_message: Dictionary = {}
var _still: float = 0.0
var _stealing: Dictionary = {} # posição na mesa -> há quanto tempo escolhe o que roubar
var _bot_shot: Dictionary = {}
var _bot_plan: BotPlayer.Plan # null = já escolheu
var _bot_pulled: bool = false
var _votes: Array[int] = []
var _games: int = 0


func _init(p_out: Callable, seed_value: int) -> void:
	out = p_out
	_rng.seed = seed_value


# --- sala ---------------------------------------------------------------------------

func in_match() -> bool:
	return step != Step.LOBBY


func humans() -> int:
	return seats.size()


## Chama com a lista de assentos conectados quando alguém entra, sai ou cai.
func set_online(seat: int, online: bool) -> void:
	if not seats.has(seat):
		return
	if cup != null:
		cup.set_online(seat, online)
		return
	var s: Dictionary = seats[seat]
	if bool(s["online"]) == online:
		return
	s["online"] = online
	s["away"] = 0.0
	if in_match() and step != Step.OVER:
		_all({"type": "note", "text": "%s voltou!" % s["name"] if online else "%s perdeu a conexão" % s["name"]})
	if step == Step.LOBBY:
		_send_room()


## Saiu de vez.
func remove(seat: int) -> void:
	if not seats.has(seat):
		return
	var left_name: String = seats[seat]["name"]
	seats.erase(seat)
	_votes.erase(seat)
	var slot: int = slots.find(seat)
	if slot >= 0:
		slots[slot] = 0
	if step == Step.LOBBY:
		_send_room()
		return
	if cup != null:
		cup.remove(seat, left_name)
	if not in_cup: # no torneio quem avisa é a sala
		_all({"type": "note", "text": "%s saiu" % left_name})
	if cup != null or (in_cup and step == Step.OVER):
		return
	if step == Step.OVER:
		to_lobby()
		return
	if slot < 0:
		return
	if slots.size() == 2:
		_forfeit(1 - slot, "%s saiu da partida" % left_name)
	else:
		state.players[slot]["is_bot"] = true
		if step == Step.HUMAN and state.turn_index == slot:
			_start_bot(false)


func to_lobby() -> void:
	step = Step.LOBBY
	state = null
	if cup != null:
		_games = cup.games
		cup = null
		for seat: int in seats.keys(): # quem sumiu no meio do torneio perde o lugar
			if not bool(seats[seat]["online"]):
				seats.erase(seat)
				slots[slots.find(seat)] = 0
	_send_room()


## Quantos jogam: 2 ou 4, ou 4 e 8 no torneio. Não dá para tirar gente da sala com uma sala menor.
func set_size(n: int, p_cup: bool = false) -> bool:
	if step != Step.LOBBY or n not in ([4, 8] if p_cup else [2, 4]) or n < humans():
		return false
	cup_on = p_cup
	var people: Array[int] = []
	for s: int in slots:
		if s > 0:
			people.append(s)
	if n < slots.size():
		slots.clear()
		slots.append_array(people)
	while slots.size() < n:
		slots.append(0)
	_send_room()
	return true


## Troca dois lugares da sala (para montar as duplas).
func swap_slots(a: int, b: int) -> void:
	if step != Step.LOBBY or a < 0 or b < 0 or a >= slots.size() or b >= slots.size():
		return
	var t: int = slots[a]
	slots[a] = slots[b]
	slots[b] = t
	_send_room()


func set_options(p_map: String, p_cards_on: bool, p_difficulty: int, p_balls: int = 7) -> void:
	map = p_map
	cards_on = p_cards_on
	difficulty = clampi(p_difficulty, 0, 2)
	balls = clampi(p_balls, 3, 7)
	if step == Step.LOBBY:
		_send_room()


## Quem ainda está com o deck aberto (nomes). Com cartas, a partida espera todos fecharem.
func open_decks() -> Array[String]:
	var out_names: Array[String] = []
	for s: Dictionary in seats.values() if cards_on else []:
		if not Deck.is_closed(s["deck"]):
			out_names.append(s["name"])
	return out_names


func start() -> bool:
	if step not in [Step.LOBBY, Step.OVER] or humans() == 0 or not open_decks().is_empty():
		return false
	if cup_on:
		step = Step.CUP
		cup = CupServer.new(out, seats, _roster(), {"map": map, "cards": cards_on, "difficulty": difficulty, "balls": balls, "solo": solo}, _games + 1, int(_rng.randi()))
		cup._tell()
		return true
	if in_cup:
		_games = first_game
	_votes.clear()
	var looks: Array[Dictionary] = _roster()
	var players: Array[Dictionary] = []
	for i: int in slots.size():
		players.append({"name": looks[i]["name"], "side": i % 2, "is_bot": slots[i] == 0, "difficulty": difficulty})
	state = MatchState.create(players, balls)
	state.turn_index = _games % slots.size() # na revanche a saída é do outro lado
	_games += 1
	_clock = 0.0
	if cards_on:
		var decks: Array = []
		var perks: Array = []
		var powers: Array[String] = [] # dos bots: os que alguém da sala já ganhou
		for s: Dictionary in seats.values():
			for id: String in Story.powers_at(s["story"]):
				if not id in powers:
					powers.append(id)
		var best: int = 0 # os bots montam o deck com as cartas de quem está mais longe na história
		for s: Dictionary in seats.values():
			best = maxi(best, int(s["story"]))
		for i: int in players.size():
			decks.append(Deck.random(Story.cards_at(best), _rng) if slots[i] == 0 else seats[slots[i]]["deck"])
			perks.append({"power": powers[_rng.randi_range(0, powers.size() - 1)] if slots[i] == 0 else seats[slots[i]]["power"], "plan": solo and slots[i] == 0})
		CardSystem.setup(state, decks, perks, int(_rng.randi()))
	for seat: int in seats:
		_send_start(seat)
	_begin_turn()
	return true


## Quem está em cada posição, com um personagem diferente para cada bot.
func _roster() -> Array[Dictionary]:
	var used: Array[int] = []
	for s: Dictionary in seats.values():
		used.append(int(s["character"]))
	var list: Array[Dictionary] = []
	for i: int in slots.size():
		if slots[i] > 0:
			var s: Dictionary = seats[slots[i]]
			list.append({"seat": slots[i], "name": s["name"], "level": s["level"], "title": s["title"], "character": s["character"], "outfit": s.get("outfit", {}), "online": s["online"], "power": s["power"], "deck_ok": Deck.is_closed(s["deck"])})
			continue
		if in_cup:
			list.append({"seat": 0, "name": faces[i]["name"], "level": 0, "title": "", "character": faces[i]["character"], "outfit": faces[i]["outfit"], "online": true, "power": ""})
			continue
		var c: int = 0
		while c in used:
			c += 1
		used.append(c)
		list.append({"seat": 0, "name": "%s (Bot)" % CharacterPresets.get_look(c)["name"], "level": 0, "title": "", "character": c, "outfit": {}, "online": true, "power": ""})
	return list


func _send_room() -> void:
	for seat: int in seats:
		out.call(seat, {"type": "room", "you": slots.find(seat), "host": seat == 1, "players": _roster(),
			"map": map, "cards": cards_on, "difficulty": difficulty, "balls": balls, "cup": cup_on})


func _send_start(seat: int) -> void:
	var me: int = slots.find(seat)
	out.call(seat, {"type": "start", "game": _games, "you": me, "players": _roster(), "map": map, "balls": balls, "clock": _clock, "state": NetProtocol.pack_state(state, me)})


## Alguém voltou (ou perdeu mensagens): manda tudo de novo.
func _sync(seat: int) -> void:
	if step == Step.LOBBY:
		_send_room()
		return
	if cup != null:
		cup.sync(seat)
		return
	if step == Step.ROLLING:
		_send_rolling(seat)
		return
	_send_start(seat)
	if step == Step.OVER:
		out.call(seat, _result_message(seat, {"game_over": true, "winner_side": state.winner_side, "message": "Fim de jogo"}, state.turn_index))
	elif step in [Step.HUMAN, Step.BOT]:
		_send_turn(seat, [])
	elif step == Step.VOTE:
		_send_golden(seat)


## Bolas rolando: manda a mesa de antes e a tacada, para a pessoa ver a jogada inteira.
## O resultado e a próxima vez chegam depois, como sempre.
func _send_rolling(seat: int) -> void:
	var me: int = slots.find(seat)
	out.call(seat, {"type": "start", "game": _games, "you": me, "players": _roster(), "map": map, "balls": balls, "clock": _clock, "state": _replay[me], "rolling": true})
	out.call(seat, _shot_message)
	if me >= 0:
		_send_cards(me) # as cartas jogadas depois da tacada


func sync_all() -> void:
	for seat: int in seats:
		_sync(seat)


func _all(message: Dictionary, except: int = 0) -> void:
	for seat: int in seats:
		if seat != except:
			out.call(seat, message)


# --- mensagens dos jogadores ------------------------------------------------------------

func handle(seat: int, d: Dictionary) -> void:
	var type: String = NetProtocol.text(d, "type")
	if type == "hello":
		_hello(seat, d)
		return
	if not seats.has(seat):
		return
	if cup != null and type != "leave":
		cup.handle(seat, type, d)
		return
	var me: int = slots.find(seat)
	match type:
		"sync":
			_sync(seat)
		"profile":
			_change_profile(seat, d)
		"leave":
			remove(seat)
		"aim":
			if step == Step.HUMAN and me == state.turn_index:
				var a: Dictionary = NetProtocol.read_shot(d)
				var msg: Dictionary = NetProtocol.pack_shot(a["angle"], a["power"], a["spin"], a["elevation"])
				msg["type"] = "aim"
				_all(msg, seat)
		"place":
			if step == Step.HUMAN and me == state.turn_index:
				if state.place_cue(NetProtocol.read_cue(d)):
					_all(_cue_place("place"), seat)
				else:
					_sync(seat)
		"shot":
			var shot: Dictionary = NetProtocol.read_shot(d)
			var placed: bool = not d.has("cx") or not in_match() or not state.cue_free or step != Step.HUMAN \
				or me != state.turn_index or state.place_cue(NetProtocol.read_cue(d))
			if placed and step == Step.HUMAN and me == state.turn_index and float(shot["power"]) >= C.MIN_POWER:
				_shoot(shot)
			else:
				_sync(seat) # a tela dele estava atrasada
		"play_card":
			_play_card(me, d)
		"power":
			_use_power(me)
		"sell_card":
			_sell_card(me, d)
		"steal":
			if NetProtocol.text(d, "id") != "":
				_steal(me, NetProtocol.text(d, "id"))
		"golden_vote":
			if step == Step.VOTE and GoldenShot.vote(state, me, bool(d.get("gold") if d.get("gold") is bool else true)):
				_send_golden()
		"rematch":
			_vote(seat)


## Onde a branca está, para as outras telas.
func _cue_place(type: String) -> Dictionary:
	var p: Vector2 = state.ball(0).pos
	return {"type": type, "cx": p.x, "cy": p.y}


func _hello(seat: int, d: Dictionary) -> void:
	if NetProtocol.integer(d, "v") != NetProtocol.VERSION:
		out.call(seat, {"type": "refused", "reason": "version", "v": NetProtocol.VERSION})
		return
	if seats.has(seat):
		set_online(seat, true)
		_sync(seat) # voltou: recebe tudo de novo
		return
	if in_match():
		out.call(seat, {"type": "refused", "reason": "in_match"})
		return
	if not 0 in slots:
		if slots.size() == (8 if cup_on else 4):
			out.call(seat, {"type": "refused", "reason": "room_full"})
			return
		slots.resize(slots.size() * 2) # chegou o terceiro: vira 2v2 (ou o quinto no torneio: vira 8)
	seats[seat] = {
		"name": _free_name(NetProtocol.text(d, "name", 16)),
		"level": clampi(NetProtocol.integer(d, "level", 1), 1, 999),
		"title": _known_title(NetProtocol.text(d, "title")),
		"character": clampi(NetProtocol.integer(d, "character"), 0, CharacterPresets.PRESETS.size() - 1),
		"story": maxi(NetProtocol.integer(d, "story"), 0),
		"power": CardLibrary.FIRST_POWER,
		"deck": [] as Array[String],
		"outfit": CharacterKit.sanitize(NetProtocol.dict(d, "outfit")),
		"online": true,
		"away": 0.0,
	}
	_set_power(seat, d)
	_set_deck(seat, d)
	if not seat in slots:
		slots[slots.find(0)] = seat
	_send_room()


## Só entra o id de um título que existe: é texto de fora, e os outros vão ler.
static func _known_title(id: String) -> String:
	return id if Titles.text(id) != "" else ""


## Trocou o nome ou o personagem na sala. No meio da partida não vale.
func _change_profile(seat: int, d: Dictionary) -> void:
	if step != Step.LOBBY:
		return
	seats[seat]["name"] = _free_name(NetProtocol.text(d, "name", 16), seat)
	seats[seat]["character"] = clampi(NetProtocol.integer(d, "character"), 0, CharacterPresets.PRESETS.size() - 1)
	if d.has("power"):
		_set_power(seat, d)
	if d.has("deck"):
		_set_deck(seat, d)
	if d.has("outfit"):
		seats[seat]["outfit"] = CharacterKit.sanitize(NetProtocol.dict(d, "outfit"))
	_send_room()


## Cada um usa os poderes que já ganhou na história (pedido do dono); outro vira o primeiro.
func _set_power(seat: int, d: Dictionary) -> void:
	var id: String = NetProtocol.text(d, "power")
	seats[seat]["power"] = id if id in Story.powers_at(seats[seat]["story"]) else CardLibrary.FIRST_POWER


## O deck da pessoa, só com o que ela liberou na história e dentro das regras. O que sai deixa o deck aberto.
func _set_deck(seat: int, d: Dictionary) -> void:
	seats[seat]["deck"] = Deck.clean(NetProtocol.list(d, "deck"), Story.cards_at(seats[seat]["story"]))


## Dois com o mesmo nome confundem o placar: o segundo ganha um número.
func _free_name(wanted: String, mine: int = 0) -> String:
	var base: String = wanted if wanted != "" else "Jogador"
	var taken: Array[String] = []
	for seat: int in seats:
		if seat != mine:
			taken.append(seats[seat]["name"])
	var result: String = base
	var n: int = 2
	while result in taken:
		result = "%s %d" % [base, n]
		n += 1
	return result


func _play_card(me: int, d: Dictionary) -> void:
	if me < 0 or step not in [Step.HUMAN, Step.BOT, Step.ROLLING, Step.PAUSE]:
		return
	var index: int = NetProtocol.integer(d, "index", -1)
	var hand: Array[String] = CardSystem.hand(state, me)
	if index < 0 or index >= hand.size() or hand[index] != NetProtocol.text(d, "id"):
		_send_cards(me)
		return
	# Entre uma vez e outra só valem as cartas que valeriam na vez do inimigo
	var effect: CardEffect = CardLibrary.get_card(hand[index]).effect
	if step == Step.PAUSE and (not effect.can_react() or effect.changes_table()):
		return
	var enemy: int = NetProtocol.integer(d, "enemy", -1)
	if enemy >= 0 and not enemy in CardSystem.enemies(state, me):
		_send_cards(me)
		return
	if CardLibrary.get_card(hand[index]).effect.random_enemy():
		enemy = -1 # quem sorteia é o servidor
	enemy = CardSystem.victim(state, me, index, enemy)
	var balls: Array[int] = []
	for v: Variant in NetProtocol.list(d, "balls"):
		balls.append(int(v) if v is float or v is int else -1)
	if balls.is_empty() and effect.needs_balls() > 0:
		_send_cards(me)
		return
	var id: String = CardSystem.play(state, me, index, NetProtocol.integer(d, "pocket", -1), enemy, balls)
	if id == "":
		_send_cards(me)
		return
	_tell_play()
	if step == Step.BOT:
		_start_bot(false, 1) # mudou a mesa dele: ele repensa a tacada, depois do aviso da carta


func _sell_card(me: int, d: Dictionary) -> void:
	if me < 0 or not in_match() or step == Step.OVER:
		return
	var index: int = NetProtocol.integer(d, "index", -1)
	var id: String = NetProtocol.text(d, "id")
	var hand: Array[String] = CardSystem.hand(state, me)
	var gain: int = 0
	if step == Step.HUMAN and index >= 0 and index < hand.size() and hand[index] == id:
		gain = CardSystem.sell(state, me, index)
	if gain == 0:
		_send_cards(me)
		return
	for seat: int in seats:
		if seat == slots[me]:
			out.call(seat, {"type": "sold", "id": id, "chalk": gain})
		else:
			out.call(seat, {"type": "note", "text": "%s vendeu uma carta por %d de giz" % [state.players[me]["name"], gain]})
		out.call(seat, {"type": "card", "play": {}, "state": NetProtocol.pack_state(state, slots.find(seat))})


func _use_power(me: int) -> void:
	if me < 0 or step != Step.HUMAN or CardSystem.use_power(state, me) == "":
		if me >= 0 and in_match() and step != Step.OVER:
			_send_cards(me)
		return
	_tell_play()


## Conta para todos a carta ou o poder que acabou de ser usado. A defesa, só para o time dela.
func _tell_play() -> void:
	for seat: int in seats:
		if CardSystem.is_secret_play(state, state.last_play, slots.find(seat)):
			continue
		out.call(seat, {"type": "card", "play": state.last_play, "state": NetProtocol.pack_state(state, slots.find(seat))})


## A carta não valeu: devolve a mão certa.
func _send_cards(me: int) -> void:
	out.call(slots[me], {"type": "card", "play": {}, "state": NetProtocol.pack_state(state, me)})


func _vote(seat: int) -> void:
	if step != Step.OVER or in_cup or seat in _votes:
		return
	_votes.append(seat)
	var waiting: int = 0
	for s: int in seats:
		if bool(seats[s]["online"]) and not s in _votes:
			waiting += 1
	if waiting == 0 and slots.size() == 2 and 0 in slots:
		to_lobby() # o outro foi embora: volta para a sala, para chamar mais alguém
	elif waiting == 0:
		start()
	else:
		_all({"type": "note", "text": "%s quer revanche!" % seats[seat]["name"]}, seat)


# --- partida ------------------------------------------------------------------------------

## Avança o tempo. Chamado a cada passo da física (1/120 s).
func tick(dt: float = C.TICK_DT) -> void:
	if step == Step.CUP:
		cup.tick(dt)
		if cup.finished:
			to_lobby()
		return
	if step in [Step.LOBBY, Step.OVER]:
		return
	_time += dt
	_clock += dt
	if _check_away(dt):
		return
	if _check_steals(dt) and step == Step.BOT:
		_time -= dt # o bot espera
	match step:
		Step.HUMAN:
			var s: Dictionary = seats[slots[state.turn_index]]
			if float(s["away"]) > OFFLINE_WAIT or (_time > TURN_TIME and not solo):
				_start_bot(false)
			elif not solo and not _warned and _time > TURN_TIME - TURN_WARNING:
				_warned = true
				_all({"type": "note", "text": "%s tem %d segundos para tacar" % [s["name"], int(TURN_WARNING)]})
		Step.BOT:
			if _bot_plan != null:
				_think()
			elif not _bot_pulled and _time > _wait - BOT_PULL:
				_bot_pulled = true
				_send_bot_aim(float(_bot_shot["angle"]), float(_bot_shot["power"]))
			elif _time > _wait:
				_shoot({"angle": _bot_shot["angle"], "power": _bot_shot["power"], "spin": Vector2.ZERO, "elevation": 0.0})
		Step.ROLLING:
			_ticks += 1
			if _still > 0.0 or not PhysicsStep.tick(state.balls, _events, _params) or _ticks > C.MAX_SIM_TICKS:
				_still += dt
				if _still > SETTLE:
					_finish()
		Step.PAUSE:
			if _time > _wait:
				_begin_turn()
		Step.VOTE:
			_tick_vote(dt)


## Conta quanto tempo cada um está fora. true = a partida acabou por isso.
func _check_away(dt: float) -> bool:
	for seat: int in seats:
		var s: Dictionary = seats[seat]
		if bool(s["online"]):
			continue
		s["away"] = float(s["away"]) + dt
		if slots.size() == 2 and float(s["away"]) > OFFLINE_LIMIT and seat in slots:
			_forfeit(1 - slots.find(seat), "%s não voltou" % s["name"])
			return true
	return false


## Quem demora para escolher a carta roubada leva uma qualquer. true = alguém ainda escolhe.
func _check_steals(dt: float) -> bool:
	var waiting: bool = false
	for i: int in slots.size():
		if CardSystem.stealing_from(state, i) < 0:
			_stealing.erase(i)
			continue
		_stealing[i] = float(_stealing.get(i, 0.0)) + dt
		if _stealing[i] > STEAL_TIME or _is_away(i):
			_steal(i, "")
		else:
			waiting = true
	return waiting


func _steal(me: int, id: String) -> void:
	if me < 0 or not in_match() or step == Step.OVER:
		return
	var from: int = CardSystem.stealing_from(state, me)
	if from < 0:
		return
	var got: String = CardSystem.steal(state, me, id)
	for i: int in slots.size():
		if slots[i] > 0:
			_send_cards(i)
	if got != "":
		for seat: int in seats:
			if me == from and slots[me] != seat:
				continue # Carta na Manga: qual foi é segredo
			out.call(seat, {"type": "stole", "player": me, "from": from, "id": got})


func _is_away(player: int) -> bool:
	return slots[player] == 0 or not bool(seats[slots[player]]["online"])


# A 8 caiu antes da hora: todos votam entre acabar e a tacada de ouro (GoldenShot).

func _start_vote() -> void:
	step = Step.VOTE
	_time = 0.0
	_still = 0.0
	_send_golden()


func _tick_vote(dt: float) -> void:
	if GoldenShot.all_voted(state):
		_still += dt
		if _still > VOTE_SHOW:
			_close_vote()
		return
	var changed: bool = false
	for i: int in slots.size():
		if slots[i] == 0:
			changed = _time > BOT_VOTE + i * 0.4 and GoldenShot.vote(state, i, GoldenShot.bot_vote(state, i, _rng)) or changed
		elif _time > VOTE_TIME or float(seats[slots[i]]["away"]) > OFFLINE_WAIT:
			changed = GoldenShot.vote(state, i, true) or changed
	if changed:
		_send_golden()


func _close_vote() -> void:
	var result: Dictionary = GoldenShot.close_vote(state, _rng)
	if result.is_empty():
		_begin_turn()
		return
	step = Step.OVER
	for seat: int in seats:
		out.call(seat, _result_message(seat, result, state.turn_index))


func _send_golden(only: int = 0) -> void:
	for seat: int in seats:
		if only in [0, seat]:
			out.call(seat, {"type": "golden", "state": NetProtocol.pack_state(state, slots.find(seat))})


func _begin_turn() -> void:
	if GoldenShot.voting(state):
		_start_vote()
		return
	if GoldenShot.shooting(state):
		GoldenShot.place(state)
	CardSystem.begin_turn(state)
	var me: int = state.turn_index
	var played: Array[Dictionary] = []
	var bot: bool = slots[me] == 0
	if bot:
		played = CardSystem.bot_play(state, difficulty, _rng)
		if state.cue_free:
			state.place_cue(BotPlayer.choose_place(state, difficulty, _rng))
			state.cue_free = false
	step = Step.BOT if bot else Step.HUMAN
	_time = 0.0
	_warned = false
	var attacks: Array[Dictionary] = CardSystem.bots_react(state, difficulty, _rng)
	for seat: int in seats:
		_send_turn(seat, played, attacks)
	if bot:
		_start_bot(true, played.size() + attacks.size())


func _send_turn(seat: int, played: Array[Dictionary], attacks: Array[Dictionary] = []) -> void:
	out.call(seat, {"type": "turn", "played": CardSystem.seen_plays(state, played, slots.find(seat)), "attacks": attacks, "state": NetProtocol.pack_state(state, slots.find(seat))})


## Um bot vai tacar (o da vaga ou no lugar de quem caiu ou demorou).
func _start_bot(walk: bool, shown: int = 0) -> void:
	step = Step.BOT
	_time = 0.0
	_bot_pulled = false
	_bot_plan = BotPlayer.Plan.new(state.clone(), difficulty, _rng)
	_bot_shot = _bot_plan.shot
	_wait = BOT_WALK if walk else BOT_WALK * 0.5 + BOT_PULL
	_wait += BOT_SHOW * mini(shown, 2)
	for i: int in slots.size():
		if not _is_away(i) and CardSystem.can_react(state, i):
			_wait += BOT_REACT
			break
	_send_bot_aim(float(_bot_shot["angle"]) + _rng.randf_range(-0.12, 0.12), 0.0)


## O bot testa as tacadas aos poucos, enquanto anda até a bola.
func _think() -> void:
	if not _bot_plan.advance(BOT_THINK):
		return
	var first: float = _bot_shot["angle"]
	_bot_shot = _bot_plan.shot
	_bot_plan = null
	if absf(angle_difference(first, _bot_shot["angle"])) > 0.1: # mudou de ideia: vira o taco antes de puxar
		_send_bot_aim(float(_bot_shot["angle"]), 0.0)
		_wait = maxf(_wait, _time + BOT_PULL + 0.6)


func _send_bot_aim(angle: float, power: float) -> void:
	var msg: Dictionary = NetProtocol.pack_shot(angle, power, Vector2.ZERO, 0.0)
	msg["type"] = "aim"
	msg["bot"] = true
	_all(msg)


func _shoot(shot: Dictionary) -> void:
	state.cue_free = false
	_replay.clear()
	for i: int in range(-1, slots.size()):
		_replay[i] = NetProtocol.pack_state(state, i)
	var cue: Dictionary = _cue_place("shot")
	_params = CardSystem.shot_params(state)
	var real: Dictionary = CardSystem.resolve_intent(state, shot["angle"], shot["power"], shot["spin"], shot["elevation"])
	PhysicsStep.strike(state.balls, real["angle"], real["power"], real["spin"], float(real["elevation"]))
	state.shot_running = true
	_events.clear()
	_ticks = 0
	_still = 0.0
	_time = 0.0
	step = Step.ROLLING
	_shot_message = {"type": "shot", "cx": cue["cx"], "cy": cue["cy"], "player": state.turn_index, "a": shot["angle"], "p": shot["power"], "e": shot["elevation"],
		"real": NetProtocol.pack_shot(real["angle"], real["power"], real["spin"], real["elevation"])}
	_all(_shot_message)


func _finish() -> void:
	for b: SimBall in state.balls:
		b.stop() # só faz diferença se bateu no limite de tempo
	var shooter: int = state.turn_index
	var result: Dictionary = Rules.resolve_shot(state, _events)
	step = Step.OVER if result["game_over"] else Step.PAUSE
	_time = 0.0
	_wait = RESULT_PAUSE_LONG if result["foul"] or result["continue_turn"] else RESULT_PAUSE
	for seat: int in seats:
		out.call(seat, _result_message(seat, result, shooter))


func _result_message(seat: int, result: Dictionary, shooter: int) -> Dictionary:
	return {"type": "result", "shooter": shooter, "result": result, "state": NetProtocol.pack_state(state, slots.find(seat))}


func _forfeit(winner: int, reason: String) -> void:
	state.winner_side = winner
	step = Step.OVER
	for seat: int in seats:
		out.call(seat, _result_message(seat, {"game_over": true, "winner_side": winner, "message": reason, "forfeit": true}, state.turn_index))
	if in_cup:
		return # se voltar, assiste ao resto do torneio
	# Quem sumiu perde o lugar
	for seat: int in seats.keys():
		if not bool(seats[seat]["online"]):
			seats.erase(seat)
			slots[slots.find(seat)] = 0
