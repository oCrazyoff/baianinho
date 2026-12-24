class_name HellfireEffect
extends CardEffect
## Poder Fogo do Inferno: as primeiras batidas da tacada explodem a favor de quem usou. As bolas dele que estão perto
## voam para a caçapa mais próxima, e as do inimigo, para longe das caçapas. A 8 só se move quando é a vez dela.

@export var blasts: int = 5
@export var radius: float = 0.6
@export var strength: float = 2.4


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var left: Array[int] = [blasts]
	var mine: Array[int] = state.my_balls()
	var open: bool = not state.has_group(state.turn_index)
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if left[0] <= 0 or a.pocketed or b.pocketed or float(events[-1].get("speed", 0.0)) < 0.3:
			return
		if left[0] == blasts and not (PhysicsStep.is_cue(a.id) or PhysicsStep.is_cue(b.id)):
			return
		left[0] -= 1
		var at: Vector2 = (a.pos + b.pos) * 0.5
		for ball: SimBall in balls:
			var d: float = ball.pos.distance_to(at)
			if ball.pocketed or d > radius or PhysicsStep.is_cue(ball.id):
				continue
			var pocket: Vector2 = SimTable.pockets()[params.nearest_pocket(ball.pos, ball.id)]
			if ball.id in mine or open and ball.id != 8:
				# Com a força para chegar: quanto mais longe, mais rápido sai
				ball.vel = (pocket - ball.pos).normalized() * minf(0.9 + ball.pos.distance_to(pocket) * 1.2, strength)
			elif ball.id != 8:
				ball.vel = (ball.pos - pocket).normalized() * strength * 0.5
			else:
				continue
			ball.spin = ball.vel
		events.append({"type": "explosion", "x": at.x, "y": at.y, "speed": strength}))
