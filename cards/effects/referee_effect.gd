class_name RefereeEffect
extends CardEffect
## Juiz comprado: se quem está com o efeito errar, vira falta, e o outro lado põe a branca onde quiser.


func modify_result(result: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	if result["continue_turn"] or result["foul"] or result.get("exploded", false):
		return
	result["foul"] = true
	result["bribed"] = true
	result["reason"] = "o juiz foi comprado"
	result["message"] = "Falta! O juiz foi comprado."


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
