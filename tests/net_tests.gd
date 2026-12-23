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
		say(seat, {"type": "hello", "v": NetProtocol.VERSION, "name": "Ana", "level": level, "character": seat})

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
		session.server.handle(seat, {"type": "hello", "v": NetProtocol.VERSION, "name": "Ana", "level": 1, "character": seat})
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
			s.card_slots[1]["hand"] = ["ice_table"] as Array[String]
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
		if "one_eye" in CardSystem.hand(mine, 4 - from) or "ice_table" in CardSystem.hand(mine, 4 - from):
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
	var hand: Array[String] = ["blocked_pocket", "inverted_cue"]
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
	t.shoot(1, 0.0, 0.9)
	var shot: Dictionary = t.last(1, "shot")
	if absf(float(shot["real"]["p"]) - 0.18) > 0.001 or absf(float(shot["p"]) - 0.9) > 0.001:
		return "o taco invertido não valeu: %s" % shot
	return ""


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
	if s.specials != st.specials or s.specials.size() != 3:
		return "as bolas especiais não chegaram: %s" % s.specials
	st.is_break = false
	st.modifiers.clear()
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
	for id: String in CardLibrary.all_ids() + CardLibrary.power_ids():
		var effect: CardEffect = CardLibrary.get_card(id).effect
		if effect.target == CardEffect.Target.INSTANT:
			continue
		var t := Table.new(2)
		t.server.start()
		var st: MatchState = t.server.state
		st.is_break = false
		st.modifiers.clear()
		CardSystem.add_modifier(st, id, 0, 1)
		st.modifiers[0]["data"] = {"ball0": 3} if effect.needs_balls() > 0 else {"pocket": 2, "chosen": true} if effect.needs_pocket() else effect.new_data(st, 0)
		st.side_groups = [1, 2]
		var s := MatchState.create(st.players)
		NetProtocol.apply_state(s, NetProtocol.decode(NetProtocol.encode(NetProtocol.pack_state(st, 1))))
		t.shoot(1, 0.05, 0.9)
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
	t.say(2, {"type": "hello", "v": NetProtocol.VERSION, "name": "Bia", "level": 1, "character": 2, "outfit": {"hat": "straw_hat", "shirt": "xyz", "skin": "../x"}})
	var seen: Dictionary = t.last(1, "room")["players"][1]["outfit"]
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
