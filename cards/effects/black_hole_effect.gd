class_name BlackHoleEffect
extends CardEffect
## Uma sétima caçapa no meio da mesa, que puxa só as bolas de quem joga. A branca, a 8, as
## sem dono e as do inimigo não vão: puxar todas ajudava os dois lados igual, e a carta não valia o preço.

@export var reach: float = 0.8
@export var pull: float = 1.5
@export var kick: float = 0.45


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	var side: int = int(state.players[player]["side"])
	return state.side_groups[side] != MatchState.Group.NONE and not state.own_targets(side).is_empty()


## Com a mesa aberta, todas as bolas eram "suas": caíam 10 de uma vez, e a partida acabava ali.
func why_not(state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só depois de alguém ficar com as lisas ou as listradas" if MatchState.Group.NONE in state.side_groups else "Só falta a 8, e o buraco não puxa ela"


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.hole = Vector2.ZERO
	params.suck(state.own_targets(), Vector2.ZERO, reach, pull, kick)


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
