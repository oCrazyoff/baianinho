class_name MasterHandEffect
extends CardEffect
## Poder Mão de Mestre: tracejado completo e caçapas maiores.


@export var scale: float = 1.5


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.capture_scale *= scale


func aim_flags() -> Dictionary:
	return {"guide": 2}


func bot_error_scale() -> float:
	return 0.4
