class_name HeistEffect
extends CardEffect
## Poder Assalto: leva as cartas do inimigo que couberem na mão e enche o giz.


func hits_enemy() -> bool:
	return true


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	var mine: Array[String] = CardSystem.hand(state, player)
	var theirs: Array[String] = CardSystem.hand(state, victim)
	while mine.size() < CardSystem.MAX_HAND and not theirs.is_empty():
		mine.append(theirs.pop_at(state.card_rng.randi_range(0, theirs.size() - 1)))
		(state.last_play["taken"] as Array).append(mine[-1])
	CardSystem.add_chalk(state, player, CardSystem.MAX_CHALK)
