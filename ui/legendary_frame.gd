class_name LegendaryFrame
extends CardFrame
## O corpo da carta lendária: contorno próprio (coroa em cima, ponta embaixo, cantos cortados),
## borda que troca de cor, raios girando atrás e um reflexo que passa por cima do desenho.

const SWEEP: float = 2.8 ## segundos entre um reflexo e o próximo
const RAYS: int = 12
const STARS: Array[Vector2] = [Vector2(0.9, 0.1), Vector2(0.03, 0.6), Vector2(0.97, 0.84), Vector2(0.3, 0.16)]
const PRISM: Array[Color] = [Color("ffd23f"), Color("ff7ab8"), Color("b388ff"), Color("5fd6ff"), Color("8dffb0")]

var _around: PackedInt32Array # os triângulos da aura
static var _rainbow: Texture2D # as cores do PRISM, em volta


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


static func _prism(at: float) -> Color:
	var x: float = fposmod(at, 1.0) * PRISM.size()
	var i: int = int(x) % PRISM.size()
	return PRISM[i].lerp(PRISM[(i + 1) % PRISM.size()], x - floorf(x))


func _build(b: PolyBrush) -> void:
	if not alive:
		_add_shadow(b)
	_add_body(b, body.lightened(0.18), body.darkened(0.45))


func _draw() -> void:
	if _outline.is_empty() or size.x < 1.0:
		return
	if _still == null:
		_still = PolyBrush.new()
		_build(_still)
	if alive:
		var light := PolyBrush.new()
		_add_rays(light)
		_add_glow(light)
		light.paint(self)
	_still.paint(self)
	if _edge == null:
		_edge = PolyBrush.new()
		if alive:
			_edge.color_loop(_outline, maxf(2.5, size.x * 0.032))
		else:
			_edge.flat_loop(_outline, DEAD, maxf(2.5, size.x * 0.032))
	if _rainbow == null:
		_rainbow = PolyBrush.strip(_prism)
	_edge.paint(self, _rainbow if alive else null, -_time * 0.22)
	# Joia da coroa
	var top := PolyBrush.new()
	_add_gem(top, _outline[0] + Vector2(0, size.x * 0.085), size.x * 0.042, _prism(_time * 0.22) if alive else DEAD)
	_add_focus(top)
	top.paint(self)


func _add_rays(b: PolyBrush) -> void:
	var middle: Vector2 = size * 0.5
	var far: Vector2 = middle + Vector2.ONE * size.x * 0.32 # acompanha a carta, sem cobrir as vizinhas
	for i: int in RAYS:
		var angle: float = TAU * i / RAYS + _time * 0.25
		var half: float = 0.1 if i % 2 == 0 else 0.055
		var tint: Color = _prism(float(i) / RAYS + _time * 0.1)
		var reach: Vector2 = far * (1.0 if i % 2 == 0 else 0.9)
		b.poly(
			PackedVector2Array([middle, middle + Vector2.from_angle(angle - half) * reach, middle + Vector2.from_angle(angle + half) * reach]),
			PackedColorArray([Color(tint, 0.95), Color(tint, 0.0), Color(tint, 0.0)]))


## Aura colada no contorno, que respira.
func _add_glow(b: PolyBrush) -> void:
	var middle: Vector2 = size * 0.5
	var reach: float = size.x * (0.1 + 0.025 * sin(_time * 2.6))
	var n: int = _outline.size()
	var first: int = b.points.size()
	for i: int in n: # cada ponta serve aos dois pedaços vizinhos
		var p: Vector2 = _outline[i]
		var tint: Color = _prism(float(i) / n - _time * 0.22)
		b.points.append(p)
		b.points.append(p + (p - middle).normalized() * reach)
		b.colors.append(Color(tint, 0.6))
		b.colors.append(Color(tint, 0.0))
	if _around.is_empty():
		for i: int in n:
			var a: int = first + i * 2
			var c: int = first + (i + 1) % n * 2
			_around.append_array(PackedInt32Array([a, c, c + 1, a, c + 1, a + 1]))
	b.indices.append_array(_around)


func _draw_front() -> void:
	if not alive or _outline.is_empty():
		return
	var b := PolyBrush.new()
	_add_sweep(b, Color(1.0, 0.97, 0.88), 0.2, 0.5)
	# Estrelinhas que piscam em lugares fixos
	for i: int in STARS.size():
		var pulse: float = sin(_time * 1.9 + i * 1.7)
		if pulse <= 0.02: # pequena demais para se ver
			continue
		var r: float = size.x * 0.075 * pulse
		var star := PackedVector2Array([STARS[i] * size]) # do meio para as pontas, em leque
		for k: int in 9:
			star.append(star[0] + Vector2.from_angle(TAU * k / 8.0) * (r if k % 2 == 0 else r * 0.22))
		b.flat(star, Color(1.0, 0.98, 0.9, pulse))
	b.paint(_front)
