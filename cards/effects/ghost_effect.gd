class_name GhostEffect
extends CardEffect
## A branca atravessa as bolas do inimigo.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.side_groups[int(state.players[player]["side"])] != MatchState.Group.NONE


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var theirs: int = state.side_groups[1 - state.current_side()]
	for b: SimBall in state.balls:
		if theirs != MatchState.Group.NONE and MatchState.group_of(b.id) == theirs:
			params.ghost_ids.append(b.id)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
