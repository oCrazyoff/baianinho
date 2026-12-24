class_name MagnetEffect
extends CardEffect
## A branca faz a curva sozinha até a bola escolhida, que é de quem joga: atravessa as outras e bate do lado que manda
## a escolhida para a caçapa mais fácil. Depois da batida, volta a ser uma branca comum.

## Quanto a branca vira, em radianos por metro andado: pouco, e ela ainda pode passar ao lado.
@export var turn: float = 6.0


func needs_balls() -> int:
	return 1


func ball_ok(state: MatchState, player: int, id: int) -> bool:
	return id in state.own_targets(int(state.players[player]["side"]))


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not state.own_targets(int(state.players[player]["side"])).is_empty()


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só falta a 8, e o ímã não vale nela"


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	var id: int = int((mod["data"] as Dictionary).get("ball0", -1))
	var target: SimBall = state.ball(id)
	if target == null or target.pocketed:
		return
	params.must_hit = id
	var through: Array[int] = []
	for b: SimBall in state.balls:
		if not b.pocketed and b.id != 0 and b.id != id and not b.id in params.ghost_ids:
			through.append(b.id)
	params.ghost_ids.append_array(through)
	var free: Array[bool] = [false]
	var goal: Vector2 = contact(state.ball(0).pos, target, params)
	params.on_collision.append(func(_balls: Array[SimBall], a: SimBall, b: SimBall, _events: Array[Dictionary]) -> void:
		if not free[0] and (a.id == 0 and b.id == id or b.id == 0 and a.id == id):
			free[0] = true
			for g: int in through:
				params.ghost_ids.erase(g))
	params.forces.append(func(b: SimBall, dt: float) -> void:
		if free[0] or b.id != 0:
			return
		var speed: float = b.vel.length()
		var want: Vector2 = goal - b.pos
		if speed < 0.01 or want.length() < 0.004:
			return
		var by: float = clampf(b.vel.angle_to(want), -turn * speed * dt, turn * speed * dt)
		b.vel = b.vel.rotated(by)
		b.spin = b.spin.rotated(by))


## Onde a branca precisa estar para mandar `target` à caçapa mais fácil, vindo de `from`.
static func contact(from: Vector2, target: SimBall, params: ShotParams) -> Vector2:
	var best: Vector2 = target.pos
	var best_score: float = -INF
	for i: int in SimTable.pockets().size():
		var to: Vector2 = SimTable.pocket_aim_point(i) - target.pos
		if params.is_blocked(i, target.id) or to.length() < 0.001:
			continue
		var at: Vector2 = target.pos - to.normalized() * SimConstants.BALL_RADIUS * 2.0
		var score: float = (at - from).normalized().dot(to.normalized()) - to.length() * 0.5
		if score > best_score:
			best_score = score
			best = at
	return best


## A mais fácil de encaçapar daqui.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var out: Array[int] = []
	var best: float = -INF
	var cue: Vector2 = state.ball(0).pos
	for id: int in state.own_targets(int(state.players[player]["side"])):
		for i: int in SimTable.pockets().size():
			var p: Vector2 = state.ball(id).pos
			var to: Vector2 = SimTable.pocket_aim_point(i) - p
			var score: float = (p - cue).normalized().dot(to.normalized()) - to.length() * 0.5
			if score > best:
				best = score
				out = [id]
	return out


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
