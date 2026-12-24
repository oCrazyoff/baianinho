class_name GreedyPocketsEffect
extends CardEffect
## Caçapas maiores só para as bolas de quem joga.

@export var scale: float = 2.0


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.own_ids = state.my_balls()
	params.own_capture *= scale


func bot_value(state: MatchState, _player: int) -> float:
	return 0.3 if state.is_break else 1.2
