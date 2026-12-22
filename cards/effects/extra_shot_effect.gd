class_name ExtraShotEffect
extends CardEffect
## Joga de novo depois desta tacada, mesmo sem encaçapar (falta ainda passa a vez).


func modify_result(result: Dictionary, _state: MatchState, _mod: Dictionary) -> void:
	if not result["foul"] and not result["continue_turn"]:
		result["continue_turn"] = true
		result["message"] = "Tacada dupla! Joga de novo."
