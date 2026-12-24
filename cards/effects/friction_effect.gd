class_name FrictionEffect
extends CardEffect
## O pano vira gelo para as bolas de quem taca: elas deslizam muito mais. A branca e as do inimigo rolam normal.
## Quando é a mesa que congela (Bola de Gelo, "Noite Gelada"), sem dono, vale para todas as bolas.

@export var scale: float = 0.3 ## a mesa toda
@export var own_scale: float = 0.25 ## só as de quem jogou a carta


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	if int(mod["player"]) < 0:
		params.friction_scale *= scale
		return
	params.own_ids = state.my_balls()
	params.own_friction *= own_scale


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
