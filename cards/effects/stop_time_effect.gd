class_name StopTimeEffect
extends CardEffect
## Acertando ou errando, quem jogou continua na vez.


func modify_result(result: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	if result["continue_turn"]:
		return
	result["foul"] = false
	result["forgiven"] = true
	result["continue_turn"] = true
	result["message"] = "O tempo parou! Joga de novo."


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.0
