class_name PowerHero
extends Button
## O seu poder em destaque na tela do deck (pedido do dono: é a "ultimate", não mais uma carta): o
## escudo grande com raios e faíscas, o nome, o que ele faz e as cores dele no fundo. Um toque abre a
## janela para trocar.

const HEIGHT: float = 136.0
const EMBLEM: float = 92.0
const TEXT_X: float = 134.0
const RAYS: int = 16

var _id: String = ""
var _main := Color.WHITE
var _second := Color.WHITE
var _time: float = 0.0
var _since: float = 0.0
var _pop: float = 0.0 # trocou agora: o escudo pula
var _emblem: PowerEmblem
var _name: Label
var _about: Label


func _init(width: float) -> void:
	custom_minimum_size = Vector2(width, HEIGHT)
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_emblem = PowerEmblem.new(EMBLEM)
	_emblem.lit = true
	_emblem.position = Vector2(22, (HEIGHT - EMBLEM) * 0.5)
	add_child(_emblem)
	var w: float = width - TEXT_X - 14.0
	_name = UiKit.label("", UiKit.H2)
	_name.add_theme_font_override("font", UiKit.font(800))
	_name.position = Vector2(TEXT_X, 32)
	add_child(_name)
	_about = UiKit.text("", UiKit.SMALL, w)
	_about.add_theme_font_override("font", UiKit.font(600))
	_about.position = Vector2(TEXT_X, 66)
	_about.size = Vector2(w, 62)
	add_child(_about)


func set_power(id: String) -> void:
	if id == _id:
		return
	_pop = 1.0 if _id != "" else 0.0
	_id = id
	_main = PowerEmblem.colors(id)[0]
	_second = PowerEmblem.colors(id)[1]
	_emblem.set_power(id)
	var card: CardData = CardLibrary.get_card(id)
	_name.text = card.title
	_about.text = card.description


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_pop = move_toward(_pop, 0.0, delta * 1.8)
	_emblem.scale = Vector2.ONE * (1.0 + 0.03 * sin(_time * 3.0) + 0.22 * sin(_pop * PI) + (0.05 if is_hovered() else 0.0))
	_since += delta
	if _since >= PowerEmblem.FRAME:
		_since = fmod(_since, PowerEmblem.FRAME)
		queue_redraw()


func _draw() -> void:
	if _id == "":
		return
	var area := Rect2(Vector2.ZERO, size)
	var glow: float = 0.5 + 0.5 * sin(_time * 3.0)
	draw_style_box(UiKit.flat(_second.darkened(0.6), 18), area)
	# Luz que sai do escudo e some para a direita
	var mid: Vector2 = _emblem.position + Vector2.ONE * EMBLEM * 0.5
	var light := PolyBrush.new()
	for i: int in RAYS:
		var angle: float = TAU * i / RAYS + _time * 0.12
		light.poly(PackedVector2Array([mid, mid + Vector2.from_angle(angle - 0.1) * size.x, mid + Vector2.from_angle(angle + 0.1) * size.x]),
			PackedColorArray([Color(_main, 0.32), Color(_main, 0.0), Color(_main, 0.0)]))
	light.paint(self)
	var corners := UiKit.flat(Color.TRANSPARENT, 26) # os raios não vazam pelos cantos redondos
	corners.draw_center = false
	corners.border_color = Color(UiKit.PANEL_DARK, 1.0)
	corners.set_border_width_all(8)
	corners.set_expand_margin_all(8)
	draw_style_box(corners, area)
	var frame := UiKit.flat(Color.TRANSPARENT, 18)
	frame.draw_center = false
	frame.border_color = _main.lightened(0.15 + 0.35 * glow if not is_hovered() else 0.7)
	frame.set_border_width_all(4)
	draw_style_box(frame, area)
	draw_string(UiKit.font(800), Vector2(TEXT_X, 28), "SEU PODER", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, _main.lightened(0.55))
	var f: Font = UiKit.font(700)
	var w: float = f.get_string_size("Trocar", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x + 26.0
	var pill := Rect2(size.x - w - 12.0, 11.0, w, 30.0)
	draw_style_box(UiKit.flat(UiKit.ORANGE.lightened(0.2 if is_hovered() else 0.0), 15), pill)
	draw_string(f, pill.position + Vector2(13, 21), "Trocar", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, Color.WHITE)
