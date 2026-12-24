class_name InvertedCueEffect
extends CardEffect
## Taco ao contrário: a mira anda para o lado oposto do que a pessoa manda (`AimController.reversed`).


func aim_flags() -> Dictionary:
	return {"inverted": 1}


## O bot não mira com o mouse: para ele, é errar mais.
func bot_error_scale() -> float:
	return 2.4


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.1
