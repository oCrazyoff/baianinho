class_name ChalkEffect
extends CardEffect
## Ganha giz na hora.

@export var amount: int = 2


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.chalk(state, player) < CardSystem.MAX_CHALK


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "O seu giz já está cheio"


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	CardSystem.add_chalk(state, player, amount)
