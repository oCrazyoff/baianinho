class_name GoldenTests
extends RefCounted
## Testes da tacada de ouro (GoldenShot), na regra pura e no online.

const EIGHT_IN: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 8}, {"type": "pocket", "ball": 8, "pocket": 0}]
const MISS: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 8}]
const BOTH_IN: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 8}, {"type": "pocket", "ball": 8, "pocket": 0}, {"type": "pocket", "ball": 0, "pocket": 3}]


static func _match(n: int) -> MatchState:
	var players: Array[Dictionary] = []
	for i: int in n:
		players.append({"name": "J%d" % i, "side": i % 2, "is_bot": false, "difficulty": 1})
	var s := MatchState.create(players)
	s.is_break = false
	s.side_groups = [1, 2]
	s.ball(8).pocketed = true
	return s


static func flow() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	# Os dois querem acabar: vence quem não derrubou a 8
	var s := _match(2)
	Rules.resolve_shot(s, EIGHT_IN)
	GoldenShot.vote(s, 0, false)
	if GoldenShot.all_voted(s) or GoldenShot.vote(s, 0, true):
		return "votou duas vezes ou contou antes da hora"
	GoldenShot.vote(s, 1, false)
	if GoldenShot.close_vote(s, rng).get("winner_side") != 1:
		return "acabar devia dar a vitória ao outro lado"
	# 2v2 com votos empatados: tacada de ouro, todos no mesmo lugar
	s = _match(4)
	Rules.resolve_shot(s, EIGHT_IN)
	for i: int in 4:
		GoldenShot.vote(s, i, i % 2 == 0)
	if not GoldenShot.close_vote(s, rng).is_empty() or not GoldenShot.shooting(s):
		return "empate nos votos devia ir para a tacada de ouro"
	if s.legal_targets() != [8] or s.turn_index != 1:
		return "alvo %s, vez %d" % [s.legal_targets(), s.turn_index]
	var spots: Array = []
	var order: Array[int] = []
	for events: Array[Dictionary] in [EIGHT_IN, MISS, BOTH_IN, EIGHT_IN]:
		GoldenShot.place(s)
		spots.append([s.ball(0).pos, s.ball(8).pos])
		order.append(s.turn_index)
		s.ball(0).pos = Vector2.ZERO
		var r: Dictionary = Rules.resolve_shot(s, events)
		if r["game_over"]:
			return "acabou cedo"
	if order != [1, 2, 3, 0] or spots.any(func(p: Array) -> bool: return p != spots[0]):
		return "ordem %s, lugares %s" % [order, spots]
	# 1 a 1 (a branca junto não conta): vota de novo, e desta vez alguém vence
	if not GoldenShot.voting(s) or s.golden["round"] != 2 or s.golden["votes"] != [-1, -1, -1, -1]:
		return "o empate devia votar de novo: %s" % s.golden
	for i: int in 4:
		GoldenShot.vote(s, i, true)
	GoldenShot.close_vote(s, rng)
	var last: Dictionary = {}
	for i: int in 4:
		last = Rules.resolve_shot(s, EIGHT_IN if s.turn_index != 1 else MISS)
	if last["game_over"] or last["golden"] != "saved" or not s.golden.is_empty():
		return "quem derrubou a 8 ganhou: o jogo devia continuar: %s" % last
	return ""


## Quem derrubou a 8 ganha a disputa: bolas, cartas, giz e poder voltam como estavam.
static func resume() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for cue_fell: bool in [false, true]:
		for loser_wins: bool in [true, false]:
			var s := _match(2)
			var deck: Array[String] = CardLibrary.unlocked_ids(99)
			CardSystem.setup(s, [deck, deck], [{}, {}], 4)
			s.ball(3).pocketed = true
			s.ball(5).pos = Vector2(0.3, 0.21)
			var hand: Array[String] = CardSystem.hand(s, 0).duplicate()
			var events: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 8, "pocket": 0}]
			if cue_fell:
				s.ball(0).pocketed = true
				events.append({"type": "pocket", "ball": 0, "pocket": 1})
			Rules.resolve_shot(s, events)
			var chalk: int = int(s.golden["saved"]["slots"][0]["chalk"])
			GoldenShot.vote(s, 0, true)
			GoldenShot.vote(s, 1, true)
			GoldenShot.close_vote(s, rng)
			var copy: MatchState = s.clone() # quem roda a partida também simula em cópias
			copy.golden["saved"]["balls"].clear()
			var last: Dictionary = {}
			for i: int in 2:
				last = Rules.resolve_shot(s, EIGHT_IN if (s.turn_index == 0) == loser_wins else MISS)
			if not loser_wins:
				if not last["game_over"] or s.winner_side != 1 or last["message"] != "Tacada de ouro: 1 a 0!":
					return "o outro lado devia vencer: %s" % last
				continue
			if s.is_over() or s.turn_index != 1 or s.cue_free != cue_fell or s.ball(8).pocketed or s.ball(0).pocketed:
				return "voltou errado: vez %d, branca livre %s" % [s.turn_index, s.cue_free]
			if not s.ball(3).pocketed or s.ball(5).pos != Vector2(0.3, 0.21) or s.balls.size() != 16:
				return "as bolas não voltaram"
			if CardSystem.hand(s, 0) != hand or CardSystem.chalk(s, 0) != chalk or not CardSystem.has_power(s):
				return "as cartas não voltaram"
	return ""


## Os bots mostram a dificuldade: acertam às vezes, então a disputa decide.
static func fair() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var rate: Array[float] = []
	for difficulty: int in 3:
		var hits: int = 0
		for i: int in 40:
			var s := _match(2)
			Rules.resolve_shot(s, EIGHT_IN)
			GoldenShot.close_vote(s, rng)
			if s.golden["cue"] == SimTable.head_spot():
				return "não achou uma jogada boa"
			var shot: Dictionary = BotPlayer.choose_shot(s.clone(), difficulty, rng)
			PhysicsStep.strike(s.balls, shot["angle"], shot["power"])
			var events: Array[Dictionary] = PhysicsStep.simulate_to_rest(s.balls)
			hits += int(Rules.resolve_shot(s, events)["golden"] == "hit")
		rate.append(hits / 40.0)
	print("  tacada de ouro: bots acertam ", rate)
	return "" if rate[2] > 0.5 and rate[2] >= rate[0] and rate[0] < 0.8 else "acertos: %s" % [rate]


static func _to_vote(t: NetTests.Table) -> bool:
	t.server.start()
	var s: MatchState = t.server.state
	s.is_break = false
	s.side_groups = [1, 2]
	s.turn_index = 0
	s.ownerless.clear()
	s.specials.clear() # nem bola especial nem carta de bot desvia a 8
	for slot: Dictionary in s.card_slots:
		slot["hand"].clear()
	t.server.call("_begin_turn")
	s.modifiers.clear()
	# Derruba a 8 de verdade: ela na boca da caçapa, com a branca atrás
	for b: SimBall in s.balls:
		if b.id not in [0, 8, 1, 9]:
			b.pocketed = true
	s.ball(1).pos = Vector2(-0.6, 0.3)
	s.ball(9).pos = Vector2(-0.6, -0.3)
	s.ball(8).pos = SimTable.pocket_aim_point(2)
	s.ball(0).pos = Vector2(0.5, 0.0)
	t.shoot(1, (s.ball(8).pos - s.ball(0).pos).angle(), 0.4)
	return t.run_until(MatchServer.Step.VOTE)


static func online() -> String:
	for cards: bool in [true, false]:
		var t := NetTests.Table.new(2, cards)
		if not _to_vote(t):
			return "não chegou na votação"
		t.say(1, {"type": "golden_vote", "gold": true})
		t.say(1, {"type": "golden_vote", "gold": false})
		if t.last(2, "golden")["state"]["golden"]["votes"] != [1.0, -1.0]:
			return "voto errado: %s" % t.last(2, "golden")["state"]["golden"]
		t.say(2, {"type": "golden_vote", "gold": false})
		if not t.run_until(MatchServer.Step.HUMAN, 5.0):
			return "a disputa não começou"
		var spots: Array = []
		for seat: int in [2, 1]:
			var turn: Dictionary = t.last(1, "turn")["state"]
			if t.server.slots[int(turn["turn"])] != seat:
				return "vez errada"
			var mirror := MatchState.create(t.server.state.players)
			NetProtocol.apply_state(mirror, turn)
			var seen: Dictionary = t.server.state.golden.duplicate()
			seen.erase("saved")
			if mirror.golden != seen or not GoldenShot.shooting(mirror):
				return "a tela recebeu outra coisa: %s" % mirror.golden
			spots.append([mirror.ball(0).pos, mirror.ball(8).pos])
			var angle: float = 0.0 # um joga para o nada, o outro acerta
			var power: float = 0.05
			if seat == 1:
				power = GoldenShot.TRY_POWER
				angle = (mirror.ball(8).pos - mirror.ball(0).pos).angle() - 0.6
				for i: int in 1200:
					if GoldenShot._goes_in([mirror.ball(0), mirror.ball(8)] as Array[SimBall], angle):
						break
					angle += 0.001
			var m: Dictionary = NetProtocol.pack_shot(angle, power, Vector2.ZERO, 0.0)
			m["type"] = "shot"
			t.say(seat, m)
			if seat == 2:
				t.run_until(MatchServer.Step.PAUSE)
				t.run_until(MatchServer.Step.HUMAN, 5.0)
		if spots[0] != spots[1]:
			return "lugares diferentes: %s" % [spots]
		if not t.run_until(MatchServer.Step.PAUSE) or t.last(2, "result")["result"].get("golden") != "saved":
			return "devia voltar ao jogo: %s" % t.last(1, "result").get("result")
		if not t.run_until(MatchServer.Step.HUMAN, 5.0) or t.server.state.turn_index != 1 or CardSystem.enabled(t.server.state) != cards:
			return "o jogo não continuou"
		if t.last(2, "turn")["state"]["golden"] != {} or t.server.state.ball(1).pos != Vector2(-0.6, 0.3):
			return "a tela não voltou para o jogo"
	return ""


static func online_away() -> String:
	var t := NetTests.Table.new(3)
	if not _to_vote(t):
		return "não chegou na votação"
	t.say(1, {"type": "golden_vote", "gold": false})
	t.server.set_online(2, false)
	t.server.remove(3)
	if not t.run_until(MatchServer.Step.PAUSE, 0.1) and t.server.step != MatchServer.Step.VOTE:
		return "saiu da votação antes da hora"
	t.server.sync_all()
	if t.last(1, "golden").is_empty():
		return "quem volta não vê a votação"
	for i: int in int(40.0 * 120.0):
		t.server.tick()
		if t.server.step != MatchServer.Step.VOTE:
			break
	return "" if t.server.step in [MatchServer.Step.BOT, MatchServer.Step.HUMAN, MatchServer.Step.OVER] else "travou na votação"
