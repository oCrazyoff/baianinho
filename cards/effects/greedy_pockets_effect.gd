class_name GreedyPocketsEffect
extends CardEffect
## Caçapas maiores: engolem bolas que passam perto.

@export var scale: float = 1.65


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.capture_scale *= scale


func bot_value(state: MatchState, _player: int) -> float:
	return 0.3 if state.is_break else 1.2
