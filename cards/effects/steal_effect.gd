class_name StealEffect
extends CardEffect
## Rouba uma carta da mão de um inimigo.


func can_react() -> bool:
	return true


func needs_enemy() -> bool:
	return true


func can_play(state: MatchState, _player: int, victim: int = -1) -> bool:
	return not CardSystem.hand(state, victim).is_empty()


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	var theirs: Array[String] = CardSystem.hand(state, victim)
	var i: int = state.card_rng.randi_range(0, theirs.size() - 1)
	CardSystem.hand(state, player).append(theirs[i])
	theirs.remove_at(i)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
