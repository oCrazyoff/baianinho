class_name CardFrame
extends Control
## O corpo de uma carta, com a cara da raridade dela. Cada degrau tem um contorno próprio e mais vida:
##  - comum: cartão liso, de borda fina e apagada, parado;
##  - rara: cantos cortados, borda dupla de metal azul e um reflexo de vez em quando;
##  - épica: ponta com joia em cima e embaixo, borda roxa com luzes correndo, aura e faíscas;
##  - lendária: `LegendaryFrame`, acima de todas.
## Tudo é polígono com cor nos vértices: sem shader, nada compila no meio da partida. Vai tudo por `PolyBrush`,
## em poucas malhas: o que não muda fica guardado, e só o que se mexe é refeito.
## Ocupa o tamanho do pai; as pontas passam um pouco para fora.

const FRAME: float = 1.0 / 30.0 ## redesenha 30 vezes por segundo, para pesar menos no celular
const SWEEP_TIME: float = 0.9 ## quanto dura a passagem do reflexo
const DEAD := Color(0.45, 0.42, 0.55) ## borda da carta trancada
const COLORS: Array[Color] = [Color("c9c7d4"), Color("7fb2ff"), Color("cf9bff"), Color("ffd23f")]

var rarity: CardData.Rarity = CardData.Rarity.COMMON
var body: Color = Color.WHITE:
	set(v):
		body = v
		_still = null
		queue_redraw()
var focused: bool = false: ## contorno branco de quem navega pelo teclado
	set(v):
		focused = v
		_still = null
		queue_redraw()
var alive: bool = true ## false: só o contorno, apagado (carta trancada)
var grow: float = 0.0 ## quanto o contorno passa do retângulo, em pixels

var _time: float = 0.0
var _since: float = 0.0
var _outline: PackedVector2Array
var _order: PackedInt32Array # os triângulos do contorno
var _front: Control
var _scroll: ScrollContainer # a lista que rola em que a carta está, se houver
var _still: PolyBrush # o que não muda de um quadro para o outro
var _edge: PolyBrush # a borda que muda de cor: os pontos ficam, a cor corre por ela
static var _dead: Texture2D
static var _lights: Texture2D # as cores da borda da épica


static func create(of: CardData.Rarity, color: Color, glowing: bool = true, extra: float = 0.0) -> CardFrame:
	var f: CardFrame = LegendaryFrame.new() if of == CardData.Rarity.LEGENDARY else CardFrame.new()
	f.rarity = of
	f.body = color
	f.alive = glowing
	f.grow = extra
	return f


func _init() -> void:
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED # a cor que corre pela borda
	_time = randf() * 6.0 # cartas lado a lado não brilham juntas


func _ready() -> void:
	var above: Node = get_parent()
	while above is Control and _scroll == null:
		_scroll = above as ScrollContainer
		above = above.get_parent()
	set_process(alive and rarity != CardData.Rarity.COMMON)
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
	var was_sweeping: bool = _sweep_at() < 1.0
	_time += delta
	_since += delta
	if _since < FRAME:
		return
	_since = fmod(_since, FRAME)
	if not _on_show():
		return
	if rarity != CardData.Rarity.RARE:
		queue_redraw()
	elif not was_sweeping and _sweep_at() >= 1.0:
		return # a rara fica parada entre um reflexo e outro
	if _front != null:
		_front.queue_redraw()


## Fora da parte da lista que aparece, não há por que redesenhar.
func _on_show() -> bool:
	return _scroll == null or _scroll.get_global_rect().grow(size.x * 0.35).intersects(get_global_rect())


## Segundos entre um reflexo e o próximo.
func _sweep_every() -> float:
	return 5.0 if rarity == CardData.Rarity.RARE else 3.8


## Em que ponto da passagem está o reflexo (1 ou mais = não aparece).
func _sweep_at() -> float:
	return fposmod(_time, _sweep_every()) / SWEEP_TIME


# --- contorno ---------------------------------------------------------------------

func _shape(rect: Rect2) -> PackedVector2Array:
	var w: float = rect.size.x
	var h: float = rect.size.y
	var points := PackedVector2Array()
	match rarity:
		CardData.Rarity.COMMON:
			var r: float = w * 0.07
			for corner: int in 4:
				var c := Vector2(w - r if corner in [0, 1] else r, r if corner in [0, 3] else h - r)
				for k: int in 6:
					points.append(rect.position + c + Vector2.from_angle(-PI * 0.5 + (corner + k / 5.0) * PI * 0.5) * r)
			return points
		CardData.Rarity.RARE:
			points = PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.41 * w, 0.0), Vector2(0.5 * w, 0.09 * w),
				Vector2(0.5 * w, h - 0.09 * w), Vector2(0.41 * w, h), Vector2(0.0, h)])
			points = _mirror(points, rect)
			points.remove_at(5) # o meio de cima e o de baixo não são pontas
			points.remove_at(0)
			return points
		_:
			points = PackedVector2Array([Vector2(0.0, -0.085 * w), Vector2(0.13 * w, 0.0), Vector2(0.4 * w, 0.0), Vector2(0.5 * w, 0.1 * w),
				Vector2(0.5 * w, h - 0.1 * w), Vector2(0.4 * w, h), Vector2(0.11 * w, h), Vector2(0.0, h + 0.055 * w)])
	return _mirror(points, rect)


## Completa a metade da direita (do alto até embaixo, com x a partir do meio) com o espelho dela.
static func _mirror(points: PackedVector2Array, rect: Rect2) -> PackedVector2Array:
	for i: int in range(points.size() - 2, 0, -1):
		points.append(Vector2(-points[i].x, points[i].y))
	for i: int in points.size():
		points[i] += rect.position + Vector2(rect.size.x * 0.5, 0.0)
	return points


func _reshape() -> void:
	_outline = _shape(Rect2(Vector2.ZERO, size).grow(grow))
	_order = Geometry2D.triangulate_polygon(_outline)
	_still = null
	_edge = null
	queue_redraw()


## O contorno fechado e picado em pedaços curtos, para a cor correr macia por ele.
func _fine_line(step: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i: int in _outline.size():
		var a: Vector2 = _outline[i]
		var b: Vector2 = _outline[(i + 1) % _outline.size()]
		var cuts: int = maxi(1, ceili(a.distance_to(b) / step))
		for k: int in cuts:
			line.append(a.lerp(b, float(k) / cuts))
	return line


# --- desenho ----------------------------------------------------------------------

func _draw() -> void:
	if _outline.is_empty() or size.x < 1.0:
		return
	if _still == null:
		_still = PolyBrush.new()
		_build(_still)
	match rarity:
		CardData.Rarity.COMMON, CardData.Rarity.RARE:
			_still.paint(self)
		_:
			_draw_epic()


## A parte parada do corpo.
func _build(b: PolyBrush) -> void:
	match rarity:
		CardData.Rarity.COMMON:
			_build_common(b)
			_add_focus(b)
		CardData.Rarity.RARE:
			_build_rare(b)
			_add_focus(b)
		_:
			if not alive:
				_add_shadow(b)
			_add_body(b, body.lightened(0.14), body.darkened(0.45))
			b.flat_loop(_outline, Color("4a1d86") if alive else DEAD.darkened(0.4), maxf(3.5, size.x * 0.055))


func _add_shadow(b: PolyBrush) -> void:
	b.flat(Transform2D(0.0, Vector2(0, size.x * 0.03)) * _outline, Color(0.02, 0.0, 0.06, 0.5), _order)


func _add_body(b: PolyBrush, top: Color, bottom: Color) -> void:
	var shades := PackedColorArray()
	for p: Vector2 in _outline:
		shades.append(top.lerp(bottom, clampf(p.y / size.y, 0.0, 1.0)))
	b.poly(_outline, shades, _order)


func _add_focus(b: PolyBrush) -> void:
	if focused:
		b.flat_loop(_outline, Color.WHITE, maxf(2.0, size.x * 0.02))


func _add_gem(b: PolyBrush, at: Vector2, r: float, tint: Color) -> void:
	b.poly(PackedVector2Array([at - Vector2(0, r * 1.25), at + Vector2(r, 0), at + Vector2(0, r * 1.25), at - Vector2(r, 0)]),
		PackedColorArray([Color.WHITE.lerp(tint, 0.2), tint, tint.darkened(0.4), tint.lightened(0.4)]))


## Cartão simples: cor lavada, sem degradê nem brilho.
func _build_common(b: PolyBrush) -> void:
	_add_shadow(b)
	var flat: Color = body.lerp(Color(body.get_luminance(), body.get_luminance(), body.get_luminance() * 1.1), 0.45).darkened(0.12)
	_add_body(b, flat, flat)
	b.flat_loop(_outline, COLORS[0].darkened(0.28) if alive else DEAD.darkened(0.25), maxf(1.5, size.x * 0.014))


## Metal azul: borda grossa, uma linha clara por dentro e um rebite em cada canto.
func _build_rare(b: PolyBrush) -> void:
	_add_shadow(b)
	_add_body(b, body.lightened(0.1), body.darkened(0.35))
	var w: float = size.x
	var tint: Color = COLORS[1] if alive else DEAD
	b.flat_loop(_outline, tint.darkened(0.45), maxf(3.0, w * 0.042))
	b.flat_loop(_outline, tint.lightened(0.15), maxf(1.5, w * 0.018))
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var inward := Vector2(1.0 - 2.0 * corner.x, 1.0 - 2.0 * corner.y)
		_add_gem(b, corner * size + inward * (w * 0.045 - grow), w * 0.03, tint)


## Borda roxa com duas luzes correndo, aura que respira e joia no alto.
func _draw_epic() -> void:
	var w: float = size.x
	var tint: Color = COLORS[2] if alive else DEAD
	if alive:
		var aura := PolyBrush.new()
		_add_aura(aura, Color("a24bff"), w * (0.085 + 0.02 * sin(_time * 2.2)), 0.6)
		aura.paint(self)
	_still.paint(self)
	if _edge == null:
		_edge = PolyBrush.new()
		_edge.color_loop(_fine_line(maxf(4.0, w * 0.06)), maxf(2.0, w * 0.026), false)
	if _lights == null:
		_lights = PolyBrush.strip(func(at: float) -> Color:
			return COLORS[2].darkened(0.12).lerp(Color(1.0, 0.93, 1.0), pow(absf(cos(PI * at)), 14.0)))
	if alive:
		_edge.paint(self, _lights, -_time * 0.16)
	else:
		_edge.paint(self, _dead_strip())
	var top := PolyBrush.new()
	_add_gem(top, _outline[0] + Vector2(0, w * 0.062), w * 0.042, Color("d65bff") if alive else DEAD)
	_add_focus(top)
	top.paint(self)


## A borda sem vida da carta trancada.
static func _dead_strip() -> Texture2D:
	if _dead == null:
		_dead = PolyBrush.strip(func(_at: float) -> Color: return DEAD.darkened(0.12), 4)
	return _dead


## Aura colada no contorno.
func _add_aura(b: PolyBrush, tint: Color, reach: float, strength: float) -> void:
	var middle: Vector2 = size * 0.5
	var n: int = _outline.size()
	for i: int in n:
		var p: Vector2 = _outline[i]
		var q: Vector2 = _outline[(i + 1) % n]
		b.poly(
			PackedVector2Array([p, q, q + (q - middle).normalized() * reach, p + (p - middle).normalized() * reach]),
			PackedColorArray([Color(tint, strength), Color(tint, strength), Color(tint, 0.0), Color(tint, 0.0)]))


func _draw_front() -> void:
	if not alive or _outline.is_empty() or rarity == CardData.Rarity.COMMON:
		return
	var b := PolyBrush.new()
	if rarity == CardData.Rarity.RARE:
		_add_sweep(b, Color(0.85, 0.93, 1.0), 0.12, 0.3)
		b.paint(_front)
		return
	_add_sweep(b, Color(0.95, 0.85, 1.0), 0.16, 0.4)
	# Faíscas que sobem pelos lados e somem
	for i: int in 4:
		var t: float = fposmod(_time * 0.35 + i * 0.27, 1.0)
		var x: float = [0.03, 0.96, 0.07, 0.99][i] + 0.02 * sin(_time * 2.0 + i * 2.0)
		var r: float = size.x * 0.026 * sin(t * PI)
		if r > 0.4:
			b.disc(Vector2(x * size.x, lerpf(size.y * 0.95, size.y * 0.1, t)), r, Color(0.93, 0.75, 1.0, 0.9))
	b.paint(_front)


## Reflexo: uma faixa inclinada, cortada no contorno da carta. `wide` é parte da largura dela.
func _add_sweep(b: PolyBrush, tint: Color, wide: float, strength: float) -> void:
	var t: float = _sweep_at()
	if t >= 1.0:
		return
	wide *= size.x
	var lean: float = size.y * 0.35
	var x: float = lerpf(-wide - lean, size.x + wide + lean, t)
	for side: float in [-1.0, 1.0]:
		var band := PackedVector2Array([
			Vector2(x + lean, -size.y * 0.2), Vector2(x + lean + wide * side, -size.y * 0.2),
			Vector2(x - lean + wide * side, size.y * 1.2), Vector2(x - lean, size.y * 1.2)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(_outline, band):
			var order: PackedInt32Array = Geometry2D.triangulate_polygon(piece)
			if order.is_empty():
				continue
			var colors := PackedColorArray()
			for p: Vector2 in piece:
				var center: float = x + lean * (1.0 - 2.0 * (p.y + size.y * 0.2) / (size.y * 1.4))
				colors.append(Color(tint, strength * clampf(1.0 - absf(p.x - center) / wide, 0.0, 1.0)))
			b.poly(piece, colors, order)
