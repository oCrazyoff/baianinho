class_name ForgiveFoulEffect
extends CardEffect
## A falta desta tacada não conta e a vez continua.


func modify_result(result: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	if result["foul"]:
		result["foul"] = false
		result["forgiven"] = true
		result["continue_turn"] = true
		result["message"] = "O juiz não viu nada! Joga de novo."


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
