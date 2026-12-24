class_name SwapGroupsEffect
extends CardEffect
## Só para quem está perdendo. Os grupos se invertem: as bolas dele viram suas e as suas viram dele.


func is_behind(state: MatchState, player: int) -> bool:
	var side: int = int(state.players[player]["side"])
	return state.remaining_in_group(state.side_groups[side]) > state.remaining_in_group(state.side_groups[1 - side])


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	for g: int in state.side_groups:
		if g == MatchState.Group.NONE or state.remaining_in_group(g) == 0:
			return false
	return is_behind(state, player)


func why_not(state: MatchState, _player: int, _victim: int = -1) -> String:
	if MatchState.Group.NONE in state.side_groups:
		return "Só depois de alguém ficar com as lisas ou as listradas"
	if state.side_groups.any(func(g: int) -> bool: return state.remaining_in_group(g) == 0):
		return "Não vale quando um dos lados já está na 8"
	return "Só quando você tem mais bolas na mesa que o inimigo"


func on_play(state: MatchState, _player: int, _victim: int = -1) -> void:
	state.side_groups.reverse()


func bot_value(state: MatchState, player: int) -> float:
	return 1.5 if is_behind(state, player) else 0.0
