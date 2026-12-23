class_name RecycleEffect
extends CardEffect
## Troca a mão inteira por cartas novas.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.hand(state, player).size() > 1


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var cards: Array[String] = CardSystem.hand(state, player)
	var count: int = cards.size()
	var old: Array[String] = cards.duplicate()
	cards.clear()
	CardSystem.draw(state, player, count)
	# Só depois da compra, para as mesmas cartas não voltarem na hora
	for id: String in old:
		if not CardLibrary.is_legendary(id):
			(state.card_slots[player]["discard"] as Array[String]).append(id)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.25
