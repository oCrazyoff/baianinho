class_name PhysicsStep
extends RefCounted
## Física 2D própria e determinística (timestep fixo, sem aleatoriedade).
## Não usa nós de cena: recebe bolas, avança o tempo e registra eventos.
##
## Modelo de bola (simplificado, mas com o que dá graça à sinuca):
##  - Logo após a tacada a bola desliza. O atrito do pano freia o deslize e
##    transforma em rolamento (rolando, ela perde pouca velocidade).
##  - Batida bola-bola troca só a velocidade; o giro fica com cada bola.
##    Por isso a branca "para" (tacada no meio), "volta" (efeito embaixo)
##    ou "segue" (efeito em cima) depois de bater de frente.
##  - Efeito lateral muda o ângulo de saída da tabela.
##
## Eventos gerados (Dictionary):
##   {"type": "collision", "a": id, "b": id, "speed": velocidade de aproximação}
##   {"type": "cushion", "ball": id, "speed": velocidade contra a tabela}
##   {"type": "pocket", "ball": id, "pocket": índice}
## Cartas podem gerar outros (ex.: {"type": "explosion", "x", "y", "speed"}).

const C = preload("res://simulation/constants.gd")

const GHOST_SPEED: float = 0.25

static var _default_params := ShotParams.new()


## Velocidade da branca (m/s) para uma força de 0 a 1. A curva dá mais controle
## nas tacadas fracas e ainda deixa a força máxima bem forte.
static func speed_for_power(power: float) -> float:
	var p: float = clampf(power, 0.0, 1.0)
	return C.MAX_SHOT_SPEED * (0.15 * p + 0.85 * p * p)


## Inverso de speed_for_power.
static func power_for_speed(speed: float) -> float:
	var k: float = clampf(speed / C.MAX_SHOT_SPEED, 0.0, 1.0)
	return clampf((-0.15 + sqrt(0.0225 + 3.4 * k)) / 1.7, 0.0, 1.0)


## Aplica a tacada na branca. `angle` em radianos, `power` de 0 a 1.
## `spin`: onde o taco bate na branca, de -1 a 1. x = lado (+ direita),
## y = altura (+ em cima = "siga", - embaixo = "puxe").
## `elevation`: inclinação do taco em radianos (0 = deitado). Inclinado e com força,
## o taco bate a branca contra o pano e ela pula (dá para pular outras bolas).
static func strike(balls: Array[SimBall], angle: float, power: float, spin: Vector2 = Vector2.ZERO, elevation: float = 0.0) -> void:
	var cue := find_ball(balls, 0)
	if cue == null or cue.pocketed:
		return
	var s: Vector2 = spin.limit_length(1.0)
	var dir: Vector2 = Vector2.from_angle(angle)
	var speed: float = speed_for_power(power)
	var e: float = clampf(elevation, 0.0, C.MAX_ELEVATION)
	var vz: float = speed * sin(e) * C.JUMP_FACTOR
	if vz >= C.JUMP_MIN_VZ:
		# Parte da força vai para o pano e volta como pulo
		speed *= cos(e) * cos(e)
		cue.vz = vz
	cue.vel = dir * speed
	cue.spin = dir * speed * C.MAX_SPIN_FACTOR * s.y
	cue.side = speed * C.MAX_SPIN_FACTOR * s.x


static func find_ball(balls: Array[SimBall], id: int) -> SimBall:
	for b: SimBall in balls:
		if b.id == id:
			return b
	return null


static func is_cue(id: int) -> bool:
	return id == 0 or id >= C.EXTRA_CUE


static func any_moving(balls: Array[SimBall]) -> bool:
	for b: SimBall in balls:
		if b.is_moving():
			return true
	return false


## Avança um tick (1/TICK_HZ s). Retorna true se ainda há bola em movimento.
## `params` traz os ajustes das cartas (null = física normal).
static func tick(balls: Array[SimBall], events: Array[Dictionary], params: ShotParams = null) -> bool:
	var p: ShotParams = params if params != null else _default_params
	if not p.started and p != _default_params:
		p.started = true
		for hook: Callable in p.on_start:
			hook.call(balls, events)
	for _s: int in C.SUBSTEPS:
		_substep(balls, events, p)
	return any_moving(balls)


## Simula até todas pararem (ou até o limite). Usado pelo bot, testes e servidor.
static func simulate_to_rest(balls: Array[SimBall], max_ticks: int = C.MAX_SIM_TICKS, params: ShotParams = null) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for _t: int in max_ticks:
		if not tick(balls, events, params):
			break
	return events


static func _substep(balls: Array[SimBall], events: Array[Dictionary], params: ShotParams) -> void:
	var dt: float = C.SUB_DT
	# 1) Movimento + atrito
	for b: SimBall in balls:
		if not b.is_moving():
			continue
		b.pos += b.vel * dt
		if b.vz != 0.0 or b.z > 0.0:
			_fly(b, dt, events)
			if b.z > 0.0:
				continue # no ar não há atrito do pano
		for force: Callable in params.forces:
			force.call(b, dt)
		_apply_friction(b, dt, params.friction_scale)

	# 2) Colisões bola-bola. Bola parada só precisa olhar as que se movem
	# (`active`, em ordem); o resultado é idêntico ao de testar todos os pares.
	var n: int = balls.size()
	var reach_sq: float = C.BALL_RADIUS * 2.0 * C.BALL_RADIUS * 2.0
	var active: Array[int] = _active_balls(balls)
	for i: int in n:
		var a: SimBall = balls[i]
		if a.pocketed:
			continue
		var next: int = i + 1
		if a.vel == Vector2.ZERO:
			next = n
			for j: int in active:
				if j > i and a.pos.distance_squared_to(balls[j].pos) < reach_sq and _collide_balls(balls, a, balls[j], events, params):
					# Foi atingida: daqui em diante ela também se move
					next = j + 1
					active = _active_balls(balls)
					break
		for j: int in range(next, n):
			var b: SimBall = balls[j]
			if a.pos.distance_squared_to(b.pos) < reach_sq and not b.pocketed and _collide_balls(balls, a, b, events, params):
				active = _active_balls(balls)

	# 3) Tabelas, pontas das caçapas e caçapas
	for b: SimBall in balls:
		if not b.is_moving():
			continue
		_collide_cushions(b, events, params)
		_collide_jaws(b)
		_check_pockets(b, events, params)


static func _active_balls(balls: Array[SimBall]) -> Array[int]:
	var out: Array[int] = []
	for i: int in balls.size():
		if not balls[i].pocketed and balls[i].vel != Vector2.ZERO:
			out.append(i)
	return out


## Bola no ar: sobe, cai com a gravidade e quica no pano até assentar.
static func _fly(b: SimBall, dt: float, events: Array[Dictionary]) -> void:
	b.vz -= C.GRAVITY * dt
	b.z += b.vz * dt
	if b.z > 0.0:
		return
	b.z = 0.0
	var impact: float = -b.vz
	b.vz = impact * C.LANDING_BOUNCE
	if b.vz < C.JUMP_MIN_VZ * 0.5:
		b.vz = 0.0
	if impact > 0.3:
		events.append({"type": "land", "ball": b.id, "speed": impact})


## Separa duas bolas encostadas e troca o impulso. Devolve true se bateram.
static func _collide_balls(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary], params: ShotParams) -> bool:
	var min_d: float = C.BALL_RADIUS * 2.0
	var delta: Vector2 = b.pos - a.pos
	var dist_sq: float = delta.length_squared()
	if dist_sq >= min_d * min_d or dist_sq == 0.0:
		return false
	if a.vel == Vector2.ZERO and b.vel == Vector2.ZERO:
		return false
	if not params.ghost_ids.is_empty() and _passes_through(a, b, params):
		return false
	# Uma passando por cima da outra (pulo): só bate se os centros se encostam no 3D
	var dz: float = a.z - b.z
	if dist_sq + dz * dz >= min_d * min_d:
		return false
	var dist: float = sqrt(dist_sq)
	var normal: Vector2 = delta / dist
	var overlap: float = (min_d - dist) * 0.5
	a.pos -= normal * overlap
	b.pos += normal * overlap
	var approach: float = (a.vel - b.vel).dot(normal)
	if approach <= 0.0:
		return false
	var impulse: float = approach * (1.0 + C.BALL_RESTITUTION) * 0.5
	a.vel -= normal * impulse
	b.vel += normal * impulse
	events.append({"type": "collision", "a": a.id, "b": b.id, "speed": approach})
	for hook: Callable in params.on_collision:
		hook.call(balls, a, b, events)
	return true


## Bola Fantasma: rápida, a bola atravessa; devagar ela volta a ser sólida, para não parar dentro de outra.
static func _passes_through(a: SimBall, b: SimBall, params: ShotParams) -> bool:
	return _is_ghost(a, b, params) or _is_ghost(b, a, params)


static func _is_ghost(ball: SimBall, other: SimBall, params: ShotParams) -> bool:
	return other.id in params.ghost_ids and ball.vel.length() > GHOST_SPEED \
		and (is_cue(ball.id) or params.ghost_all and not ball.id in params.ghost_ids)


## Atrito do pano: deslizando, freia forte e "pega" giro até rolar;
## rolando, perde pouca velocidade.
static func _apply_friction(b: SimBall, dt: float, scale: float) -> void:
	var slip: Vector2 = b.vel - b.spin
	var slip_len: float = slip.length()
	var dv: float = C.SLIDE_DECEL * scale * dt
	if slip_len > 0.0005:
		# A força de atrito freia a bola (dv) e aumenta o giro (2.5 * dv):
		# o deslize cai 3.5 * dv por passo, até virar rolamento puro.
		if slip_len <= 3.5 * dv:
			b.vel -= slip / 3.5
			b.spin = b.vel
		else:
			var sdir: Vector2 = slip / slip_len
			b.vel -= sdir * dv
			b.spin += sdir * dv * 2.5
	else:
		b.spin = b.vel
		var speed: float = b.vel.length()
		var new_speed: float = speed - (C.ROLLING_DECEL + C.LINEAR_DAMPING * speed) * scale * dt
		if new_speed < C.STOP_SPEED:
			b.stop()
			return
		b.vel *= new_speed / speed
		b.spin = b.vel
	# Efeito lateral vai acabando aos poucos
	b.side = move_toward(b.side, 0.0, C.SIDE_SPIN_DECAY * dt)
	if b.vel.length() < C.STOP_SPEED and b.spin.length() < C.STOP_SPEED:
		b.stop()


static func _collide_cushions(b: SimBall, events: Array[Dictionary], params: ShotParams) -> void:
	var r: float = C.BALL_RADIUS
	var impact: float = 0.0
	# Tabelas compridas (y = ±HALF_W), com abertura no meio e nos cantos
	var ax: float = absf(b.pos.x)
	# (caçapa fechada por carta vira tabela)
	if (ax > C.SIDE_MOUTH and ax < C.HALF_L - C.CORNER_MOUTH) or _mouth_blocked(b, params):
		if b.pos.y > C.HALF_W - r and b.vel.y > 0.0:
			b.pos.y = C.HALF_W - r
			impact = maxf(impact, _bounce(b, Vector2(0, 1)))
		elif b.pos.y < -C.HALF_W + r and b.vel.y < 0.0:
			b.pos.y = -C.HALF_W + r
			impact = maxf(impact, _bounce(b, Vector2(0, -1)))
	# Tabelas curtas (x = ±HALF_L)
	if absf(b.pos.y) < C.HALF_W - C.CORNER_MOUTH or (ax > C.HALF_L - C.CORNER_MOUTH and _mouth_blocked(b, params)):
		if b.pos.x > C.HALF_L - r and b.vel.x > 0.0:
			b.pos.x = C.HALF_L - r
			impact = maxf(impact, _bounce(b, Vector2(1, 0)))
		elif b.pos.x < -C.HALF_L + r and b.vel.x < 0.0:
			b.pos.x = -C.HALF_L + r
			impact = maxf(impact, _bounce(b, Vector2(-1, 0)))
	if impact > 0.0:
		events.append({"type": "cushion", "ball": b.id, "speed": impact})


## A bola está na boca de uma caçapa fechada?
static func _mouth_blocked(b: SimBall, params: ShotParams) -> bool:
	if params.blocked_pockets.is_empty() and params.pocket_only.is_empty():
		return false
	var pos: Vector2 = b.pos
	var col: int = 1
	if absf(pos.x) >= C.HALF_L - C.CORNER_MOUTH:
		col = 2 if pos.x > 0.0 else 0
	elif absf(pos.x) > C.SIDE_MOUTH:
		return false
	return params.is_blocked(col + (3 if pos.y > 0.0 else 0), b.id)


## Rebate a bola numa tabela. `n` aponta da bola para a tabela.
## Retorna a velocidade do impacto.
static func _bounce(b: SimBall, n: Vector2) -> float:
	var vn: float = b.vel.dot(n)
	if vn <= 0.0:
		return 0.0
	b.vel -= n * vn * (1.0 + C.CUSHION_RESTITUTION)
	# O giro "pra frente" contra a tabela se inverte em parte
	var sn: float = b.spin.dot(n)
	b.spin -= n * sn * (1.0 + C.CUSHION_SPIN_KEEP)
	# Efeito lateral: a borda da bola "agarra" na tabela e muda o ângulo de saída
	if b.side != 0.0:
		var grip: float = clampf(b.side * C.CUSHION_SIDE_GRIP, -vn * 0.6, vn * 0.6)
		var kick: Vector2 = n.rotated(PI * 0.5) * grip
		b.vel += kick
		b.spin += kick
		b.side *= 0.5
	return vn


static func _collide_jaws(b: SimBall) -> void:
	var r: float = C.BALL_RADIUS
	# Longe das tabelas não há ponta para bater
	if absf(b.pos.x) < C.HALF_L - r and absf(b.pos.y) < C.HALF_W - r:
		return
	for p: Vector2 in SimTable.jaw_points():
		var delta: Vector2 = b.pos - p
		var dist_sq: float = delta.length_squared()
		if dist_sq >= r * r or dist_sq == 0.0:
			continue
		var dist: float = sqrt(dist_sq)
		var normal: Vector2 = delta / dist
		b.pos = p + normal * r
		_bounce(b, -normal)


static func _check_pockets(b: SimBall, events: Array[Dictionary], params: ShotParams) -> void:
	if b.z > C.BALL_RADIUS * 0.5:
		return # passando por cima da caçapa
	if params.hole.is_finite() and b.id != 8 and not is_cue(b.id) and b.pos.distance_to(params.hole) < C.HOLE_CAPTURE:
		b.pocketed = true
		b.stop()
		b.pos = params.hole
		_drop(b, SimTable.pockets().size(), events, params)
		return
	# Caçapa aumentada (carta, poder, amuleto) é só para as coloridas: a branca cai no tamanho
	# normal. Bola parada nem chega aqui, então ninguém é engolido sem ter sido tocado.
	var normal_size: bool = is_cue(b.id)
	# Todas as caçapas ficam além das tabelas compridas: no meio da mesa não há o que testar
	if absf(b.pos.y) < C.HALF_W + C.CORNER_POCKET_OFFSET - C.CORNER_CAPTURE * params.max_capture() - 0.001 and absf(b.pos.x) < C.HALF_L:
		return
	var pockets: Array[Vector2] = SimTable.pockets()
	var out_of_table: bool = absf(b.pos.x) > C.HALF_L + C.BALL_RADIUS or absf(b.pos.y) > C.HALF_W + C.BALL_RADIUS
	var best: int = -1
	var best_dist: float = INF
	for i: int in pockets.size():
		if params.is_blocked(i, b.id):
			continue
		var d: float = b.pos.distance_to(pockets[i])
		if d < SimTable.pocket_capture(i) * (1.0 if normal_size else params.capture_of(i)) or out_of_table:
			if d < best_dist:
				best_dist = d
				best = i
	if best >= 0:
		b.pocketed = true
		b.stop()
		b.pos = pockets[best]
		_drop(b, best, events, params)


static func _drop(b: SimBall, pocket: int, events: Array[Dictionary], params: ShotParams) -> void:
	events.append({"type": "pocket", "ball": b.id, "pocket": pocket})
	if b.id < C.EXTRA_CUE:
		for hook: Callable in params.on_pocket:
			hook.call(b)
