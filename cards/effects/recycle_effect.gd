class_name RecycleEffect
extends CardEffect
## Troca a mão inteira por cartas novas.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.hand(state, player).size() > 1 and CardSystem.can_draw(state, player)


func why_not(state: MatchState, player: int, _victim: int = -1) -> String:
	return "Precisa de outra carta na mão para trocar" if CardSystem.hand(state, player).size() <= 1 else "Não há carta no deck para trocar"


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var cards: Array[String] = CardSystem.hand(state, player)
	var count: int = cards.size()
	var old: Array[String] = cards.duplicate()
	cards.clear()
	var fresh: int = CardSystem.draw(state, player, count)
	# Só depois da compra, para as mesmas cartas não voltarem na hora. Se o deck não tinha cartas novas
	# para todas, algumas voltam: a mão não encolhe
	for id: String in old:
		CardSystem.put_away(state, player, id, false)
	CardSystem.draw(state, player, count - fresh)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.25
