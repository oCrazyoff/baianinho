class_name LegendaryFrame
extends Control
## O corpo da carta lendária: contorno próprio (coroa em cima, ponta embaixo, cantos cortados),
## borda que troca de cor, raios girando atrás e um reflexo que passa por cima do desenho.
## Tudo é polígono com cor nos vértices: sem shader, nada compila no meio da partida.
## Ocupa o tamanho do pai; as pontas passam um pouco para fora.

const SWEEP: float = 2.8 ## segundos entre um reflexo e o próximo
const RAYS: int = 12
const FRAME: float = 1.0 / 30.0 ## redesenha 30 vezes por segundo, para pesar menos no celular
const STARS: Array[Vector2] = [Vector2(0.9, 0.1), Vector2(0.03, 0.6), Vector2(0.97, 0.84), Vector2(0.3, 0.16)]
const PRISM: Array[Color] = [Color("ffd23f"), Color("ff7ab8"), Color("b388ff"), Color("5fd6ff"), Color("8dffb0")]

var body: Color = Color.WHITE:
	set(v):
		body = v
		queue_redraw()
var alive: bool = true ## false: só o contorno, apagado (carta trancada)
var grow: float = 0.0 ## quanto o contorno passa do retângulo, em pixels

var _time: float = 0.0
var _since: float = 0.0
var _outline: PackedVector2Array
var _front: Control


func _init(color: Color, glowing: bool = true, extra: float = 0.0) -> void:
	body = color
	alive = glowing
	grow = extra
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_time = randf() * SWEEP # cartas lado a lado não brilham juntas


func _ready() -> void:
	set_process(alive)
	resized.connect(_reshape)
	_reshape()


## A camada que fica por cima do desenho. Quem usa põe por último na carta.
func front() -> Control:
	_front = Control.new()
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	return _front


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_since += delta
	if _since < FRAME:
		return
	_since = fmod(_since, FRAME)
	queue_redraw()
	if _front != null:
		_front.queue_redraw()


## Metade direita do contorno, do alto até embaixo; a esquerda é o espelho.
static func outline(rect: Rect2) -> PackedVector2Array:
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
	for i: int in range(points.size() - 2, 0, -1):
		points.append(Vector2(-points[i].x, points[i].y))
	for i: int in points.size():
		points[i] += rect.position + Vector2(w * 0.5, 0.0)
	return points


func _reshape() -> void:
	_outline = outline(Rect2(Vector2.ZERO, size).grow(grow))
	queue_redraw()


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
		draw_colored_polygon(Transform2D(0.0, Vector2(0, size.x * 0.025)) * _outline, Color(0.02, 0.0, 0.06, 0.5))
	var shades := PackedColorArray()
	for p: Vector2 in _outline:
		shades.append(body.lightened(0.18).lerp(body.darkened(0.45), clampf(p.y / size.y, 0.0, 1.0)))
	draw_polygon(_outline, shades)
	var line: PackedVector2Array = _outline.duplicate()
	line.append(_outline[0])
	var colors := PackedColorArray()
	for i: int in line.size():
		colors.append(_prism(float(i) / _outline.size() - _time * 0.22) if alive else Color(0.45, 0.42, 0.55))
	var thick: float = maxf(2.5, size.x * 0.032)
	draw_polyline_colors(line, colors, thick, true)
	for i: int in _outline.size(): # emenda redonda nos cantos
		draw_circle(_outline[i], thick * 0.5, colors[i], true, -1.0, true)
	# Joia da coroa
	var gem: Vector2 = _outline[0] + Vector2(0, size.x * 0.085)
	var r: float = size.x * 0.042
	var shape := PackedVector2Array([gem - Vector2(0, r * 1.25), gem + Vector2(r, 0), gem + Vector2(0, r * 1.25), gem - Vector2(r, 0)])
	var tint: Color = _prism(_time * 0.22) if alive else Color(0.45, 0.42, 0.55)
	draw_polygon(shape, PackedColorArray([Color.WHITE.lerp(tint, 0.2), tint, tint.darkened(0.4), tint.lightened(0.4)]))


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
	# Reflexo: uma faixa inclinada, cortada no contorno da carta
	var t: float = fposmod(_time, SWEEP) / 0.9
	if t < 1.0:
		var wide: float = size.x * 0.2
		var lean: float = size.y * 0.35
		var x: float = lerpf(-wide - lean, size.x + wide + lean, t)
		for side: float in [-1.0, 1.0]:
			var band := PackedVector2Array([
				Vector2(x + lean, -size.y * 0.2), Vector2(x + lean + wide * side, -size.y * 0.2),
				Vector2(x - lean + wide * side, size.y * 1.2), Vector2(x - lean, size.y * 1.2)])
			for piece: PackedVector2Array in Geometry2D.intersect_polygons(_outline, band):
				if piece.size() < 3 or Geometry2D.triangulate_polygon(piece).is_empty():
					continue
				var colors := PackedColorArray()
				for p: Vector2 in piece:
					var center: float = x + lean * (1.0 - 2.0 * (p.y + size.y * 0.2) / (size.y * 1.4))
					colors.append(Color(1.0, 0.97, 0.88, 0.5 * clampf(1.0 - absf(p.x - center) / wide, 0.0, 1.0)))
				_front.draw_polygon(piece, colors)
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
