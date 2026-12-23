class_name SecondChanceEffect
extends CardEffect
## Errou: a mesa volta como estava e a pessoa joga de novo.


func modify_result(result: Dictionary, state: MatchState, _mod: Dictionary) -> void:
	if result["continue_turn"] and not result["foul"]:
		return
	for saved: Array in state.before_shot:
		var b: SimBall = state.ball(int(saved[0]))
		b.stop()
		b.pos = saved[1]
		b.pocketed = saved[2]
	result["foul"] = false
	result["forgiven"] = true
	result["rewind"] = true
	result["continue_turn"] = true
	(result["pocketed"] as Array).clear()
	result["message"] = "Segunda Chance! A mesa voltou, tente de novo."


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
