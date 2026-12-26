class_name NetTests
extends RefCounted
## Testes do online sem rede: um MatchServer e jogadores de mentira, com as mensagens
## passando pelo mesmo texto JSON que iria pela internet.

const C = preload("res://simulation/constants.gd")


class Table:
	var server: MatchServer
	var inbox: Dictionary = {} # assento -> mensagens recebidas

	func _init(people: int, cards: bool = true, level: int = 9) -> void:
		server = MatchServer.new(func(seat: int, m: Dictionary) -> void:
			if not inbox.has(seat):
				inbox[seat] = []
			inbox[seat].append(NetProtocol.decode(NetProtocol.encode(m))), 5)
		server.cards_on = cards
		for i: int in people:
			hello(i + 1, level)

	func hello(seat: int, level: int = 9) -> void:
		say(seat, {"type": "hello", "v": NetProtocol.VERSION, "name": "Ana", "level": level, "character": seat, "deck": Deck.BASE})

	func say(seat: int, m: Dictionary) -> void:
		server.handle(seat, NetProtocol.decode(NetProtocol.encode(m)))

	func last(seat: int, type: String) -> Dictionary:
		var list: Array = inbox.get(seat, [])
		for i: int in range(list.size() - 1, -1, -1):
			if list[i]["type"] == type:
				return list[i]
		return {}

	## Anda até sair da etapa atual (ou acabar o tempo).
	func run_until(step: int, seconds: float = 60.0) -> bool:
		for i: int in int(seconds * C.TICK_HZ):
			if server.step == step:
				return true
			server.tick()
		return server.step == step

	func shoot(seat: int, angle: float, power: float) -> void:
		var m: Dictionary = NetProtocol.pack_shot(angle, power, Vector2(0.1, -0.2), 0.0)
		m["type"] = "shot"
		say(seat, m)


## Quem cai e volta recebe o tempo da partida, para o relógio não voltar do zero; na revanche ele zera.
static func match_clock() -> String:
	var t := Table.new(2)
	t.server.start()
	if NetProtocol.num(t.last(2, "start"), "clock", -1.0) != 0.0:
		return "a partida não começou do zero"
	for i: int in int(5.0 * C.TICK_HZ):
		t.server.tick()
	t.say(2, {"type": "sync"})
	if absf(NetProtocol.num(t.last(2, "start"), "clock") - 5.0) > 0.1:
		return "quem voltou recebeu %s em vez de 5 s" % [t.last(2, "start").get("clock")]
	t.server.step = MatchServer.Step.OVER
	t.server.start()
	if NetProtocol.num(t.last(2, "start"), "clock", -1.0) != 0.0:
		return "a revanche não zerou o relógio"
	return ""


## O app precisa saber quando está velho e quem tem de atualizar.
static func app_update() -> String:
	var t := Table.new(1)
	t.say(2, {"type": "hello", "v": NetProtocol.VERSION - 1})
	if NetProtocol.integer(t.last(2, "refused"), "v") != NetProtocol.VERSION:
		return "a recusa não diz a versão de quem criou a sala"
	if not "Baixe" in OnlineSession.version_text(10, 9, false) or not "Recarregue" in OnlineSession.version_text(10, 9, true) or not "Quem criou" in OnlineSession.version_text(8, 9, false):
		return "aviso para a pessoa errada"
	return ""


static func room() -> String:
	var t := Table.new(2)
	var r: Dictionary = t.last(2, "room")
	if int(r["you"]) != 1 or r["players"][1]["name"] != "Ana 2" or r["host"]:
		return "sala errada: %s" % r
	t.hello(3)
	if t.server.slots != [1, 2, 3, 0]:
		return "o terceiro não virou 2v2: %s" % [t.server.slots]
	if t.server.set_size(2):
		return "deixou voltar para 1v1 com 3 pessoas"
	t.server.swap_slots(1, 2)
	t.hello(4)
	t.hello(5)
	if t.server.slots != [1, 3, 2, 4] or t.last(5, "refused").get("reason") != "room_full":
		return "lugares errados: %s" % [t.server.slots]
	t.server.remove(2)
	t.server.remove(4)
	if not t.server.set_size(2) or t.server.slots != [1, 3]:
		return "não voltou para 1v1: %s" % [t.server.slots]
	t.say(6, {"type": "hello", "v": 0})
	return "" if t.last(6, "refused").get("reason") == "version" else "aceitou versão diferente"


## O que chega pela rede dá a mesma física, bola por bola.
## Uma pessoa mira por um minuto: ela não recebe a própria mira, mas precisa saber que o dono
## está lá (sem isso aparecia "Esperando quem criou a sala voltar...").
static func host_beat() -> String:
	var session := OnlineSession.new()
	session.server = MatchServer.new(func(_seat: int, _m: Dictionary) -> void: pass, 5)
	for seat: int in [1, 2, 3]:
		session.server.handle(seat, {"type": "hello", "v": NetProtocol.VERSION, "name": "Ana", "level": 1, "character": seat, "deck": Deck.BASE})
	session.server.start()
	session.set("_entered", true)
	var worst: float = 0.0
	for i: int in 60 * 10:
		if i % 3 == 0:
			session.call("_deliver", 3, {"type": "aim"})
		session.call("_process", 0.1)
		worst = maxf(worst, float((session.get("_unheard") as Dictionary).get(2, INF)))
	session.free()
	return "" if worst < OnlineSession.HOST_SILENCE * 0.5 else "ficou %.1f s sem ouvir o dono" % worst


static func same_physics() -> String:
	var t := Table.new(2)
	t.server.start()
	var mine := MatchState.new()
	NetProtocol.apply_state(mine, t.last(2, "turn")["state"])
	t.shoot(1, 0.013, 0.97)
	if t.server.step != MatchServer.Step.ROLLING:
		return "a tacada não valeu"
	var real: Dictionary = NetProtocol.read_shot(t.last(2, "shot")["real"])
	var params := CardSystem.shot_params(mine)
	PhysicsStep.strike(mine.balls, real["angle"], real["power"], real["spin"], real["elevation"])
	PhysicsStep.simulate_to_rest(mine.balls, C.MAX_SIM_TICKS, params)
	t.run_until(MatchServer.Step.PAUSE)
	for b: SimBall in t.server.state.balls:
		if b.id != 0 and mine.ball(b.id).pos != b.pos:
			return "bola %d parou em lugar diferente" % b.id
	return ""


## Quem volta com as bolas rolando recebe a mesa de antes e a tacada, e chega ao mesmo resultado.
static func return_mid_shot() -> String:
	var t := Table.new(2)
	t.server.start()
	t.shoot(1, 0.013, 0.97)
	for i: int in 200:
		t.server.tick()
	t.inbox.clear()
	t.hello(2)
	var types: Array = t.inbox[2].map(func(m: Dictionary) -> String: return m["type"])
	if types != ["start", "shot", "card"] or not t.last(2, "start").get("rolling", false):
		return "voltou no meio e recebeu %s" % [types]
	var mine := MatchState.new()
	NetProtocol.apply_state(mine, t.last(2, "start")["state"])
	var real: Dictionary = NetProtocol.read_shot(t.last(2, "shot")["real"])
	PhysicsStep.strike(mine.balls, real["angle"], real["power"], real["spin"], real["elevation"])
	PhysicsStep.simulate_to_rest(mine.balls, C.MAX_SIM_TICKS, CardSystem.shot_params(mine))
	t.run_until(MatchServer.Step.PAUSE)
	for b: SimBall in t.server.state.balls:
		if b.id != 0 and mine.ball(b.id).pos != b.pos:
			return "bola %d parou em lugar diferente" % b.id
	return ""


static func hidden_cards() -> String:
	var t := Table.new(2)
	t.server.start()
	var s := MatchState.new()
	NetProtocol.apply_state(s, t.last(2, "turn")["state"])
	if CardSystem.hand(s, 0).size() != CardSystem.hand(t.server.state, 0).size() or CardSystem.hand(s, 0).any(func(id: String) -> bool: return id != ""):
		return "deu para ver a mão do outro"
	if CardSystem.hand(s, 1) != CardSystem.hand(t.server.state, 1) or "" in CardSystem.hand(s, 1):
		return "a minha mão veio errada"
	# Na dupla dá para ver a do parceiro, e só a dele
	t = Table.new(4)
	t.server.start()
	NetProtocol.apply_state(s, t.last(3, "turn")["state"]) # assento 3 = posição 2, dupla da posição 0
	if CardSystem.hand(s, 0) != CardSystem.hand(t.server.state, 0) or "" in CardSystem.hand(s, 0):
		return "não deu para ver a mão do parceiro"
	for enemy: int in [1, 3]:
		if CardSystem.hand(s, enemy).any(func(id: String) -> bool: return id != ""):
			return "deu para ver a mão do inimigo na dupla"
	return ""


## Depois de uma falta, quem joga em seguida coloca a branca, e todo mundo vê.
static func cue_in_hand() -> String:
	var t := Table.new(2, false)
	t.server.start()
	var spot := Vector2(0.31, 0.123456789)
	t.say(1, {"type": "place", "cx": spot.x, "cy": spot.y})
	if t.server.state.ball(0).pos == spot:
		return "deixou mexer na branca sem falta"
	t.shoot(1, PI, 0.05) # não acerta nada
	if not t.run_until(MatchServer.Step.PAUSE) or not t.run_until(MatchServer.Step.HUMAN) or not t.server.state.cue_free:
		return "a falta não deu a branca na mão"
	if not t.last(2, "turn")["state"]["free"]:
		return "quem joga não ficou sabendo"
	t.say(1, {"type": "place", "cx": spot.x, "cy": spot.y})
	if t.server.state.ball(0).pos == spot:
		return "quem fez a falta mexeu na branca"
	for bad: Vector2 in [Vector2(2.0, 0.0), Vector2(1.09, 0.53), t.server.state.ball(8).pos]:
		t.say(2, {"type": "place", "cx": bad.x, "cy": bad.y})
		if t.server.state.ball(0).pos == bad:
			return "aceitou lugar errado: %s" % bad
	t.say(2, {"type": "place", "cx": spot.x, "cy": spot.y})
	if NetProtocol.read_cue(t.last(1, "place")) != spot or t.server.state.ball(0).pos != spot:
		return "o lugar da branca não chegou igual"
	var m: Dictionary = NetProtocol.pack_shot(0.0, 0.3, Vector2.ZERO, 0.0)
	m.merge({"type": "shot", "cx": -0.2, "cy": 0.1})
	t.say(2, m)
	if t.server.step != MatchServer.Step.ROLLING or not NetProtocol.read_cue(t.last(1, "shot")).is_equal_approx(Vector2(-0.2, 0.1)):
		return "a tacada não levou o lugar da branca"
	return ""


## No 2v2, a carta contra o inimigo cai em quem a pessoa escolheu.
static func choose_enemy() -> String:
	var t := Table.new(4)
	t.server.start()
	var s: MatchState = t.server.state
	s.turn_index = 1 # estas cartas só valem na vez de um inimigo
	for enemy: int in [3, 1]:
		s.card_slots[0]["hand"] = ["one_eye"] as Array[String]
		s.card_slots[0]["chalk"] = 5
		t.say(1, {"type": "play_card", "index": 0, "id": "one_eye", "pocket": -1, "enemy": 2})
		if CardSystem.hand(s, 0).is_empty():
			return "deixou jogar contra a própria dupla"
		t.say(1, {"type": "play_card", "index": 0, "id": "one_eye", "pocket": -1, "enemy": enemy})
		if int(t.last(2, "card")["play"]["on"]) != enemy or not CardSystem.aim_flags(s, enemy).has("one_eye"):
			return "a carta não caiu no jogador %d" % enemy
		if enemy == 3 and CardSystem.aim_flags(s, 1).has("one_eye"):
			return "a carta caiu nos dois"
	return ""


## Mão Leve: sorteia um inimigo com carta, mostra a mão só para quem jogou, e ele escolhe.
static func steal_choice() -> String:
	var t := Table.new(4)
	t.server.start()
	var s: MatchState = t.server.state
	s.turn_index = 1
	s.card_slots[0]["hand"] = ["light_fingers"] as Array[String]
	s.card_slots[0]["chalk"] = 5
	t.say(1, {"type": "play_card", "index": 0, "id": "light_fingers", "pocket": -1, "enemy": 1})
	if CardSystem.stealing_from(s, 0) >= 0:
		return "roubou na vez do inimigo"
	s.turn_index = 0
	var victims: Array[int] = []
	for i: int in 12:
		s.card_slots[0]["hand"] = ["light_fingers"] as Array[String]
		s.card_slots[0]["chalk"] = 5
		s.card_slots[1]["hand"] = [] as Array[String]
		if i >= 4:
			s.card_slots[1]["hand"] = ["magnet"] as Array[String]
		s.card_slots[3]["hand"] = ["one_eye", "long_aim"] as Array[String]
		t.say(1, {"type": "play_card", "index": 0, "id": "light_fingers", "pocket": -1, "enemy": 1})
		var from: int = CardSystem.stealing_from(s, 0)
		if from < 0 or (i < 4 and from != 3):
			return "sorteou errado: %d" % from
		if not from in victims:
			victims.append(from)
		var mine := MatchState.new()
		NetProtocol.apply_state(mine, t.last(1, "card")["state"])
		if CardSystem.stealing_from(mine, 0) != from or CardSystem.hand(mine, from) != CardSystem.hand(s, from):
			return "quem jogou não viu a mão do inimigo"
		if "one_eye" in CardSystem.hand(mine, 4 - from) or "magnet" in CardSystem.hand(mine, 4 - from):
			return "viu a mão do outro inimigo também"
		NetProtocol.apply_state(mine, t.last(3, "card")["state"])
		if CardSystem.stealing_from(mine, 2) >= 0 or CardSystem.hand(mine, from)[0] != "":
			return "o parceiro viu a mão do inimigo"
		var want: String = CardSystem.hand(s, from)[-1]
		t.say(1, {"type": "steal", "id": "double_shot"})
		t.say(1, {"type": "steal", "id": want})
		if CardSystem.hand(s, 0) != ([want] as Array[String]) or want in CardSystem.hand(s, from):
			return "não roubou a escolhida"
		var stole: Dictionary = t.last(from + 1, "stole") if t.server.slots[from] > 0 else t.last(1, "stole")
		if stole.get("id") != want or stole["player"] != 0 or stole["from"] != from:
			return "não avisou quem foi roubado: %s" % stole
	if victims.size() < 2:
		return "nunca sorteou um dos inimigos"
	# Ninguém com carta: não dá para usar. Demorou para escolher: leva uma qualquer
	s.card_slots[0]["hand"] = ["light_fingers"] as Array[String]
	s.card_slots[0]["chalk"] = 5
	s.card_slots[1]["hand"] = [] as Array[String]
	s.card_slots[3]["hand"] = [] as Array[String]
	if CardSystem.why_not(s, 0, 0) == "":
		return "deixou usar sem carta para roubar"
	s.card_slots[3]["hand"] = ["one_eye"] as Array[String]
	t.say(1, {"type": "play_card", "index": 0, "id": "light_fingers"})
	for i: int in int((MatchServer.STEAL_TIME + 1.0) * C.TICK_HZ):
		t.server.tick()
	return "" if CardSystem.hand(s, 0) == (["one_eye"] as Array[String]) else "não escolheu sozinho"


## Trocar o nome e o personagem dentro da sala.
static func change_profile() -> String:
	var t := Table.new(2)
	t.say(2, {"type": "profile", "name": "Beto", "character": 5})
	var p: Dictionary = t.last(1, "room")["players"][1]
	if p["name"] != "Beto" or int(p["character"]) != 5:
		return "não trocou: %s" % p
	t.say(2, {"type": "profile", "name": "Ana", "character": 999})
	p = t.last(1, "room")["players"][1]
	if p["name"] != "Ana 2" or int(p["character"]) >= CharacterPresets.PRESETS.size():
		return "aceitou nome repetido ou personagem que não existe: %s" % p
	t.server.start()
	t.say(2, {"type": "profile", "name": "Zé", "character": 1})
	return "" if t.server.seats[2]["name"] == "Ana 2" else "trocou no meio da partida"


## Mensagens fora da vez, erradas ou malucas não mudam a partida.
static func bad_messages() -> String:
	var t := Table.new(2)
	t.server.start()
	var before: String = NetProtocol.encode(NetProtocol.pack_state(t.server.state, 0))
	t.shoot(2, 0.0, 1.0)
	t.shoot(1, 0.0, 0.001)
	t.say(7, {"type": "shot", "a": 0, "p": 1})
	t.say(1, {"type": "shot", "p": "muito", "a": [], "sx": {}})
	t.say(1, {"type": 5})
	t.say(1, {})
	var cards: Array[String] = CardSystem.hand(t.server.state, 0)
	var chalk: Array[int] = [CardSystem.chalk(t.server.state, 0), CardSystem.chalk(t.server.state, 1)]
	t.say(1, {"type": "power"})
	t.say(2, {"type": "power"})
	for m: Dictionary in [{"index": 99, "id": "x"}, {"index": -1}, {"index": 0, "id": "outra"}, {"index": "0", "id": cards[0]}]:
		m["type"] = "play_card"
		t.say(1, m)
	t.server.state.card_slots[0]["chalk"] = -1
	t.server.state.card_slots[1]["chalk"] = -1
	t.say(1, {"type": "play_card", "index": 0, "id": cards[0]})
	t.server.state.card_slots[0]["chalk"] = chalk[0]
	t.server.state.card_slots[1]["chalk"] = chalk[1]
	if NetProtocol.encode(NetProtocol.pack_state(t.server.state, 0)) != before:
		return "a partida mudou:\n%s\n%s" % [before, NetProtocol.encode(NetProtocol.pack_state(t.server.state, 0))]
	var wild: Dictionary = NetProtocol.read_shot({"a": 1e300, "p": 50, "sx": 9, "sy": 9, "e": -4})
	if float(wild["power"]) != 1.0 or (wild["spin"] as Vector2).length() > 1.001 or float(wild["elevation"]) != 0.0 or not is_finite(float(wild["angle"])):
		return "não limitou a tacada: %s" % wild
	return ""


## Atrapalhar o inimigo na vez dele: o efeito entra na tacada que o servidor roda.
static func cards_online() -> String:
	var t := Table.new(2)
	t.server.start()
	var hand: Array[String] = ["blocked_pocket", "inverted_cue", "hiccup"]
	t.server.state.card_slots[1]["hand"] = hand
	t.server.state.card_slots[1]["chalk"] = 5
	t.say(2, {"type": "play_card", "index": 0, "id": "blocked_pocket", "pocket": 4})
	t.say(2, {"type": "play_card", "index": 0, "id": "inverted_cue"})
	var c: Dictionary = t.last(1, "card")
	if c["play"].get("id") != "inverted_cue" or int(c["play"]["to"]) != 0:
		return "a carta não chegou no outro: %s" % c
	var s := MatchState.new()
	NetProtocol.apply_state(s, c["state"], false)
	if CardSystem.shot_params(s).blocked_pockets != ([4] as Array[int]) or not CardSystem.aim_flags(s, 0).has("inverted"):
		return "os efeitos não chegaram"
	t.server.state.card_slots[1]["chalk"] = 5
	t.say(2, {"type": "play_card", "index": 0, "id": "hiccup"})
	t.server.state.modifiers[-1]["data"]["scale"] = 55
	t.shoot(1, 0.0, 0.8)
	var shot: Dictionary = t.last(1, "shot")
	if absf(float(shot["real"]["p"]) - 0.44) > 0.001 or absf(float(shot["p"]) - 0.8) > 0.001:
		return "o Soluço não valeu: %s" % shot
	return ""


## O bot espera as cartas aparecerem na tela dos outros, mas a vez dele tem fim e a espera não gera mensagens.
static func bot_waits_for_cards() -> String:
	var took: Array[float] = []
	var sent: Array[int] = []
	for cards: int in [0, 1, 5]:
		var count: Array[int] = [0]
		var server := MatchServer.new(func(_seat: int, _m: Dictionary) -> void: count[0] += 1, 5)
		for seat: int in [1, 2, 3]:
			server.handle(seat, {"type": "hello", "v": NetProtocol.VERSION, "name": "Ana", "level": 1, "character": seat, "deck": Deck.BASE})
		server.start()
		server.state.turn_index = server.slots.find(0)
		server.call("_start_bot", true, cards)
		count[0] = 0
		var time: float = 0.0
		while server.step == MatchServer.Step.BOT and time < 60.0:
			server.tick()
			time += C.TICK_DT
		took.append(time)
		sent.append(count[0])
	if took[1] < took[0] + 4.9 or took[2] > MatchServer.TURN_TIME * 0.5:
		return "tempos do bot com 0, 1 e 5 cartas: %s" % [took]
	return "" if sent[0] == sent[1] and sent[0] == sent[2] else "mensagens com 0, 1 e 5 cartas: %s" % [sent]


## Partidas inteiras até o fim, com revanche e a saída trocando de lado.
static func full_matches() -> String:
	for people: int in [2, 3]:
		var t := Table.new(people)
		var rng := RandomNumberGenerator.new()
		rng.seed = people
		t.server.start()
		for game: int in 2:
			var shots: int = 0
			while t.server.step != MatchServer.Step.OVER:
				shots += 1
				if shots > 200:
					return "não terminou com %d pessoas" % people
				if t.server.step == MatchServer.Step.HUMAN:
					var seat: int = t.server.slots[t.server.state.turn_index]
					var s: Dictionary = BotPlayer.choose_shot(t.server.state.clone(), 1, rng)
					t.shoot(seat, s["angle"], s["power"])
				t.server.tick()
				while t.server.step in [MatchServer.Step.ROLLING, MatchServer.Step.PAUSE, MatchServer.Step.BOT, MatchServer.Step.VOTE]:
					t.server.tick()
			for seat: int in range(1, people + 1):
				if not t.last(seat, "result")["result"]["game_over"]:
					return "o fim não chegou para o assento %d" % seat
			if game == 0:
				t.say(1, {"type": "rematch"})
				if t.server.step != MatchServer.Step.OVER:
					return "revanche sem o outro querer"
				for seat: int in range(2, people + 1):
					t.say(seat, {"type": "rematch"})
				if t.server.step == MatchServer.Step.OVER or t.server.state.turn_index != 1:
					return "a revanche não começou com o outro lado"
	return ""


static func disconnects() -> String:
	# Caiu na vez: um bot taca por ele e, se voltar, recebe tudo de novo
	var t := Table.new(2)
	t.server.start()
	t.server.set_online(1, false)
	if not t.run_until(MatchServer.Step.ROLLING, 30.0):
		return "ninguém tacou no lugar de quem caiu"
	t.inbox[1] = []
	t.hello(1)
	if t.last(1, "start").is_empty():
		return "quem voltou não recebeu a partida"
	# Sumiu de vez: o outro ganha
	t.server.set_online(1, false)
	if not t.run_until(MatchServer.Step.OVER, 400.0) or int(t.last(2, "result")["result"]["winner_side"]) != 1:
		return "sumir não deu a vitória para o outro"
	t.say(2, {"type": "rematch"})
	if t.server.step != MatchServer.Step.LOBBY:
		return "não voltou para a sala"
	# Saiu no 1v1: acaba na hora. No 2v2, um bot assume
	t = Table.new(2)
	t.server.start()
	t.say(1, {"type": "leave"})
	if t.server.step != MatchServer.Step.OVER:
		return "sair não acabou a partida"
	t = Table.new(4)
	t.server.start()
	t.say(1, {"type": "leave"})
	if t.server.step != MatchServer.Step.BOT or not t.run_until(MatchServer.Step.ROLLING, 30.0):
		return "no 2v2 o bot não assumiu"
	return ""


static func codes() -> String:
	for ok: String in ["abcde", " ABCDE ", "https://ocrazyoff.github.io/baianinho/?sala=ABCDE", "https://x/?sala=abcde&y=1"]:
		if NetConfig.clean_code(ok) != "ABCDE":
			return "não leu '%s'" % ok
	for bad: String in ["", "ABCD", "ABCD0", "ABCDEF", "https://x/"]:
		if NetConfig.clean_code(bad) != "":
			return "aceitou '%s'" % bad
	return ""


## Aviso de quando o online volta, no horário da pessoa.
static func daily_limit() -> String:
	var back: int = int(Time.get_unix_time_from_datetime_string("2026-12-23T00:00:00"))
	var brasilia: String = OnlineSession.back_text(back, back - 7200, -180)
	if not brasilia.ends_with("Volta hoje às 21:00."):
		return brasilia
	var lisbon: String = OnlineSession.back_text(back, back - 7200, 0)
	return "" if lisbon.ends_with("Volta amanhã às 00:00.") else lisbon


## O deck de cada um: só com o que a pessoa liberou, e a partida com cartas espera todos fecharem.
static func deck_check() -> String:
	var t := Table.new(2)
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "deck": ["meteor", "long_aim", "long_aim", 3, "turbo", "shaky_hand", "chalk_shield"]})
	if t.server.seats[2]["deck"] != (["long_aim", "turbo", "shaky_hand", "chalk_shield"] as Array[String]):
		return "aceitou o deck %s" % [t.server.seats[2]["deck"]]
	if t.last(1, "room")["players"][1]["deck_ok"] or not t.last(1, "room")["players"][0]["deck_ok"]:
		return "a sala não mostra quem está com o deck aberto"
	if t.server.start() or t.server.step != MatchServer.Step.LOBBY:
		return "começou com um deck aberto"
	t.server.cards_on = false
	if not t.server.start():
		return "sem cartas não precisa de deck"
	t = Table.new(2)
	t.server.seats[2]["story"] = Story.playable()
	var mine: Array[String] = ["meteor", "mirror", "magnet", "turbo", "recycle"]
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "deck": mine + (["stop_time"] as Array[String])})
	if not t.server.start():
		return "não começou com os decks fechados"
	for i: int in 2:
		var slot: Dictionary = t.server.state.card_slots[i]
		var all: Array = slot["deck"] + slot["hand"] + slot["legends"]
		var want: Array = ([Deck.BASE, mine][i] as Array).duplicate()
		all.sort()
		want.sort()
		if all != want:
			return "jogador %d ficou com %s" % [i, all]
	return ""


## A defesa é segredo também no que vai pela rede, e vender chega certo para cada um.
static func secret_guard() -> String:
	var t := Table.new(2)
	t.server.start()
	t.run_until(MatchServer.Step.HUMAN)
	var st: MatchState = t.server.state
	st.turn_index = 0
	st.card_slots[0]["hand"] = ["chalk_shield", "mirror", "turbo"] as Array[String]
	st.card_slots[0]["chalk"] = 3
	t.inbox.clear()
	t.say(1, {"type": "play_card", "index": 0, "id": "chalk_shield"})
	if t.last(1, "card")["play"].get("id") != "chalk_shield" or not (t.inbox.get(2, []) as Array).is_empty():
		return "o outro recebeu alguma coisa: %s" % [t.inbox.get(2)]
	t.say(2, {"type": "sync"})
	var theirs: Dictionary = t.last(2, "start")["state"]
	if not (theirs["mods"] as Array).is_empty() or int(theirs["slots"][0]["count"]) != 3 or int(theirs["slots"][0]["chalk"]) != 3:
		return "o estado do outro denuncia: %s" % theirs["slots"][0]
	if JSON.stringify(t.inbox[2]).contains("chalk_shield\",\"player"):
		return "o efeito foi pela rede"
	t.say(1, {"type": "play_card", "index": 0, "id": "mirror"})
	if CardSystem.hand(st, 0).size() != 2:
		return "aceitou a segunda defesa"
	t.say(2, {"type": "sell_card", "index": 0, "id": CardSystem.hand(st, 1)[0]})
	if not t.last(2, "sold").is_empty():
		return "vendeu fora da vez"
	var before: int = CardSystem.chalk(st, 0)
	t.say(1, {"type": "sell_card", "index": 1, "id": "turbo"})
	if int(t.last(1, "sold").get("chalk", 0)) != 1 or CardSystem.chalk(st, 0) != before + 1:
		return "a venda não rendeu"
	if JSON.stringify(t.last(2, "note")).contains("Turbo") or t.last(2, "note").is_empty() or not t.last(2, "sold").is_empty():
		return "o outro soube demais, ou não soube da venda"
	return ""


## Online liberado: o deck e o poder do online são outros, aceitam tudo, e a história não muda.
static func open_online() -> String:
	var was: bool = Unlocks.online_open
	Unlocks.online_open = true
	var p := PlayerProfile.new()
	if p.cards(true).size() != CardLibrary.all_ids().size() or p.powers(true).size() != CardLibrary.power_ids().size():
		return "tem carta ou poder trancado no online"
	if p.cards() != Deck.BASE or p.has_power("curse"):
		return "a história ficou liberada junto"
	p.deck_in(true).assign(["meteor", "mirror", "magnet", "turbo", "recycle"])
	p.set_power("curse", true)
	if p.deck != Deck.BASE or p.power != CardLibrary.FIRST_POWER or p.online_deck == Deck.BASE:
		return "montar o do online mexeu no da história"
	# Quem hospeda confere pelo que o jogo da pessoa diz: tem de passar inteiro
	var session := OnlineSession.new()
	session._set_hello(p)
	var hello: Dictionary = session._hello.duplicate(true)
	session.solo = true
	session._set_hello(p)
	var alone: Dictionary = session._hello.duplicate(true)
	session.free()
	var t := Table.new(1)
	t.say(2, hello)
	if t.server.seats[2]["deck"] != p.online_deck or t.server.seats[2]["power"] != "curse" or not t.server.start():
		return "a sala não aceitou: %s, %s" % [t.server.seats[2]["deck"], t.server.seats[2]["power"]]
	if alone["deck"] != p.deck or alone["power"] != p.power or int(alone["story"]) != 0:
		return "o Campeonato do Solo usou o deck do online"
	# Deck único: um terceiro, que começa igual ao da história e só aceita o que ela liberou. Desligou, voltam os dois
	var theirs: Array[String] = p.online_deck.duplicate()
	p.set_one_deck(true)
	if p.deck_in(true) != Deck.BASE or p.deck_in(false) != Deck.BASE or p.power_in(true) != p.power or p.cards(true) != Deck.BASE or p.has_power("curse", true):
		return "o deck único não começou pelo da história"
	p.deck_in(true).erase("turbo")
	if p.deck_in(false).size() != 4 or p.deck.size() != 5 or p.online_deck != theirs:
		return "o deck único mexeu nos outros"
	p.set_one_deck(false)
	if p.deck_in(true) != theirs or p.deck_in(false) != Deck.BASE or p.power_in(true) != "curse":
		return "desligar não trouxe os dois decks de volta"
	p.set_one_deck(true)
	if p.deck_in(true).size() != 4:
		return "o deck único se perdeu ao desligar"
	p.set_one_deck(false)
	Unlocks.online_open = false
	var closed: bool = p.deck_in(true) == p.deck and p.power_in(true) == p.power and p.cards(true) == Deck.BASE
	Unlocks.online_open = was
	return "" if closed else "a chave da 1.0 não fecha o online"


## Poder, bolas especiais e cartas que mexem na mesa chegam iguais para todos.
static func chaos_online() -> String:
	var t := Table.new(2)
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "power": "whirlpool"})
	if t.server.seats[2]["power"] != "master_hand":
		return "aceitou um poder que ela não ganhou"
	t.server.seats[2]["story"] = 4
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "power": "whirlpool"})
	t.server.start()
	var st: MatchState = t.server.state
	if CardSystem.power(st, 0) != "master_hand" or CardSystem.power(st, 1) != "whirlpool":
		return "poderes errados: %s e %s" % [CardSystem.power(st, 0), CardSystem.power(st, 1)]
	var s := MatchState.new()
	NetProtocol.apply_state(s, t.last(2, "turn")["state"])
	if s.specials != st.specials or s.specials.size() != 2 or s.ownerless != st.ownerless:
		return "as bolas especiais não chegaram: %s" % s.specials
	st.is_break = false
	st.modifiers.clear()
	st.specials.clear()
	st.ownerless.clear()
	st.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	st.card_slots[0]["hand"] = ["ball_swap"] as Array[String]
	st.card_slots[0]["chalk"] = 5
	st.card_slots[0]["charge"] = 100
	var p1: Vector2 = st.ball(1).pos
	t.say(1, {"type": "play_card", "index": 0, "id": "ball_swap", "balls": ["x", 9]})
	if st.ball(1).pos != p1 or CardSystem.hand(st, 0).is_empty():
		return "aceitou bolas erradas"
	t.say(1, {"type": "play_card", "index": 0, "id": "ball_swap", "balls": [1, 9]})
	NetProtocol.apply_state(s, t.last(2, "card")["state"])
	if s.ball(9).pos != p1:
		return "a troca não chegou no outro"
	t.say(1, {"type": "power"})
	var c: Dictionary = t.last(2, "card")
	NetProtocol.apply_state(s, c["state"])
	if c["play"]["id"] != "master_hand" or CardSystem.charge(s, 0) != 0 or not CardSystem.aim_flags(s, 0).has("guide"):
		return "o poder não chegou no outro: %s" % c
	# Carta barrada: todo mundo fica sabendo
	CardSystem.add_modifier(st, "chalk_shield", 0, -1)
	st.card_slots[1]["hand"] = ["shaky_hand"] as Array[String]
	st.card_slots[1]["chalk"] = 5
	t.say(2, {"type": "play_card", "index": 0, "id": "shaky_hand"})
	var told: Dictionary = NetProtocol.read_play(t.last(1, "card")["play"], 2)
	if told.get("how") != "blocked" or told["by"] != 1 or told["to"] != 0:
		return "o aviso do Escudo não chegou: %s" % told
	# Carta devolvida: os dois sabem quem inverteu e quem ficou com o efeito
	CardSystem.add_modifier(st, "mirror", 0, -1)
	st.card_slots[1]["hand"] = ["shaky_hand"] as Array[String]
	t.say(2, {"type": "play_card", "index": 0, "id": "shaky_hand"})
	for seat: int in [1, 2]:
		told = NetProtocol.read_play(t.last(seat, "card")["play"], 2)
		if told.get("how") != "reflected" or told["by"] != 1 or told["to"] != 0 or told["on"] != 1 or not told["hit"]:
			return "o aviso do Espelho não chegou: %s" % told
	return ""


## A mesma tacada, com cada carta nova, dá igual em quem manda e em quem assiste.
static func chaos_same_physics() -> String:
	for id: String in CardLibrary.all_ids() + CardLibrary.power_ids() + ["ice_table", "Bola Torta"]:
		var effect: CardEffect = CardLibrary.get_card("ice_table" if id == "Bola Torta" else id).effect
		if effect.target == CardEffect.Target.INSTANT:
			continue
		var t := Table.new(2)
		t.server.start()
		var st: MatchState = t.server.state
		st.is_break = false
		st.modifiers.clear()
		CardSystem.add_modifier(st, "ice_table" if id == "Bola Torta" else id, 0, 1)
		if id == "Bola Torta":
			st.specials = {1: "tilt"}
			st.ball(1).pos = Vector2(1.06, 0.5) # cai na hora
			st.ball(0).pos = Vector2(0.6, 0.0)
		st.modifiers[0]["data"] = {"ball0": 3} if effect.needs_balls() > 0 else {"pocket": 2, "chosen": true} if effect.needs_pocket() else effect.new_data(st, 0)
		st.side_groups = [1, 2]
		var s := MatchState.create(st.players)
		NetProtocol.apply_state(s, NetProtocol.decode(NetProtocol.encode(NetProtocol.pack_state(st, 1))))
		t.shoot(1, Vector2(0.46, 0.5).angle() if id == "Bola Torta" else 0.05, 0.9)
		var real: Dictionary = NetProtocol.read_shot(t.last(2, "shot")["real"])
		var params := CardSystem.shot_params(s)
		PhysicsStep.strike(s.balls, real["angle"], real["power"], real["spin"], real["elevation"])
		PhysicsStep.simulate_to_rest(s.balls, C.MAX_SIM_TICKS, params)
		while PhysicsStep.any_moving(st.balls):
			t.server.tick()
		for b: SimBall in st.balls:
			if s.ball(b.id) == null or s.ball(b.id).pos.distance_to(b.pos) > 0.0001:
				return "%s: a bola %d parou em lugar diferente" % [id, b.id]
	return ""


## A roupa aparece para os outros, só com peças conhecidas, e trocar outra coisa não a apaga.
static func outfits() -> String:
	var t := Table.new(1)
	t.say(2, {"type": "hello", "v": NetProtocol.VERSION, "name": "Bia", "level": 1, "character": 2, "deck": Deck.BASE, "outfit": {"hat": "straw_hat", "shirt": "xyz", "skin": "../x"}})
	var seen: Dictionary = t.last(1, "room")["players"][1]["outfit"]
	# O título vai só pelo id, e um que não existe fica de fora
	t.say(3, {"type": "hello", "v": NetProtocol.VERSION, "name": "Caio", "level": 1, "character": 3, "deck": Deck.BASE, "title": "rep_2"})
	t.say(4, {"type": "hello", "v": NetProtocol.VERSION, "name": "Dani", "level": 1, "character": 4, "deck": Deck.BASE, "title": "[b]Dono[/b]"})
	if t.last(1, "room")["players"].map(func(p: Dictionary) -> String: return p["title"]).slice(1) != ["", "rep_2", ""]:
		return "título errado na sala"
	t.say(3, {"type": "leave"})
	t.say(4, {"type": "leave"})
	if seen != {"hat": "straw_hat"}:
		return "roupa errada: %s" % seen
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "power": "whirlpool"})
	if t.last(1, "room")["players"][1]["outfit"] != {"hat": "straw_hat"}:
		return "trocar o poder tirou a roupa"
	# Pele, cabelo, óculos e o pano no ombro antigo (que ia em "body") chegam aos outros
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "outfit": {"skin_tone": "deep", "hair": "ginger", "face": "glasses", "body": "towel", "neck": "lava"}})
	var want: Dictionary = {"skin_tone": "deep", "hair": "ginger", "face": "glasses", "neck": "towel"}
	if t.last(1, "room")["players"][1]["outfit"] != want:
		return "pele/cabelo/acessório errados: %s" % t.last(1, "room")["players"][1]["outfit"]
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "outfit": {}})
	if t.last(1, "room")["players"][1]["outfit"] != {}:
		return "não deu para tirar a roupa"
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "outfit": 7})
	t.say(2, {"type": "profile", "name": "Bia", "character": 2, "outfit": {"skin": "void"}})
	t.server.start()
	return "" if t.last(1, "start")["players"][1]["outfit"] == {"skin": "void"} else "a roupa não foi para a partida"


## Só dois modos: Normal é sinuca pura e Caótico tem cartas, poder e bolas especiais.
static func two_modes() -> String:
	for cards: bool in [false, true]:
		var t := Table.new(2)
		t.server.set_options("neon", cards, 1)
		if bool(t.last(2, "room")["cards"]) != cards:
			return "a sala não mostrou o modo"
		t.server.start()
		var s := MatchState.new()
		NetProtocol.apply_state(s, t.last(2, "turn")["state"])
		for m: MatchState in [t.server.state, s]:
			if CardSystem.enabled(m) != cards or CardSystem.has_power(m) != cards or m.specials.is_empty() == cards:
				return "modo errado com cartas = %s" % cards
	return ""


static func version_compare() -> String:
	if not UpdateCheck.is_newer("0.15.0", "0.14.0") or not UpdateCheck.is_newer("0.10.0", "0.9.5") or not UpdateCheck.is_newer("1.0.0", "0.99.9"):
		return "não viu a versão nova"
	for v: String in ["0.14.0", "0.13.9", "", "abc", "0.15", "x.y.z"]:
		if UpdateCheck.is_newer(v, "0.14.0"):
			return "'%s' não é mais nova que 0.14.0" % v
	return ""


## Quem criou a sala atualizou o jogo: a sala volta com o mesmo mapa, modo e tamanho.
static func room_ticket() -> String:
	var session := OnlineSession.new()
	session._create_server("neon", false, 2)
	session.server.set_size(4)
	session._entered = true
	var t: Dictionary = NetProtocol.decode(NetProtocol.encode(session.ticket()))
	session._clear()
	session.resume(PlayerProfile.new(), t)
	var s: MatchServer = session.server
	var ok: bool = s != null and s.map == "neon" and not s.cards_on and s.difficulty == 2 and s.slots.size() == 4
	session._clear()
	session.free()
	return "" if ok else "a sala voltou diferente"


## A chave: todo mundo entra uma vez, os amigos ficam espalhados e sobra um campeão.
static func cup_bracket() -> String:
	var rng := RandomNumberGenerator.new()
	for n: int in [4, 8]:
		for humans: int in range(1, n + 1):
			var people: Array[Dictionary] = []
			for i: int in n:
				people.append({"seat": i + 1 if i < humans else 0, "name": "P%d" % i, "character": i, "outfit": {}})
			var c: Cup = Cup.create(people, rng)
			var names: Dictionary = {}
			for e: Dictionary in c.entrants:
				names[e["name"]] = true
			if names.size() != n:
				return "alguém sumiu da chave de %d" % n
			var bot_games: int = 0
			for m: Dictionary in c.matches():
				bot_games += 1 if int(c.entrants[m["a"]]["seat"]) + int(c.entrants[m["b"]]["seat"]) == 0 else 0
			if bot_games != maxi(n / 2 - humans, 0):
				return "%d pessoas em %d vagas: %d jogos só de bots" % [humans, n, bot_games]
			while c.champion() < 0:
				for m: Dictionary in c.matches():
					m["winner"] = m["b"]
				c.advance()
				var back: Cup = Cup.unpack(NetProtocol.decode(NetProtocol.encode(c.pack())))
				if back == null or back.rounds != c.rounds or back.entrants[1]["name"] != c.entrants[1]["name"]:
					return "a chave mudou pela rede"
			if c.rounds.size() != (3 if n == 8 else 2):
				return "número de fases errado"
	return "" if Cup.unpack({"entrants": [], "rounds": [[[0, 1, 9]]]}) == null else "aceitou chave quebrada"


static func _run_cup(t: Table, until: Callable, seconds: float) -> bool:
	for i: int in int(seconds * C.TICK_HZ):
		if until.call():
			return true
		t.server.tick()
	return until.call()


## Torneio de 4 pessoas do começo ao fim: quem acaba assiste, a final junta todos, e o dono volta à sala.
## Campeonato do Solo: uma pessoa e bots, sem relógio na vez e com as cartas do nível dela.
static func solo_cup() -> String:
	var t := Table.new(1)
	t.server.solo = true
	if not t.server.set_size(8, true):
		return "não abriu 8 vagas"
	t.server.set_options("neon", true, 1, 3)
	t.server.start()
	var cup: CupServer = t.server.cup
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.PLAY, 10.0):
		return "a primeira fase não começou"
	var mine: Array = (cup.get("_tables") as Array).filter(func(m: MatchServer) -> bool: return m != null)
	if mine.size() != 1 or not mine[0].solo:
		return "só a mesa da pessoa deveria ser jogada"
	var table: MatchServer = mine[0]
	if not _run_cup(t, func() -> bool: return table.step == MatchServer.Step.HUMAN, 90.0):
		return "a vez da pessoa não chegou"
	table.set("_time", MatchServer.TURN_TIME + 5.0)
	table.tick()
	if table.step != MatchServer.Step.HUMAN:
		return "um bot tacou no lugar da pessoa"
	table._forfeit(1 - table.slots.find(1), "fim")
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.DONE, 40.0) or cup.cup.champion() < 0:
		return "perdeu e o campeonato não chegou ao campeão"
	return ""


static func cup_flow() -> String:
	var t := Table.new(3)
	if not t.server.set_size(4, true) or t.server.set_size(2):
		return "tamanho do torneio errado"
	t.server.set_options("neon", true, 1, 3)
	t.hello(4)
	t.server.start()
	var cup: CupServer = t.server.cup
	if t.last(1, "cup").get("phase") != "break" or t.last(4, "cup")["cup"]["entrants"].size() != 4:
		return "a chave não apareceu antes da primeira fase"
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.PLAY, 10.0):
		return "a primeira fase não começou"
	var tables: Array[MatchServer] = cup.get("_tables")
	if tables[0].state.per_group != 3 or int(t.last(1, "start")["balls"]) != 3 or tables[0].first_game == tables[1].first_game:
		return "mesa errada"
	var a: Array[int] = tables[0].slots.duplicate()
	var b: Array[int] = tables[1].slots.duplicate()
	if 0 in a or 0 in b or a[0] in b:
		return "confrontos errados: %s %s" % [a, b]
	var b_game: int = int(t.last(b[0], "start")["game"])
	tables[0]._forfeit(0, "fim")
	if not _run_cup(t, func() -> bool: return tables[0] == null, 10.0):
		return "a mesa que acabou não fechou"
	for seat: int in a:
		var s: Dictionary = t.last(seat, "start")
		if int(s["game"]) != b_game or int(s["you"]) != -1:
			return "quem acabou não foi assistir"
		for slot: Dictionary in s["state"]["slots"]:
			if not (slot["hand"] as Array).is_empty():
				return "quem assiste vê as cartas"
	# Quem assiste não mexe em nada
	var before: int = tables[1].state.shot_count
	for m: Dictionary in [{"type": "power"}, {"type": "steal", "id": "long_aim"}, {"type": "golden_vote", "gold": false}, {"type": "watch"}, {"type": "rematch"}, {"type": "sync"},
			{"type": "play_card", "index": 0, "id": "long_aim"}, {"type": "place", "cx": 0.0, "cy": 0.0}]:
		t.say(a[1], m)
	t.shoot(a[1], 0.0, 0.8)
	if tables[1].state.shot_count != before or tables[1].step == MatchServer.Step.ROLLING:
		return "quem só assiste conseguiu jogar"
	tables[1]._forfeit(1, "fim")
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.BREAK, 10.0) or cup.cup.matches().size() != 1:
		return "não foi para a final"
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.PLAY, 12.0):
		return "a final não começou"
	tables = cup.get("_tables")
	if tables[0].slots != [a[0], b[1]] or tables[0].seats.size() != 4 or int(t.last(a[1], "start")["you"]) != -1:
		return "final errada: %s" % [tables[0].slots]
	tables[0]._forfeit(1, "fim")
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.DONE, 10.0):
		return "o torneio não acabou"
	if int(cup.cup.entrants[cup.cup.champion()]["seat"]) != b[1]:
		return "campeão errado"
	t.say(2, {"type": "rematch"})
	t.server.tick()
	if t.server.step != MatchServer.Step.CUP:
		return "um convidado levou todos para a sala"
	t.say(1, {"type": "rematch"})
	t.server.tick()
	return "" if t.server.step == MatchServer.Step.LOBBY and t.last(3, "room")["cup"] and t.server.slots.size() == 4 else "não voltou para a sala"


## Quem sai perde na hora, quem some perde depois do prazo e volta como espectador, e um bot
## fica no lugar de quem saiu entre as fases.
static func cup_leaving() -> String:
	var t := Table.new(1)
	t.server.set_size(4, true)
	for seat: int in [2, 3, 4, 5]:
		t.hello(seat)
	if t.server.slots.size() != 8:
		return "o quinto não virou torneio de 8"
	t.server.start()
	var cup: CupServer = t.server.cup
	t.hello(6)
	if t.last(6, "refused").get("reason") != "in_match":
		return "entrou gente no meio do torneio"
	_run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.PLAY, 10.0)
	var tables: Array[MatchServer] = cup.get("_tables")
	var at: Dictionary = cup.get("_at")
	t.server.set_online(2, false)
	var lost: int = at[2]
	var lost_game: MatchServer = tables[lost]
	t.server.set_online(2, true)
	t.server.handle(2, NetProtocol.decode(NetProtocol.encode({"type": "sync"})))
	if int(t.last(2, "start")["you"]) != lost_game.slots.find(2):
		return "voltou para o lugar errado"
	var left: int = at[3]
	var left_slot: int = tables[left].slots.find(3)
	t.server.remove(3)
	if tables[left].step != MatchServer.Step.OVER or tables[left].state.winner_side != 1 - left_slot:
		return "quem saiu não perdeu"
	# Some de vez quem ainda joga: perde depois do prazo, mas o lugar na sala é dele
	t.server.set_online(2, false)
	if lost_game.step != MatchServer.Step.OVER and not _run_cup(t, func() -> bool: return lost_game.step == MatchServer.Step.OVER, 95.0):
		return "quem sumiu continua jogando"
	if not t.server.seats.has(2):
		return "quem sumiu perdeu o lugar"
	t.hello(2)
	if t.last(2, "cup").is_empty():
		return "quem voltou não recebeu a chave"
	# O dono e os outros também acabam: a fase fecha e sobra alguém
	for table: MatchServer in tables:
		if table != null and table.step != MatchServer.Step.OVER:
			table._forfeit(0, "fim")
	if not _run_cup(t, func() -> bool: return cup.phase == CupServer.Phase.BREAK, 12.0):
		return "a fase não fechou"
	var next: int = 0
	for m: Dictionary in cup.cup.matches():
		for k: String in ["a", "b"]:
			next = maxi(next, int(cup.cup.entrants[m[k]]["seat"]))
	if next > 1:
		t.server.remove(next)
		if cup.cup.entrant_of(next) >= 0:
			return "quem saiu entre as fases continua na chave"
	# Daqui em diante sozinho, com bots: o torneio sempre chega ao fim
	for i: int in 4:
		_run_cup(t, func() -> bool: return cup.phase != CupServer.Phase.BREAK, 12.0)
		for table: MatchServer in cup.get("_tables"):
			if table != null:
				table._forfeit(0, "fim")
		_run_cup(t, func() -> bool: return cup.phase != CupServer.Phase.PLAY, 12.0)
	if cup.phase != CupServer.Phase.DONE:
		return "travou na fase %d" % cup.phase
	_run_cup(t, func() -> bool: return t.server.step == MatchServer.Step.LOBBY, 95.0)
	return "" if t.server.step == MatchServer.Step.LOBBY else "ninguém voltou para a sala"


## O tamanho escolhido chega para todos e a partida termina com menos bolas.
static func match_size() -> String:
	var t := Table.new(2)
	for n: int in [3, 5, 7]:
		t.server.set_options("neon", false, 1, n)
		if int(t.last(2, "room")["balls"]) != n:
			return "o convidado não vê o tamanho"
		t.server.start()
		if t.server.state.per_group != n or t.server.state.remaining_in_group(MatchState.Group.SOLIDS) != n or int(t.last(2, "start")["balls"]) != n:
			return "partida com o tamanho errado"
		var mine: MatchState = MatchState.create([{"name": "a", "side": 0, "is_bot": false, "difficulty": 0}, {"name": "b", "side": 1, "is_bot": false, "difficulty": 0}] as Array[Dictionary], n)
		NetProtocol.apply_state(mine, t.last(2, "start")["state"])
		if mine.balls.size() != t.server.state.balls.size():
			return "mesas com números de bolas diferentes"
		t.server.to_lobby()
	return ""
