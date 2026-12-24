class_name MasterHandEffect
extends CardEffect
## Poder Mão de Mestre: o caminho inteiro da tacada e caçapas maiores para as bolas de quem usou.


@export var scale: float = 1.5


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.own_ids = state.my_balls()
	params.own_capture *= scale


func aim_flags() -> Dictionary:
	return {"guide": ShotPreview.WHOLE}


func bot_error_scale() -> float:
	return 0.4
