class_name ExplosiveEffect
extends CardEffect
## A primeira batida da branca explode e empurra as bolas próximas.

@export var radius: float = 0.34
## Velocidade que uma bola colada na explosão ganha (m/s).
@export var strength: float = 2.4


func modify_params(params: ShotParams, _state: MatchState, _mod: Dictionary) -> void:
	# O Array guarda se já explodiu (lambda captura por referência)
	var done: Array[bool] = [false]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or (a.id != 0 and b.id != 0):
			return
		done[0] = true
		explode(balls, (a.pos + b.pos) * 0.5, events, radius, strength))


## Empurra as bolas em volta de `center`, menos a branca.
static func explode(balls: Array[SimBall], center: Vector2, events: Array[Dictionary], p_radius: float, p_strength: float) -> void:
	for ball: SimBall in balls:
		if ball.pocketed or ball.id == 0:
			continue
		var delta: Vector2 = ball.pos - center
		var dist: float = delta.length()
		if dist > p_radius or dist < 0.0001:
			continue
		ball.vel += delta / dist * p_strength * (1.0 - dist / p_radius)
	events.append({"type": "explosion", "x": center.x, "y": center.y, "speed": p_strength})


func bot_value(state: MatchState, _player: int) -> float:
	return 1.0 if state.is_break else 0.35
