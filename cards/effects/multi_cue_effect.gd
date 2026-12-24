class_name MultiCueEffect
extends CardEffect
## A tacada sai com brancas a mais, e cada uma vai sozinha atrás de uma bola de quem joga: em leque, para
## qualquer lado, espalhavam mais contra do que a favor. Elas somem no fim e não fazem falta. Todas
## atravessam o que daria falta e umas às outras.

@export var extra: int = 4
## Força mínima das que vão a mais (m/s): numa tacada fraca elas não chegavam a lugar nenhum.
@export var min_speed: float = 2.6


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var ids: Array[int] = state.own_targets()
	if ids.is_empty():
		ids = state.legal_targets()
	params.ghost_ids.append_array(state.foul_balls())
	params.ghost_ids.append(0)
	for i: int in extra:
		params.ghost_ids.append(SimConstants.EXTRA_CUE + i)
	params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
		var cue := PhysicsStep.find_ball(balls, 0)
		var side: Vector2 = cue.vel.normalized().orthogonal()
		var left: Array[int] = ids.duplicate()
		for i: int in extra:
			var step: float = (1.0 if i % 2 == 0 else -1.0) * ((i >> 1) + 1)
			var at: Vector2 = SimTable.nearest_place(balls, cue.pos + side * step * SimConstants.BALL_RADIUS * 2.3)
			if not at.is_finite() or at.distance_to(cue.pos) < SimConstants.BALL_RADIUS * 2.0:
				continue
			var more: SimBall = cue.copy()
			more.id = SimConstants.EXTRA_CUE + i
			more.pos = at
			more.side = 0.0
			more.vel = _aim(balls, at, left, params) * maxf(cue.vel.length(), min_speed)
			more.spin = Vector2.ZERO
			balls.append(more))


## Direção da melhor bola de `left` com caçapa a favor, que sai da lista: cada branca vai numa.
static func _aim(balls: Array[SimBall], from: Vector2, left: Array[int], params: ShotParams) -> Vector2:
	var best := Vector2.RIGHT
	var best_id: int = -1
	var best_score: float = -INF
	for id: int in left:
		var ball: SimBall = PhysicsStep.find_ball(balls, id)
		if ball == null or ball.pocketed:
			continue
		for pocket: int in SimTable.pockets().size():
			var goal: Vector2 = SimTable.pocket_aim_point(pocket) - ball.pos
			var touch: Vector2 = ball.pos - goal.normalized() * SimConstants.BALL_RADIUS * 2.0 - from
			if params.is_blocked(pocket, id) or goal.length() < 0.001 or touch.length() < 0.001:
				continue
			var score: float = touch.normalized().dot(goal.normalized()) - goal.length() * 0.5
			if score > best_score:
				best_score = score
				best = touch.normalized()
				best_id = id
	left.erase(best_id)
	return best


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
