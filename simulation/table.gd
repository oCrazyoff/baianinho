class_name SimTable
extends RefCounted
## Geometria da mesa: caçapas, pontos de saída e arrumação das bolas.

const C = preload("res://simulation/constants.gd")

# Ordem das bolas no triângulo (linha por linha, a partir do ápice).
# A 8 fica no centro e os cantos de trás têm uma lisa e uma listrada.
const RACK_ORDER: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 6, 13, 7, 14, 15]


static var _pockets: Array[Vector2] = _make_pockets()
static var _jaws: Array[Vector2] = _make_jaw_points()


## Centros das caçapas (lista pronta: só para leitura).
static func pockets() -> Array[Vector2]:
	return _pockets


static func _make_pockets() -> Array[Vector2]:
	var cx: float = C.HALF_L + C.CORNER_POCKET_OFFSET
	var cy: float = C.HALF_W + C.CORNER_POCKET_OFFSET
	var sy: float = C.HALF_W + C.SIDE_POCKET_OFFSET
	return [
		Vector2(-cx, -cy), Vector2(0.0, -sy), Vector2(cx, -cy),
		Vector2(-cx, cy), Vector2(0.0, sy), Vector2(cx, cy),
	]


static func is_side_pocket(index: int) -> bool:
	return index == 1 or index == 4


static func pocket_capture(index: int) -> float:
	return C.SIDE_CAPTURE if is_side_pocket(index) else C.CORNER_CAPTURE


## Ponto de mira dentro da boca da caçapa (usado pelo bot).
static func pocket_aim_point(index: int) -> Vector2:
	var p: Vector2 = pockets()[index]
	if is_side_pocket(index):
		return Vector2(0.0, signf(p.y) * (C.HALF_W - C.BALL_RADIUS * 0.3))
	return Vector2(signf(p.x) * (C.HALF_L - C.BALL_RADIUS * 0.6), signf(p.y) * (C.HALF_W - C.BALL_RADIUS * 0.6))


## Pontas das tabelas na boca das caçapas (colidem como pontos).
static func jaw_points() -> Array[Vector2]:
	return _jaws


static func _make_jaw_points() -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			pts.append(Vector2(sx * C.HALF_L, sy * (C.HALF_W - C.CORNER_MOUTH)))
			pts.append(Vector2(sx * (C.HALF_L - C.CORNER_MOUTH), sy * C.HALF_W))
			pts.append(Vector2(sx * C.SIDE_MOUTH, sy * C.HALF_W))
	return pts


static func head_spot() -> Vector2:
	return Vector2(-C.TABLE_LENGTH * 0.25, 0.0)


static func foot_spot() -> Vector2:
	return Vector2(C.TABLE_LENGTH * 0.25, 0.0)


## Bolas na posição inicial: branca no head spot e triângulo no foot spot.
## `per_group` menor que 7 monta um triângulo menor (partidas curtas da jornada).
static func rack(per_group: int = 7) -> Array[SimBall]:
	var balls: Array[SimBall] = []
	balls.append(SimBall.new(0, head_spot()))
	var order: Array[int] = RACK_ORDER if per_group >= 7 else _small_rack_order(per_group)
	var d: float = C.BALL_RADIUS * 2.0 + 0.0004
	var row_dx: float = d * sqrt(3.0) * 0.5
	var i: int = 0
	for row: int in 5:
		for k: int in row + 1:
			if i >= order.size():
				break
			var p := foot_spot() + Vector2(row * row_dx, (k - row * 0.5) * d)
			balls.append(SimBall.new(order[i], p))
			i += 1
	balls.sort_custom(func(a: SimBall, b: SimBall) -> bool: return a.id < b.id)
	return balls


## Lisas e listradas alternadas, com a 8 no meio da terceira linha.
static func _small_rack_order(per_group: int) -> Array[int]:
	var order: Array[int] = []
	for n: int in range(1, per_group + 1):
		order.append(n)
		order.append(n + 8)
	order.insert(mini(4, order.size()), 8)
	return order


## A branca pode ser colocada aqui? Dentro da mesa, sem encostar em outra bola e longe da
## boca das caçapas (nem com Caçapas Gulosas ela cai sozinha).
static func can_place(balls: Array[SimBall], p: Vector2) -> bool:
	if not p.is_finite() or absf(p.x) > C.HALF_L - C.BALL_RADIUS or absf(p.y) > C.HALF_W - C.BALL_RADIUS:
		return false
	for i: int in _pockets.size():
		if p.distance_to(_pockets[i]) < pocket_capture(i) * 1.6 + 0.005:
			return false
	for b: SimBall in balls:
		if b.id != 0 and not b.pocketed and b.pos.distance_to(p) < C.BALL_RADIUS * 2.02:
			return false
	return true


## O lugar livre mais perto de onde a pessoa apontou (Vector2.INF se não achar).
static func nearest_place(balls: Array[SimBall], p: Vector2) -> Vector2:
	var edge := Vector2(C.HALF_L - C.BALL_RADIUS - 0.001, C.HALF_W - C.BALL_RADIUS - 0.001)
	p = p.clamp(-edge, edge)
	if can_place(balls, p):
		return p
	# Empurra para a borda do que está no caminho: arrastando, a branca contorna sem dar pulos
	var q0: Vector2 = p
	for i: int in 6:
		for b: SimBall in balls:
			if b.id != 0 and not b.pocketed:
				q0 = _push_out(q0, b.pos, C.BALL_RADIUS * 2.02 + 0.0004)
		for k: int in _pockets.size():
			q0 = _push_out(q0, _pockets[k], pocket_capture(k) * 1.6 + 0.0054)
		q0 = q0.clamp(-edge, edge)
		if can_place(balls, q0):
			return q0
	for ring: int in range(1, 25):
		for k: int in 24:
			var q: Vector2 = (p + Vector2.from_angle(TAU * k / 24.0) * ring * 0.006).clamp(-edge, edge)
			if can_place(balls, q):
				return q
	return Vector2.INF


static func _push_out(p: Vector2, center: Vector2, radius: float) -> Vector2:
	var d: Vector2 = p - center
	if d.length() >= radius:
		return p
	return center + (d.normalized() if d.length() > 0.00001 else Vector2.LEFT) * radius


## Encontra um lugar livre perto de `spot` (para recolocar a branca ou a 8).
static func free_spot(balls: Array[SimBall], spot: Vector2, ignore_id: int) -> Vector2:
	var p := spot
	var step: float = C.BALL_RADIUS * 2.2
	for attempt: int in 40:
		var ok := true
		for b: SimBall in balls:
			if b.id == ignore_id or b.pocketed:
				continue
			if b.pos.distance_to(p) < C.BALL_RADIUS * 2.05:
				ok = false
				break
		if ok:
			return p
		var n: int = (attempt >> 1) + 1
		p = spot + Vector2(-step * n * (1.0 if attempt % 2 == 0 else -1.0), 0.0)
		p.x = clampf(p.x, -C.HALF_L + C.BALL_RADIUS * 2.0, C.HALF_L - C.BALL_RADIUS * 2.0)
	return spot


## A caçapa mais perto de `from`.
static func nearest_pocket(from: Vector2) -> int:
	var best: int = 0
	for i: int in pockets().size():
		if from.distance_squared_to(pockets()[i]) < from.distance_squared_to(pockets()[best]):
			best = i
	return best


## Um dos 4 lados da mesa vista de cima: 0 direita, 1 baixo, 2 esquerda, 3 cima.
static func side_dir(side: int) -> Vector2:
	return [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][posmod(side, 4)]
