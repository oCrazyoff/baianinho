class_name TurboEffect
extends CardEffect
## A branca sai mais rápida do que a força máxima deixa.


@export var scale: float = 1.5


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
		var cue := PhysicsStep.find_ball(balls, 0)
		cue.vel *= scale
		cue.spin *= scale
		cue.side *= scale)


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2 if _state.is_break else 0.1
