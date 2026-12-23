class_name TaxEffect
extends InstantAttackEffect
## Tira giz do inimigo e dá para quem jogou.


@export var amount: int = 2


func can_play(state: MatchState, _player: int, victim: int = -1) -> bool:
	return victim >= 0 and CardSystem.chalk(state, victim) > 0


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	var taken: int = mini(amount, CardSystem.chalk(state, victim))
	CardSystem.add_chalk(state, victim, -taken)
	CardSystem.add_chalk(state, player, taken)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
