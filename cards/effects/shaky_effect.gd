class_name ShakyHandEffect
extends CardEffect
## Mão tremendo: a mira balança o tempo todo.


func aim_flags() -> Dictionary:
	return {"shaky": 1}


func bot_error_scale() -> float:
	return 2.6
