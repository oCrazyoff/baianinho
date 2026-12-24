class_name HeistEffect
extends CardEffect
## Poder Assalto: leva todas as cartas, todo o giz e a barra de poder do inimigo. As cartas que não cabem na mão vão
## para o descarte dele: ele fica sem nada do mesmo jeito.


func hits_enemy() -> bool:
	return true


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	var mine: Array[String] = CardSystem.hand(state, player)
	var theirs: Array[String] = CardSystem.hand(state, victim)
	while not theirs.is_empty():
		var i: int = state.card_rng.randi_range(0, theirs.size() - 1)
		if mine.size() < CardSystem.MAX_HAND:
			(state.last_play["taken"] as Array).append(CardSystem.take_card(state, player, victim, i))
		else:
			CardSystem.put_away(state, victim, theirs.pop_at(i), false)
	var chalk: int = CardSystem.chalk(state, victim)
	CardSystem.add_chalk(state, victim, -chalk)
	CardSystem.add_chalk(state, player, chalk)
	var a: Dictionary = state.card_slots[player]
	var b: Dictionary = state.card_slots[victim]
	a["charge"] = mini(int(a["charge"]) + int(b["charge"]), CardSystem.FULL_CHARGE)
	b["charge"] = 0
