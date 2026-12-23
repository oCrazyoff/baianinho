class_name FrictionEffect
extends CardEffect
## Muda o atrito do pano.

@export var scale: float = 0.3


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.friction_scale *= scale


func bot_error_scale() -> float:
	return 1.3


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.5
