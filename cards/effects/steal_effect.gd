class_name StealEffect
extends CardEffect
## Rouba uma carta da mão do próximo inimigo.


func can_react() -> bool:
	return true


func can_play(state: MatchState, player: int) -> bool:
	return not CardSystem.hand(state, CardSystem.next_enemy(state, player)).is_empty()


func on_play(state: MatchState, player: int) -> void:
	var theirs: Array[String] = CardSystem.hand(state, CardSystem.next_enemy(state, player))
	var i: int = state.card_rng.randi_range(0, theirs.size() - 1)
	CardSystem.hand(state, player).append(theirs[i])
	theirs.remove_at(i)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
