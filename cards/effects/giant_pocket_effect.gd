class_name GiantPocketEffect
extends CardEffect
## Uma caçapa vira uma boca enorme nesta tacada e suga as bolas de quem joga. A 8 ela só engole.

@export var scale: float = 3.0
@export var reach: float = 0.9
@export var pull: float = 1.5
@export var kick: float = 0.45


func needs_pocket() -> bool:
	return true


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	var pocket: int = int((mod["data"] as Dictionary).get("pocket", -1))
	if pocket >= 0:
		params.pocket_scale[pocket] = scale
		params.suck(state.own_targets(), SimTable.pockets()[pocket], reach, pull, kick)


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
