class_name PhysicsStep
extends RefCounted
## Física 2D própria e determinística (timestep fixo, sem aleatoriedade).
## Não usa nós de cena: recebe bolas, avança o tempo e registra eventos.
##
## Eventos gerados (Dictionary):
##   {"type": "collision", "a": id, "b": id}
##   {"type": "cushion", "ball": id}
##   {"type": "pocket", "ball": id, "pocket": índice}

const C = preload("res://simulation/constants.gd")


## Aplica a tacada na branca. `angle` em radianos, `power` de 0 a 1.
static func strike(balls: Array[SimBall], angle: float, power: float) -> void:
	var cue := find_ball(balls, 0)
	if cue == null or cue.pocketed:
		return
	cue.vel = Vector2.from_angle(angle) * clampf(power, 0.0, 1.0) * C.MAX_SHOT_SPEED


static func find_ball(balls: Array[SimBall], id: int) -> SimBall:
	for b: SimBall in balls:
		if b.id == id:
			return b
	return null


static func any_moving(balls: Array[SimBall]) -> bool:
	for b: SimBall in balls:
		if b.is_moving():
			return true
	return false


## Avança um tick (1/TICK_HZ s). Retorna true se ainda há bola em movimento.
static func tick(balls: Array[SimBall], events: Array[Dictionary]) -> bool:
	for _s: int in C.SUBSTEPS:
		_substep(balls, events)
	return any_moving(balls)


## Simula até todas pararem (ou até o limite). Usado pelo bot, testes e servidor.
static func simulate_to_rest(balls: Array[SimBall], max_ticks: int = C.MAX_SIM_TICKS) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _t: int in max_ticks:
		if not tick(balls, events):
			break
	return events


static func _substep(balls: Array[SimBall], events: Array[Dictionary]) -> void:
	var dt: float = C.SUB_DT
	# 1) Movimento + atrito
	for b: SimBall in balls:
		if not b.is_moving():
			continue
		b.pos += b.vel * dt
		var speed: float = b.vel.length()
		var new_speed: float = speed - (C.ROLLING_DECEL + C.LINEAR_DAMPING * speed) * dt
		if new_speed < C.STOP_SPEED:
			b.vel = Vector2.ZERO
		else:
			b.vel *= new_speed / speed

	# 2) Colisões bola-bola
	var n: int = balls.size()
	var min_d: float = C.BALL_RADIUS * 2.0
	for i: int in n:
		var a: SimBall = balls[i]
		if a.pocketed:
			continue
		for j: int in range(i + 1, n):
			var b: SimBall = balls[j]
			if b.pocketed:
				continue
			if a.vel == Vector2.ZERO and b.vel == Vector2.ZERO:
				continue
			var delta: Vector2 = b.pos - a.pos
			var dist_sq: float = delta.length_squared()
			if dist_sq >= min_d * min_d or dist_sq == 0.0:
				continue
			var dist: float = sqrt(dist_sq)
			var normal: Vector2 = delta / dist
			# Separa as bolas
			var overlap: float = (min_d - dist) * 0.5
			a.pos -= normal * overlap
			b.pos += normal * overlap
			var approach: float = (a.vel - b.vel).dot(normal)
			if approach > 0.0:
				var impulse: float = approach * (1.0 + C.BALL_RESTITUTION) * 0.5
				a.vel -= normal * impulse
				b.vel += normal * impulse
				events.append({"type": "collision", "a": a.id, "b": b.id, "speed": approach})

	# 3) Tabelas, pontas das caçapas e caçapas
	for b: SimBall in balls:
		if not b.is_moving():
			continue
		_collide_cushions(b, events)
		_collide_jaws(b)
		_check_pockets(b, events)


static func _collide_cushions(b: SimBall, events: Array[Dictionary]) -> void:
	var r: float = C.BALL_RADIUS
	var hit := false
	var impact: float = 0.0
	# Tabelas compridas (y = ±HALF_W), com abertura no meio e nos cantos
	var ax: float = absf(b.pos.x)
	if ax > C.SIDE_MOUTH and ax < C.HALF_L - C.CORNER_MOUTH:
		if b.pos.y > C.HALF_W - r and b.vel.y > 0.0:
			b.pos.y = C.HALF_W - r
			impact = maxf(impact, absf(b.vel.y))
			b.vel.y = -b.vel.y * C.CUSHION_RESTITUTION
			hit = true
		elif b.pos.y < -C.HALF_W + r and b.vel.y < 0.0:
			b.pos.y = -C.HALF_W + r
			impact = maxf(impact, absf(b.vel.y))
			b.vel.y = -b.vel.y * C.CUSHION_RESTITUTION
			hit = true
	# Tabelas curtas (x = ±HALF_L)
	if absf(b.pos.y) < C.HALF_W - C.CORNER_MOUTH:
		if b.pos.x > C.HALF_L - r and b.vel.x > 0.0:
			b.pos.x = C.HALF_L - r
			impact = maxf(impact, absf(b.vel.x))
			b.vel.x = -b.vel.x * C.CUSHION_RESTITUTION
			hit = true
		elif b.pos.x < -C.HALF_L + r and b.vel.x < 0.0:
			b.pos.x = -C.HALF_L + r
			impact = maxf(impact, absf(b.vel.x))
			b.vel.x = -b.vel.x * C.CUSHION_RESTITUTION
			hit = true
	if hit:
		events.append({"type": "cushion", "ball": b.id, "speed": impact})


static func _collide_jaws(b: SimBall) -> void:
	var r: float = C.BALL_RADIUS
	for p: Vector2 in SimTable.jaw_points():
		var delta: Vector2 = b.pos - p
		var dist_sq: float = delta.length_squared()
		if dist_sq >= r * r or dist_sq == 0.0:
			continue
		var dist: float = sqrt(dist_sq)
		var normal: Vector2 = delta / dist
		b.pos = p + normal * r
		var vn: float = b.vel.dot(normal)
		if vn < 0.0:
			b.vel -= normal * vn * (1.0 + C.CUSHION_RESTITUTION)


static func _check_pockets(b: SimBall, events: Array[Dictionary]) -> void:
	var pockets: Array[Vector2] = SimTable.pockets()
	var out_of_table: bool = absf(b.pos.x) > C.HALF_L + C.BALL_RADIUS or absf(b.pos.y) > C.HALF_W + C.BALL_RADIUS
	var best: int = -1
	var best_dist: float = INF
	for i: int in pockets.size():
		var d: float = b.pos.distance_to(pockets[i])
		if d < SimTable.pocket_capture(i) or out_of_table:
			if d < best_dist:
				best_dist = d
				best = i
	if best >= 0:
		b.pocketed = true
		b.vel = Vector2.ZERO
		b.pos = pockets[best]
		events.append({"type": "pocket", "ball": b.id, "pocket": best})
