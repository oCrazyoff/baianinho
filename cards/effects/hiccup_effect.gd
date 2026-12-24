class_name HiccupEffect
extends CardEffect
## A força sai bem maior ou bem menor do que a pessoa escolheu.


const SCALES: Array[int] = [55, 68, 140, 165]


func new_data(state: MatchState, _player: int) -> Dictionary:
	return {"scale": SCALES[state.card_rng.randi_range(0, SCALES.size() - 1)]}


func modify_shot(shot: Dictionary, _state: MatchState, mod: Dictionary) -> void:
	shot["power"] = clampf(float(shot["power"]) * int((mod["data"] as Dictionary).get("scale", 100)) / 100.0, SimConstants.MIN_POWER, 1.0)


func bot_error_scale() -> float:
	return 1.5


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
