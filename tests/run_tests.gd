extends SceneTree
## Testes da simulação e das regras.
## Rodar: Godot --headless --script res://tests/run_tests.gd
## O resultado também vai para user://test_results.txt

const C = preload("res://simulation/constants.gd")

var _passed: int = 0
var _failed: int = 0
var _log: PackedStringArray = []


func _initialize() -> void:
	_run("bola para por causa do atrito", _test_ball_stops)
	_run("batida de frente transfere a velocidade", _test_head_on_collision)
	_run("bola quica na tabela", _test_cushion_bounce)
	_run("bola entra na caçapa do canto", _test_corner_pocket)
	_run("bola entra na caçapa do meio", _test_side_pocket)
	_run("simulação é determinística", _test_deterministic)
	_run("saída não deixa bola sobreposta", _test_break_no_overlap)
	_run("branca encaçapada é falta e volta pra mesa", _test_scratch_foul)
	_run("primeira bola encaçapada define o grupo", _test_group_assignment)
	_run("8 antes da hora perde", _test_early_eight_loses)
	_run("bot difícil encaçapa tacada simples", _test_bot_easy_shot)
	_run("2v2 alterna os lados A1 B1 A2 B2", _test_2v2_turn_order)
	_run("partida bot x bot chega ao fim", _test_bot_match_ends)

	var summary := "%d passaram, %d falharam" % [_passed, _failed]
	_log.append(summary)
	print(summary)
	var f := FileAccess.open("user://test_results.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log))
	quit(1 if _failed > 0 else 0)


func _run(name: String, test: Callable) -> void:
	var err: String = test.call()
	if err == "":
		_passed += 1
		_log.append("OK   " + name)
	else:
		_failed += 1
		_log.append("FAIL " + name + " -> " + err)
	print(_log[-1])


func _two_players() -> Array[Dictionary]:
	return [
		{"name": "A", "side": 0, "is_bot": false, "difficulty": 0},
		{"name": "B", "side": 1, "is_bot": false, "difficulty": 0},
	]


func _test_ball_stops() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.5, 0.0))]
	balls[0].vel = Vector2(0.3, 0.0)
	PhysicsStep.simulate_to_rest(balls)
	if balls[0].is_moving():
		return "ainda se movendo"
	if balls[0].pos.x <= -0.5:
		return "não andou"
	return ""


func _test_head_on_collision() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.3, 0.0)), SimBall.new(1, Vector2(0.0, 0.0))]
	balls[0].vel = Vector2(1.5, 0.0)
	var events: Array[Dictionary] = []
	for i: int in 60:
		PhysicsStep.tick(balls, events)
	if events.is_empty() or events[0]["type"] != "collision":
		return "sem colisão"
	if balls[1].vel.x <= balls[0].vel.x:
		return "a bola 1 devia estar mais rápida que a branca"
	return ""


func _test_cushion_bounce() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(0.5, 0.0))]
	balls[0].vel = Vector2(0.0, 1.5)
	var events := PhysicsStep.simulate_to_rest(balls)
	var bounced := false
	for e: Dictionary in events:
		if e["type"] == "cushion":
			bounced = true
	if not bounced:
		return "não bateu na tabela"
	if absf(balls[0].pos.y) > C.HALF_W:
		return "saiu da mesa"
	return ""


func _test_corner_pocket() -> String:
	var balls: Array[SimBall] = [SimBall.new(1, Vector2(0.6, 0.0))]
	var target: Vector2 = SimTable.pockets()[5]
	balls[0].vel = (target - balls[0].pos).normalized() * 2.0
	var events := PhysicsStep.simulate_to_rest(balls)
	for e: Dictionary in events:
		if e["type"] == "pocket" and int(e["pocket"]) == 5:
			return ""
	return "não caiu (pos final %s)" % balls[0].pos


func _test_side_pocket() -> String:
	var balls: Array[SimBall] = [SimBall.new(1, Vector2(0.0, 0.0))]
	balls[0].vel = Vector2(0.0, 1.2)
	var events := PhysicsStep.simulate_to_rest(balls)
	for e: Dictionary in events:
		if e["type"] == "pocket" and int(e["pocket"]) == 4:
			return ""
	return "não caiu (pos final %s)" % balls[0].pos


func _test_deterministic() -> String:
	var a := MatchState.create(_two_players())
	var b := MatchState.create(_two_players())
	PhysicsStep.strike(a.balls, 0.03, 1.0)
	PhysicsStep.strike(b.balls, 0.03, 1.0)
	PhysicsStep.simulate_to_rest(a.balls)
	PhysicsStep.simulate_to_rest(b.balls)
	for i: int in a.balls.size():
		if a.balls[i].pos != b.balls[i].pos or a.balls[i].pocketed != b.balls[i].pocketed:
			return "bola %d diferente" % i
	return ""


func _test_break_no_overlap() -> String:
	var s := MatchState.create(_two_players())
	PhysicsStep.strike(s.balls, 0.0, 1.0)
	PhysicsStep.simulate_to_rest(s.balls)
	if PhysicsStep.any_moving(s.balls):
		return "não parou"
	for i: int in s.balls.size():
		var a: SimBall = s.balls[i]
		if a.pocketed:
			continue
		if absf(a.pos.x) > C.HALF_L or absf(a.pos.y) > C.HALF_W:
			return "bola %d fora da mesa" % a.id
		for j: int in range(i + 1, s.balls.size()):
			var b: SimBall = s.balls[j]
			if not b.pocketed and a.pos.distance_to(b.pos) < C.BALL_RADIUS * 1.9:
				return "bolas %d e %d sobrepostas" % [a.id, b.id]
	return ""


func _test_scratch_foul() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.ball(0).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 3},
		{"type": "pocket", "ball": 0, "pocket": 0},
	]
	var r := Rules.resolve_shot(s, events)
	if not r["foul"]:
		return "não marcou falta"
	if s.ball(0).pocketed:
		return "branca não voltou"
	if s.turn_index != 1:
		return "vez não passou"
	return ""


func _test_group_assignment() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.ball(10).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 10},
		{"type": "pocket", "ball": 10, "pocket": 2},
	]
	var r := Rules.resolve_shot(s, events)
	if s.side_groups[0] != MatchState.Group.STRIPES or s.side_groups[1] != MatchState.Group.SOLIDS:
		return "grupos errados %s" % [s.side_groups]
	if not r["continue_turn"] or s.turn_index != 0:
		return "devia continuar jogando"
	return ""


func _test_early_eight_loses() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	s.ball(8).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 2},
		{"type": "pocket", "ball": 8, "pocket": 2},
	]
	var r := Rules.resolve_shot(s, events)
	if not r["game_over"] or s.winner_side != 1:
		return "lado 1 devia vencer"
	return ""


func _test_bot_easy_shot() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	# Só a branca e a bola 1 na mesa, alinhadas com a caçapa do canto
	for b: SimBall in s.balls:
		if b.id != 0 and b.id != 1:
			b.pocketed = true
	s.ball(0).pos = Vector2(0.2, 0.15)
	s.ball(1).pos = Vector2(0.6, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var hits: int = 0
	for attempt: int in 5:
		var sim := s.clone()
		var shot := BotPlayer.choose_shot(sim, BotPlayer.Difficulty.HARD, rng)
		PhysicsStep.strike(sim.balls, shot["angle"], shot["power"])
		PhysicsStep.simulate_to_rest(sim.balls)
		if sim.ball(1).pocketed and not sim.ball(0).pocketed:
			hits += 1
	if hits < 4:
		return "acertou só %d de 5" % hits
	return ""


func _test_2v2_turn_order() -> String:
	var players: Array[Dictionary] = [
		{"name": "A1", "side": 0, "is_bot": false, "difficulty": 0},
		{"name": "B1", "side": 1, "is_bot": false, "difficulty": 0},
		{"name": "A2", "side": 0, "is_bot": true, "difficulty": 1},
		{"name": "B2", "side": 1, "is_bot": true, "difficulty": 1},
	]
	var s := MatchState.create(players)
	var order: PackedStringArray = []
	for i: int in 4:
		order.append(s.current_player()["name"])
		s.is_break = false
		Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if ",".join(order) != "A1,B1,A2,B2":
		return "ordem %s" % ",".join(order)
	return ""


func _test_bot_match_ends() -> String:
	var players: Array[Dictionary] = [
		{"name": "A", "side": 0, "is_bot": true, "difficulty": 2},
		{"name": "B", "side": 1, "is_bot": true, "difficulty": 1},
	]
	var s := MatchState.create(players)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var start: int = Time.get_ticks_msec()
	for shot: int in 150:
		var p: Dictionary = s.current_player()
		var choice := BotPlayer.choose_shot(s.clone(), int(p["difficulty"]), rng)
		PhysicsStep.strike(s.balls, choice["angle"], choice["power"])
		var events := PhysicsStep.simulate_to_rest(s.balls)
		Rules.resolve_shot(s, events)
		if s.is_over():
			print("  partida terminou em %d tacadas (%d ms), lado %d venceu" % [s.shot_count, Time.get_ticks_msec() - start, s.winner_side])
			return ""
	return "não terminou em 150 tacadas"
