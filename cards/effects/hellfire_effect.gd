class_name HellfireEffect
extends CardEffect
## Poder Fogo do Inferno: as primeiras batidas da tacada explodem.


@export var blasts: int = 5
@export var radius: float = 0.3
@export var strength: float = 1.8


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	var left: Array[int] = [blasts]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if left[0] <= 0 or a.pocketed or b.pocketed or float(events[-1].get("speed", 0.0)) < 0.4:
			return
		left[0] -= 1
		ExplosiveEffect.explode(balls, (a.pos + b.pos) * 0.5, events, radius, strength))
