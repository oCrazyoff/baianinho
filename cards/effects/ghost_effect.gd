class_name GhostEffect
extends CardEffect
## A branca e as bolas de quem joga atravessam tudo o que daria falta: as bolas do inimigo e a 8, enquanto ela não vale.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.side_groups[int(state.players[player]["side"])] != MatchState.Group.NONE


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só depois de alguém ficar com as lisas ou as listradas"


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.ghost_ids.append_array(state.foul_balls())
	params.ghost_all = true


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
