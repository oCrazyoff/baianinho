class_name FrictionEffect
extends CardEffect
## O pano vira gelo, e todas as bolas deslizam muito mais. É a mesa que congela (Bola de Gelo, "Noite Gelada"), sem dono.

@export var scale: float = 0.3


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	params.friction_scale *= scale
