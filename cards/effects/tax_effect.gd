class_name TaxEffect
extends TakeEffect
## Tira giz do inimigo e dá para quem jogou.


@export var amount: int = 2


func can_play(state: MatchState, _player: int, victim: int = -1) -> bool:
	return victim >= 0 and (CardSystem.chalk(state, victim) > 0 or _has_guard(state, victim))


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "O inimigo não tem giz para tirar"


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	var taken: int = mini(amount, CardSystem.chalk(state, victim))
	state.last_play["count"] = taken
	CardSystem.add_chalk(state, victim, -taken)
	CardSystem.add_chalk(state, player, taken)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
