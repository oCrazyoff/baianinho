class_name DrawEffect
extends CardEffect
## Compra cartas.

@export var count: int = 2


func on_play(state: MatchState, player: int) -> void:
	CardSystem.draw(state, player, count)


func bot_value(state: MatchState, player: int) -> float:
	return 0.9 if CardSystem.hand(state, player).size() <= 3 else 0.0
