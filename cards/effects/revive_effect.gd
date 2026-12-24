class_name ReviveEffect
extends TakeEffect
## Bolas que o inimigo já encaçapou voltam para a mesa.


const APART: float = 0.42

@export var count: int = 2


func changes_table() -> bool:
	return true


func _gone(state: MatchState, victim: int) -> Array[int]:
	var out: Array[int] = []
	var g: int = state.side_groups[int(state.players[victim]["side"])] if victim >= 0 else MatchState.Group.NONE
	for b: SimBall in state.balls:
		if g != MatchState.Group.NONE and b.pocketed and state.owner_group(b.id) == g:
			out.append(b.id)
	return out


func can_play(state: MatchState, _player: int, victim: int = -1) -> bool:
	return not _gone(state, victim).is_empty()


func why_not(state: MatchState, _player: int, victim: int = -1) -> String:
	var open_table: bool = victim >= 0 and state.side_groups[int(state.players[victim]["side"])] == MatchState.Group.NONE
	return "Só depois de alguém ficar com as lisas ou as listradas" if open_table else "O inimigo não tem bola encaçapada para voltar"


func on_play(state: MatchState, _player: int, victim: int = -1) -> void:
	var back: Array[int] = _gone(state, victim).slice(0, count)
	state.last_play["count"] = back.size()
	for i: int in back.size():
		var id: int = back[i]
		var b: SimBall = state.ball(id)
		# Uma longe da outra: juntas, as mãos de um zumbi tapavam o outro
		var side: float = (i - (back.size() - 1) / 2.0) * APART
		b.pos = SimTable.free_spot(state.balls, SimTable.foot_spot() + Vector2(0.0, side), id)
		b.pocketed = false


## Com uma bola só para voltar, dá para esperar.
func bot_value(state: MatchState, player: int) -> float:
	return 1.2 if _gone(state, CardSystem.next_enemy(state, player)).size() >= count else 0.4
