class_name StickyEffect
extends CardEffect
## A branca gruda na primeira bola: para na hora e a batida sai fraca.


@export var keep: float = 0.42


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	var done: Array[bool] = [false]
	params.on_collision.append(func(_balls: Array[SimBall], a: SimBall, b: SimBall, _events: Array[Dictionary]) -> void:
		if done[0] or PhysicsStep.is_cue(a.id) == PhysicsStep.is_cue(b.id):
			return
		done[0] = true
		var cue: SimBall = a if PhysicsStep.is_cue(a.id) else b
		var other: SimBall = b if cue == a else a
		cue.vel = Vector2.ZERO
		cue.spin = Vector2.ZERO
		cue.side = 0.0
		other.vel *= keep)


func bot_error_scale() -> float:
	return 1.4


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
