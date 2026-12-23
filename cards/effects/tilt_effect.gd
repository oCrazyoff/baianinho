class_name TiltEffect
extends CardEffect
## A mesa fica torta: o que estiver rolando escorrega para um lado.


@export var strength: float = 0.4


## 0 a 7: o lado, em oitavos de volta. Fica igual enquanto o efeito durar.
func new_data(state: MatchState, _player: int) -> Dictionary:
	return {"side": state.card_rng.randi_range(0, 7)}


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	var pull: Vector2 = Vector2.from_angle(TAU * int((mod["data"] as Dictionary).get("side", 0)) / 8.0) * strength
	params.tilt = pull
	params.forces.append(func(b: SimBall, dt: float) -> void: ShotParams.push(b, pull * dt))


func bot_error_scale() -> float:
	return 1.3


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.5
