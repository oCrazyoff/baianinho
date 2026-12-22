class_name ChalkEffect
extends CardEffect
## Ganha giz na hora.

@export var amount: int = 2


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.chalk(state, player) < CardSystem.MAX_CHALK


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	CardSystem.add_chalk(state, player, amount)
