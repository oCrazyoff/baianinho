class_name GuideEffect
extends CardEffect
## Mostra o tracejado da tacada até logo depois da primeira batida.


func aim_flags() -> Dictionary:
	return {"guide": 2}


func bot_error_scale() -> float:
	return 0.4


func bot_value(state: MatchState, _player: int) -> float:
	return 0.0 if state.is_break else 1.0
