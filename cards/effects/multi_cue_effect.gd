class_name MultiCueEffect
extends CardEffect
## A tacada sai com brancas a mais, uma de cada lado. Elas somem no fim e não fazem falta.


@export var spread: float = 0.12


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
		var cue := PhysicsStep.find_ball(balls, 0)
		var side: Vector2 = cue.vel.normalized().orthogonal()
		for i: int in 2:
			var s: float = 1.0 if i == 0 else -1.0
			var at: Vector2 = SimTable.nearest_place(balls, cue.pos + side * s * SimConstants.BALL_RADIUS * 2.3)
			if not at.is_finite() or at.distance_to(cue.pos) < SimConstants.BALL_RADIUS * 2.0:
				continue
			var extra: SimBall = cue.copy()
			extra.id = SimConstants.EXTRA_CUE + i
			extra.pos = at
			var turn: float = -s * spread
			extra.vel = cue.vel.rotated(turn)
			extra.spin = cue.spin.rotated(turn)
			balls.append(extra))


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
