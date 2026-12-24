class_name SwapGroupsEffect
extends CardEffect
## Os grupos se invertem: as bolas dele viram suas e as suas viram dele.


func can_play(state: MatchState, _player: int, _victim: int = -1) -> bool:
	for g: int in state.side_groups:
		if g == MatchState.Group.NONE or state.remaining_in_group(g) == 0:
			return false
	return true


func why_not(state: MatchState, _player: int, _victim: int = -1) -> String:
	if MatchState.Group.NONE in state.side_groups:
		return "Só depois de alguém ficar com as lisas ou as listradas"
	return "Não vale quando um dos lados já está na 8"


func on_play(state: MatchState, _player: int, _victim: int = -1) -> void:
	state.side_groups.reverse()


## Só vale a pena para quem está atrás.
func bot_value(state: MatchState, player: int) -> float:
	var side: int = int(state.players[player]["side"])
	return 1.5 if state.remaining_in_group(state.side_groups[side]) > state.remaining_in_group(state.side_groups[1 - side]) else 0.0
