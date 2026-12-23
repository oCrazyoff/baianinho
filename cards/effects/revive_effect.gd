class_name ReviveEffect
extends InstantAttackEffect
## Bolas que o inimigo já encaçapou voltam para a mesa.


@export var count: int = 2


func changes_table() -> bool:
	return true


func _gone(state: MatchState, victim: int) -> Array[int]:
	var out: Array[int] = []
	var g: int = state.side_groups[int(state.players[victim]["side"])] if victim >= 0 else MatchState.Group.NONE
	for b: SimBall in state.balls:
		if g != MatchState.Group.NONE and b.pocketed and MatchState.group_of(b.id) == g:
			out.append(b.id)
	return out


func can_play(state: MatchState, _player: int, victim: int = -1) -> bool:
	return not _gone(state, victim).is_empty()


func on_play(state: MatchState, _player: int, victim: int = -1) -> void:
	for id: int in _gone(state, victim).slice(0, count):
		var b: SimBall = state.ball(id)
		b.pos = SimTable.free_spot(state.balls, SimTable.foot_spot(), id)
		b.pocketed = false


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
