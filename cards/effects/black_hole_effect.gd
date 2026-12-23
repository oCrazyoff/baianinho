class_name BlackHoleEffect
extends CardEffect
## Uma sétima caçapa no meio da mesa, que puxa tudo menos a branca e a 8.


@export var reach: float = 0.55
@export var pull: float = 1.5


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.hole = Vector2.ZERO
	params.forces.append(func(b: SimBall, dt: float) -> void:
		var d: float = b.pos.length()
		if b.id != 8 and not PhysicsStep.is_cue(b.id) and d < reach and d > 0.001:
			ShotParams.push(b, -b.pos / d * pull * dt))
	params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
		# As que estão paradas por perto também começam a cair
		for b: SimBall in balls:
			var d: float = b.pos.length()
			if not b.pocketed and b.id != 8 and not PhysicsStep.is_cue(b.id) and d < reach and d > 0.001:
				ShotParams.push(b, -b.pos / d * 0.35))


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
