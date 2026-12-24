class_name BotPlayer
extends RefCounted
## Bot: escolhe a melhor combinação de bola + caçapa, testa algumas tacadas
## candidatas na mesma simulação e aplica um erro proporcional à dificuldade.

enum Difficulty { EASY, MEDIUM, HARD }

const C = preload("res://simulation/constants.gd")

# Desvio padrão do erro de ângulo (rad) e de força (fração) por dificuldade
const ANGLE_ERROR: Array[float] = [0.045, 0.016, 0.005]
const POWER_ERROR: Array[float] = [0.18, 0.08, 0.03]
const CANDIDATES_TO_TEST: Array[int] = [1, 3, 6]
const MAX_CUT_ANGLE: float = deg_to_rad(78.0)


static func difficulty_name(d: int) -> String:
	return ["Fácil", "Médio", "Difícil"][clampi(d, 0, 2)]


## Devolve {"angle": float, "power": float}. Leva em conta as cartas ativas.
static func choose_shot(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Dictionary:
	var plan := Plan.new(state, difficulty, rng)
	while not plan.advance(C.MAX_SIM_TICKS):
		pass
	return plan.shot


## A escolha feita aos poucos, para não travar o jogo de quem roda a partida: crie, chame
## `advance` até devolver true e use `shot`. Antes disso, `shot` é a melhor aposta até agora.
class Plan:
	extends RefCounted

	const TEST_TICKS: int = C.TICK_HZ * 10

	var shot: Dictionary = {}
	var _state: MatchState
	var _difficulty: int
	var _rng: RandomNumberGenerator
	var _tests: Array[Dictionary] = [] # candidatas que ainda faltam testar
	var _params: ShotParams
	var _sim: MatchState # a que está sendo testada (null = nenhuma)
	var _events: Array[Dictionary] = []
	var _ticks: int = 0
	var _done: bool = false

	## `state` precisa ser uma cópia: a conta continua depois.
	func _init(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> void:
		_state = state
		_difficulty = clampi(difficulty, 0, 2)
		_rng = rng
		if state.is_break:
			shot = {"angle": (SimTable.foot_spot() - state.ball(0).pos).angle(), "power": 1.0}
			return
		var list: Array[Dictionary] = BotPlayer._candidates(state)
		if list.is_empty():
			shot = BotPlayer._safety_shot(state)
			return
		shot = list[0]
		# Bot fácil às vezes escolhe uma opção pior
		if _difficulty == Difficulty.EASY and list.size() > 1 and rng.randf() < 0.4:
			shot = list[rng.randi_range(0, mini(2, list.size() - 1))]
			return
		_tests = list.slice(0, CANDIDATES_TO_TEST[_difficulty])

	## Anda até `ticks` passos da simulação. true = escolheu.
	func advance(ticks: int) -> bool:
		while ticks > 0 and not _done:
			if _tests.is_empty():
				_finish()
				break
			if _sim == null:
				_sim = _state.clone()
				_params = CardSystem.shot_params(_state) # um por tacada: a Mesa Torta e as especiais se gastam
				_events.clear()
				_ticks = 0
				PhysicsStep.strike(_sim.balls, _tests[0]["angle"], _tests[0]["power"])
			ticks -= 1
			_ticks += 1
			if PhysicsStep.tick(_sim.balls, _events, _params) and _ticks < TEST_TICKS:
				continue
			# Fica com a primeira que funciona
			_sim = null
			var c: Dictionary = _tests.pop_front()
			if BotPlayer._worked(_events, c):
				shot = c
				_tests.clear()
		return _done

	func _finish() -> void:
		_done = true
		var error: float = CardSystem.bot_error_scale(_state, _state.turn_index)
		shot = {"angle": float(shot["angle"]) + _rng.randfn(0.0, ANGLE_ERROR[_difficulty] * error),
			"power": clampf(float(shot["power"]) * (1.0 + _rng.randfn(0.0, POWER_ERROR[_difficulty] * error)), 0.08, 1.0)}


## Depois da falta do outro lado: onde o bot põe a branca. Procura a bola legal com o
## caminho mais curto até uma caçapa e fica reto atrás dela. O fácil erra um pouco o lugar.
static func choose_place(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Vector2:
	var best: Vector2 = state.ball(0).pos
	var best_d: float = INF
	var params: ShotParams = CardSystem.shot_params(state)
	for tid: int in state.legal_targets():
		var t: SimBall = state.ball(tid)
		for i: int in SimTable.pockets().size():
			var aim: Vector2 = SimTable.pocket_aim_point(i)
			var d: float = t.pos.distance_to(aim)
			if d >= best_d or d < 0.001 or params.is_blocked(i, tid) or not _path_clear(state, t.pos, aim, [0, tid]):
				continue
			var back: Vector2 = (t.pos - aim) / d
			for gap: float in [0.32, 0.22, 0.45, 0.14]:
				var p: Vector2 = t.pos + back * gap
				if SimTable.can_place(state.balls, p) and _path_clear(state, p, t.pos, [0, tid]):
					best = p
					best_d = d
					break
	if clampi(difficulty, 0, 2) == 0:
		var off: Vector2 = SimTable.nearest_place(state.balls, best + Vector2(rng.randfn(0.0, 0.12), rng.randfn(0.0, 0.12)))
		if off.is_finite():
			best = off
	return best


## Bola + caçapa com caminho livre, da melhor para a pior.
static func _candidates(state: MatchState) -> Array[Dictionary]:
	var cue: SimBall = state.ball(0)
	var candidates: Array[Dictionary] = []
	var targets: Array[int] = state.legal_targets()
	var pockets: Array[Vector2] = SimTable.pockets()
	var params: ShotParams = CardSystem.shot_params(state)

	for tid: int in targets:
		if params.must_hit >= 0 and tid != params.must_hit:
			continue # o Ímã leva a branca para essa, mire onde mirar
		var t: SimBall = state.ball(tid)
		for pocket_i: int in pockets.size():
			if params.is_blocked(pocket_i, tid):
				continue
			var aim_point: Vector2 = SimTable.pocket_aim_point(pocket_i)
			var to_pocket: Vector2 = aim_point - t.pos
			var d2: float = to_pocket.length()
			if d2 < 0.001:
				continue
			var dir_tp: Vector2 = to_pocket / d2
			var ghost: Vector2 = t.pos - dir_tp * C.BALL_RADIUS * 2.0
			var to_ghost: Vector2 = ghost - cue.pos
			var d1: float = to_ghost.length()
			if d1 < 0.001:
				continue
			var cut: float = absf(to_ghost.angle_to(dir_tp))
			if cut > MAX_CUT_ANGLE:
				continue
			if not _path_clear(state, cue.pos, ghost, [0, tid] + params.ghost_ids):
				continue
			if not _path_clear(state, t.pos, aim_point, [0, tid] + (params.ghost_ids if params.ghost_all else [])):
				continue
			var score: float = cos(cut) * cos(cut) / (0.4 + d1 + d2 * 1.5)
			if tid in state.ownerless: # vale a tacada, mas não aproxima da vitória
				score *= 0.6
			if tid in params.armed: # explode e acaba com a vez
				score *= 0.05
			candidates.append({
				"angle": to_ghost.angle(),
				"power": _power_for(d1, d2, cut),
				"score": score,
				"target": tid,
			})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["score"] > b["score"])
	return candidates


## A tacada testada fez o que devia: derrubou o alvo, sem a branca e sem a 8 antes da hora?
static func _worked(events: Array[Dictionary], c: Dictionary) -> bool:
	var target_in := false
	for e: Dictionary in events:
		if e["type"] == "pocket":
			if int(e["ball"]) == 0:
				return false
			if int(e["ball"]) == 8 and int(c["target"]) != 8:
				return false
			if int(e["ball"]) == int(c["target"]):
				target_in = true
	return target_in


## Sem tacada boa: só acerta a bola legal mais próxima para não cometer falta.
static func _safety_shot(state: MatchState) -> Dictionary:
	var cue: SimBall = state.ball(0)
	var best_id: int = -1
	var best_d: float = INF
	for tid: int in state.legal_targets():
		var t: SimBall = state.ball(tid)
		var d: float = cue.pos.distance_to(t.pos)
		if _path_clear(state, cue.pos, t.pos, [0, tid]) and d < best_d:
			best_d = d
			best_id = tid
	if best_id < 0:
		best_id = state.legal_targets()[0]
		best_d = cue.pos.distance_to(state.ball(best_id).pos)
	var target: SimBall = state.ball(best_id)
	return {"angle": (target.pos - cue.pos).angle(), "power": clampf(0.25 + best_d * 0.2, 0.25, 0.7)}


## Força necessária para levar a bola alvo até a caçapa, com folga.
## Usa o mesmo modelo da física: a bola desliza, depois rola.
static func _power_for(d1: float, d2: float, cut: float) -> float:
	var v_obj: float = _speed_to_cover(d2 + 0.05, 0.3)
	var v_cue_at_contact: float = v_obj / maxf(cos(cut), 0.25) / ((1.0 + C.BALL_RESTITUTION) * 0.5)
	var v_cue: float = _speed_to_cover(d1, v_cue_at_contact)
	return clampf(PhysicsStep.power_for_speed(v_cue * 1.08), 0.08, 1.0)


## Distância que uma bola recém-batida (deslizando) anda até cair para a velocidade `w`.
static func _distance_until(v0: float, w: float) -> float:
	var d: float = C.SLIDE_DECEL
	var v_roll: float = v0 * 5.0 / 7.0
	if w >= v_roll:
		return maxf(v0 * v0 - w * w, 0.0) / (2.0 * d)
	var slide: float = v0 * v0 / d * (1.0 / 3.5 - 0.5 / 12.25)
	var a: float = C.ROLLING_DECEL
	var b: float = C.LINEAR_DAMPING
	var roll: float = (v_roll - w) / b - a / (b * b) * log((a + b * v_roll) / (a + b * w))
	return slide + roll


## Velocidade inicial para andar `dist` e ainda chegar com velocidade `w`.
static func _speed_to_cover(dist: float, w: float) -> float:
	var lo: float = w
	var hi: float = C.MAX_SHOT_SPEED * 1.5
	for _i: int in 30:
		var mid: float = (lo + hi) * 0.5
		if _distance_until(mid, w) < dist:
			lo = mid
		else:
			hi = mid
	return hi


static func _path_clear(state: MatchState, from: Vector2, to: Vector2, ignore: Array) -> bool:
	var seg: Vector2 = to - from
	var len_sq: float = seg.length_squared()
	var clearance: float = C.BALL_RADIUS * 2.0
	for b: SimBall in state.balls:
		if b.pocketed or b.id in ignore:
			continue
		var t: float = 0.0 if len_sq == 0.0 else clampf((b.pos - from).dot(seg) / len_sq, 0.0, 1.0)
		var closest: Vector2 = from + seg * t
		if closest.distance_to(b.pos) < clearance:
			return false
	return true
