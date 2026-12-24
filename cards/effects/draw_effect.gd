class_name DrawEffect
extends CardEffect
## Compra cartas.

@export var count: int = 2


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.can_draw(state, player)


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Não há carta no deck para comprar"


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	CardSystem.draw(state, player, count)


func bot_value(state: MatchState, player: int) -> float:
	return 0.9 if CardSystem.hand(state, player).size() <= 3 else 0.0
