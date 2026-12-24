class_name DrawEffect
extends CardEffect
## Mostra o resto do baralho de quem jogou para escolher uma carta, menos a lendária. A escolha usa o mesmo caminho da
## Mão Leve: fica em card_slots[...]["stealing"], com a própria pessoa, até CardSystem.steal; bot escolhe na hora.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.stealing_from(state, player) < 0 and not CardSystem.pile(state, player).is_empty()


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Não há carta no baralho para escolher"


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	state.card_slots[player]["stealing"] = player
	if not bool(state.players[player]["is_bot"]):
		return
	var cards: Array[String] = CardSystem.pile(state, player)
	cards.sort_custom(func(a: String, b: String) -> bool:
		return CardLibrary.get_card(a).effect.bot_value(state, player) > CardLibrary.get_card(b).effect.bot_value(state, player))
	CardSystem.steal(state, player, cards[0])


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
