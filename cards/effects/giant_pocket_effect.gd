class_name GiantPocketEffect
extends CardEffect
## Uma caçapa fica enorme nesta tacada.


@export var scale: float = 3.0


func needs_pocket() -> bool:
	return true


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	var pocket: int = int((mod["data"] as Dictionary).get("pocket", -1))
	if pocket >= 0:
		params.pocket_scale[pocket] = scale


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
