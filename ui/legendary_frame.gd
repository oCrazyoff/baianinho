class_name LegendaryFrame
extends CardFrame
## O corpo da carta lendária: contorno próprio (coroa em cima, ponta embaixo, cantos cortados),
## borda que troca de cor, raios girando atrás e um reflexo que passa por cima do desenho.

const SWEEP: float = 2.8 ## segundos entre um reflexo e o próximo
const RAYS: int = 12
const STARS: Array[Vector2] = [Vector2(0.9, 0.1), Vector2(0.03, 0.6), Vector2(0.97, 0.84), Vector2(0.3, 0.16)]
const PRISM: Array[Color] = [Color("ffd23f"), Color("ff7ab8"), Color("b388ff"), Color("5fd6ff"), Color("8dffb0")]


func _sweep_every() -> float:
	return SWEEP


func _shape(rect: Rect2) -> PackedVector2Array:
	var w: float = rect.size.x
	var h: float = rect.size.y
	var right: Array[Vector2] = [
		Vector2(0.09, -0.035), Vector2(0.17, -0.09), Vector2(0.22, 0.0), # coroa
		Vector2(0.4, 0.0), Vector2(0.5, 0.1), # canto cortado
	]
	var points := PackedVector2Array([Vector2(0.0, -0.15) * w])
	for p: Vector2 in right:
		points.append(p * w)
	points.append(Vector2(0.5 * w, h * 0.5 - 0.09 * w))
	points.append(Vector2(0.545 * w, h * 0.5)) # ponta do lado
	points.append(Vector2(0.5 * w, h * 0.5 + 0.09 * w))
	points.append(Vector2(0.5 * w, h - 0.1 * w))
	points.append(Vector2(0.4 * w, h))
	points.append(Vector2(0.14 * w, h))
	points.append(Vector2(0.0, h + 0.09 * w))
	return _mirror(points, rect)


func _prism(at: float) -> Color:
	var x: float = fposmod(at, 1.0) * PRISM.size()
	var i: int = int(x) % PRISM.size()
	return PRISM[i].lerp(PRISM[(i + 1) % PRISM.size()], x - floorf(x))


func _draw() -> void:
	if _outline.is_empty() or size.x < 1.0:
		return
	var middle: Vector2 = size * 0.5
	if alive:
		_draw_rays(middle)
		_draw_glow(middle)
	else:
		_draw_shadow()
	_draw_body(body.lightened(0.18), body.darkened(0.45))
	var line: PackedVector2Array = _outline.duplicate()
	line.append(_outline[0])
	var colors := PackedColorArray()
	for i: int in line.size():
		colors.append(_prism(float(i) / _outline.size() - _time * 0.22) if alive else DEAD)
	var thick: float = maxf(2.5, size.x * 0.032)
	draw_polyline_colors(line, colors, thick, true)
	for i: int in _outline.size(): # emenda redonda nos cantos
		draw_circle(_outline[i], thick * 0.5, colors[i], true, -1.0, true)
	# Joia da coroa
	_draw_gem(_outline[0] + Vector2(0, size.x * 0.085), size.x * 0.042, _prism(_time * 0.22) if alive else DEAD)
	_draw_focus()


func _draw_rays(middle: Vector2) -> void:
	var far: Vector2 = size * 0.5 + Vector2.ONE * size.x * 0.32 # acompanha a carta, sem cobrir as vizinhas
	for i: int in RAYS:
		var angle: float = TAU * i / RAYS + _time * 0.25
		var half: float = 0.1 if i % 2 == 0 else 0.055
		var tint: Color = _prism(float(i) / RAYS + _time * 0.1)
		var reach: Vector2 = far * (1.0 if i % 2 == 0 else 0.9)
		draw_polygon(
			PackedVector2Array([middle, middle + Vector2.from_angle(angle - half) * reach, middle + Vector2.from_angle(angle + half) * reach]),
			PackedColorArray([Color(tint, 0.95), Color(tint, 0.0), Color(tint, 0.0)]))


## Aura colada no contorno, que respira.
func _draw_glow(middle: Vector2) -> void:
	var reach: float = size.x * (0.1 + 0.025 * sin(_time * 2.6))
	var n: int = _outline.size()
	for i: int in n:
		var a: Vector2 = _outline[i]
		var b: Vector2 = _outline[(i + 1) % n]
		var tint: Color = _prism(float(i) / n - _time * 0.22)
		draw_polygon(
			PackedVector2Array([a, b, b + (b - middle).normalized() * reach, a + (a - middle).normalized() * reach]),
			PackedColorArray([Color(tint, 0.6), Color(tint, 0.6), Color(tint, 0.0), Color(tint, 0.0)]))


func _draw_front() -> void:
	if not alive or _outline.is_empty():
		return
	_draw_sweep(Color(1.0, 0.97, 0.88), 0.2, 0.5)
	# Estrelinhas que piscam em lugares fixos
	for i: int in STARS.size():
		var pulse: float = sin(_time * 1.9 + i * 1.7)
		if pulse <= 0.02: # pequena demais para se ver, e a Godot não consegue desenhar um polígono tão miúdo
			continue
		var c: Vector2 = STARS[i] * size
		var r: float = size.x * 0.075 * pulse
		var star := PackedVector2Array()
		for k: int in 8:
			star.append(c + Vector2.from_angle(TAU * k / 8.0) * (r if k % 2 == 0 else r * 0.22))
		_front.draw_colored_polygon(star, Color(1.0, 0.98, 0.9, pulse))
