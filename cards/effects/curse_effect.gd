class_name CurseEffect
extends CardEffect
## Poder Maldição: na próxima vez do inimigo, a primeira tacada em que ele encaçapar não conta. As bolas dele voltam
## para onde estavam, e a vez dele acaba. As de quem amaldiçoou, se caírem, ficam encaçapadas.


func hits_enemy() -> bool:
	return true


func can_play(state: MatchState, player: int, victim: int = -1) -> bool:
	if victim < 0:
		victim = CardSystem.next_enemy(state, player)
	return not state.modifiers.any(func(m: Dictionary) -> bool: return m["card"] == "curse" and int(m["player"]) == victim)


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "O inimigo já está amaldiçoado"


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	CardSystem.add_modifier(state, "curse", victim, -1)
	state.modifiers[-1]["data"] = {"turns": turns}
	state.modifiers[-1]["by"] = player


func voids_pockets() -> bool:
	return true


func modify_result(result: Dictionary, state: MatchState, _mod: Dictionary) -> void:
	var g: int = state.side_groups[state.current_side()]
	var back: Array = (result["pocketed"] as Array).filter(func(id: int) -> bool:
		return id != 0 and (id in state.ownerless or g == MatchState.Group.NONE or MatchState.group_of(id) == g))
	if back.is_empty() and not result.get("eight_void", false):
		return
	for id: int in back:
		var b: SimBall = state.ball(id)
		b.pocketed = false
		b.stop()
		b.pos = SimTable.free_spot(state.balls, state.was_at(id), id)
		(result["pocketed"] as Array).erase(id)
	result["cursed"] = true
	result["own_pocketed"] = 0
	result["continue_turn"] = false
	if not result["foul"]:
		result["message"] = "Maldição! A bola voltou, e a vez acabou."
