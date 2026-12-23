class_name CardFlights
extends Control
## Animações curtas de carta por cima da tela: a mão que rouba, a carta jogada em alguém, o giz
## levado, o poder que sai da barra e a carta ganha na caçapa. Tudo em 2D, some sozinho, não segura
## o clique e não atrasa a partida. Os pontos são da tela; quem sabe onde cada um está é o `main.gd`.

## A mão do desenho da Mão Leve, recortada: o braço vem da esquerda.
const HAND: Texture2D = preload("res://assets/ui/steal_hand.png")
const HAND_SIZE := Vector2(172.0, 122.0)
const HAND_GRAB := Vector2(136.0, 88.0) # entre o polegar e o indicador
const CARD: float = 104.0
const STAGGER: float = 0.22 # de uma carta para a outra


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE


func clear() -> void:
	UiKit.clear(self)


## A mão do ladrão vem de `thief`, agarra a carta em `spot` e volta com ela.
func steal(id: String, spot: Vector2, thief: Vector2, delay: float = 0.0) -> void:
	var root := _node(spot)
	var card := _card(id, CARD)
	root.add_child(card)
	card.scale = Vector2.ONE * 0.9
	var side: float = 1.0 if thief.x <= spot.x else -1.0 # o braço vem do lado do ladrão
	var hand := Control.new()
	hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.scale.x = side
	var picture := TextureRect.new()
	picture.texture = HAND
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.size = HAND_SIZE
	picture.position = -HAND_GRAB
	hand.add_child(picture)
	root.add_child(hand)
	var grip := Vector2(-28.0 * side, -34.0)
	hand.position = thief - spot
	hand.modulate.a = 0.0
	var tw := root.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(hand, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(hand, "position", grip, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for angle: float in [-9.0, 8.0, -5.0, 0.0]: # a carta tenta ficar
		tw.tween_property(root, "rotation", deg_to_rad(angle), 0.05)
	tw.tween_property(root, "position", thief, 0.46).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(root, "scale", Vector2.ONE * 0.45, 0.46).set_ease(Tween.EASE_IN)
	tw.tween_property(root, "modulate:a", 0.0, 0.1)
	tw.tween_callback(root.queue_free)


## Uma carta de atrapalhar voa de quem jogou até quem levou e estoura nele.
func attack(id: String, from: Vector2, to: Vector2, delay: float = 0.0) -> void:
	var root := _node(from)
	root.add_child(_card(id, CARD))
	root.modulate.a = 0.0
	var tw := root.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(root, "modulate:a", 1.0, 0.06)
	tw.tween_property(root, "position", to, 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(root, "scale", Vector2.ONE * 0.5, 0.38)
	tw.parallel().tween_property(root, "rotation", TAU * (1.0 if to.x > from.x else -1.0), 0.38)
	tw.tween_callback(_burst.bind(to, UiKit.ERROR))
	tw.tween_callback(root.queue_free)


## Cubos de giz indo de um para o outro (Imposto do Giz).
func chalk(count: int, from: Vector2, to: Vector2, delay: float = 0.0) -> void:
	for i: int in count:
		var root := _node(from + Vector2((i - (count - 1) * 0.5) * 34.0, 0))
		var cube := ChalkIcon.new(36.0)
		cube.position = Vector2(-18, -18)
		root.add_child(cube)
		_travel(root, to, delay + i * 0.1, 0.5)


## O poder sai da barra de quem usou e entra na mesa (ou em quem ele pega).
func power(id: String, from: Vector2, to: Vector2) -> void:
	for i: int in 7:
		var root := _node(from)
		var orb := _Orb.new(14.0 - i)
		root.add_child(orb)
		_travel(root, to, i * 0.035, 0.42)
	var emblem := _node(to)
	var art: Control = CardView.art_view(id, 170.0)
	art.size = Vector2(170, 170)
	art.position = Vector2(-85, -85)
	emblem.add_child(art)
	emblem.scale = Vector2.ONE * 0.2
	emblem.modulate.a = 0.0
	var tw := emblem.create_tween()
	tw.tween_interval(0.42)
	tw.tween_callback(_burst.bind(to, PowerMeter.FILL_TO))
	tw.tween_property(emblem, "modulate:a", 0.95, 0.08)
	tw.parallel().tween_property(emblem, "scale", Vector2.ONE, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(emblem, "scale", Vector2.ONE * 1.7, 0.3).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(emblem, "modulate:a", 0.0, 0.3)
	tw.tween_callback(emblem.queue_free)


## Cartas ganhas: saem da caçapa viradas para baixo e vão para quem encaçapou.
func gain(count: int, from: Vector2, to: Vector2) -> void:
	for i: int in count:
		var root := _node(from)
		root.add_child(_Back.new())
		root.scale = Vector2.ONE * 0.3
		root.create_tween().tween_property(root, "scale", Vector2.ONE, 0.3).set_delay(i * STAGGER)
		_travel(root, to, i * STAGGER, 0.6)


func _node(at: Vector2) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.position = at
	add_child(c)
	return c


func _card(id: String, width: float) -> CardView:
	var v := CardView.new(id, width, false)
	v.focus_mode = Control.FOCUS_NONE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.pivot_offset = v.custom_minimum_size * 0.5
	v.position = -v.pivot_offset
	return v


## Voa em curva até `to` e estoura lá.
func _travel(root: Control, to: Vector2, delay: float, time: float) -> void:
	var from: Vector2 = root.position
	var top: Vector2 = (from + to) * 0.5 - Vector2(0, 40.0 + from.distance_to(to) * 0.18)
	root.visible = delay <= 0.0
	var tw := root.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(root.show)
	tw.tween_method(func(k: float) -> void: root.position = from.lerp(top, k).lerp(top.lerp(to, k), k), 0.0, 1.0, time) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_property(root, "modulate:a", 0.0, 0.1)
	tw.tween_callback(root.queue_free)


func _burst(at: Vector2, color: Color) -> void:
	var ring := _Ring.new(color)
	ring.position = at
	add_child(ring)


## Anel com riscos que abre e some.
class _Ring extends Control:
	const LIFE: float = 0.38
	var _color: Color
	var _age: float = 0.0

	func _init(color: Color) -> void:
		_color = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = clampf(_age / LIFE, 0.0, 1.0)
		var r: float = 24.0 + 66.0 * (1.0 - (1.0 - k) * (1.0 - k))
		var c := Color(_color.lightened(0.25), 1.0 - k)
		draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 9.0 * (1.0 - k) + 1.0, true)
		for i: int in 8:
			var d: Vector2 = Vector2.from_angle(TAU * i / 8.0 + 0.3)
			draw_line(d * (r + 8.0), d * (r + 8.0 + 22.0 * (1.0 - k)), c, 5.0 * (1.0 - k) + 1.0, true)


class _Orb extends Control:
	var _r: float

	func _init(r: float) -> void:
		_r = r
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(Vector2.ZERO, _r * 1.8, Color(PowerMeter.FILL_TO, 0.25), true, -1.0, true)
		draw_circle(Vector2.ZERO, _r, PowerMeter.FILL_TO.lightened(0.35), true, -1.0, true)


## Carta virada para baixo.
class _Back extends Control:
	const AREA := Rect2(-30, -39, 60, 78)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var sb := UiKit.flat(UiKit.PURPLE.darkened(0.25), 9)
		sb.border_color = UiKit.YELLOW
		sb.set_border_width_all(3)
		draw_style_box(sb, AREA)
		draw_circle(Vector2.ZERO, 17.0, Color("12101c"), true, -1.0, true)
		draw_circle(Vector2.ZERO, 8.5, Color.WHITE, true, -1.0, true)
		draw_string(UiKit.font(800), Vector2(-4.5, 5), "8", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("12101c"))
