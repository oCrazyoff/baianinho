class_name OneEyeEffect
extends CardEffect
## Fechou um olho: metade da tela some para quem foi afetado.


func aim_flags() -> Dictionary:
	return {"one_eye": 1}


func bot_error_scale() -> float:
	return 2.6
