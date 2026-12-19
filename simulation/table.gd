class_name SimTable
extends RefCounted
## Geometria da mesa: caçapas, pontos de saída e arrumação das bolas.

const C = preload("res://simulation/constants.gd")

# Ordem das bolas no triângulo (linha por linha, a partir do ápice).
# A 8 fica no centro e os cantos de trás têm uma lisa e uma listrada.
const RACK_ORDER: Array[int] = [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 6, 13, 7, 14, 15]


static func pockets() -> Array[Vector2]:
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
static func rack() -> Array[SimBall]:
	var balls: Array[SimBall] = []
	balls.append(SimBall.new(0, head_spot()))
	var d: float = C.BALL_RADIUS * 2.0 + 0.0004
	var row_dx: float = d * sqrt(3.0) * 0.5
	var i: int = 0
	for row: int in 5:
		for k: int in row + 1:
			var p := foot_spot() + Vector2(row * row_dx, (k - row * 0.5) * d)
			balls.append(SimBall.new(RACK_ORDER[i], p))
			i += 1
	balls.sort_custom(func(a: SimBall, b: SimBall) -> bool: return a.id < b.id)
	return balls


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
