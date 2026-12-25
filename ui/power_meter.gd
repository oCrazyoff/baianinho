class_name PowerMeter
extends Button
## O seu poder na partida: o escudo com o desenho e o anel que enche, o nome e quanto falta. Cheio e na
## sua vez, vira um botão aceso, com raios, e uma seta aponta para ele até ser usado: um clique (ou
## Q) usa o poder. Só mostra e emite `pressed`; `filled` avisa que ele acabou de encher.

signal filled(id: String)

const SIZE := Vector2(278, 112)
const FILL_FROM := Color("7c3aed")
const FILL_TO := Color("f472b6")
const EMBLEM: float = 104.0
const PLATE_X: float = 54.0
const TEXT_X: float = 118.0

var _id: String = ""
var _charge: float = 0.0 # 0 a 1
var _shown: float = 0.0 # a barra enche deslizando
var _ready_now: bool = false
var _time: float = 0.0
var _pop: float = 0.0 # acabou de encher: dá um pulo e brilha
var _told: Dictionary = {} # de quem já foi contado que encheu (dois no mesmo aparelho)
var _emblem: PowerEmblem
var _tag: PanelContainer # quanto falta (ou USAR), em cima do escudo, quando só ele aparece
var _tag_label: Label
var compact: bool = false: ## só o escudo, sem a barra ao lado
	set(v):
		if v != compact:
			compact = v
			_tag.visible = v
			queue_redraw()
var balloon: PowerBalloon ## o que ele faz, ao passar o mouse
var _touch: bool = DisplayServer.is_touchscreen_available()


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * Vector2(0.2, 0.5) # cresce para a direita: não sai da tela
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	for s: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_emblem = PowerEmblem.new(EMBLEM)
	_emblem.position = Vector2(0, (SIZE.y - EMBLEM) * 0.5)
	add_child(_emblem)
	_tag = PanelContainer.new()
	_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tag.visible = false
	add_child(_tag)
	_tag_label = UiKit.label("", UiKit.SMALL)
	_tag_label.add_theme_font_override("font", UiKit.font(700))
	_tag.add_child(_tag_label)
	balloon = PowerBalloon.new()
	add_child(balloon)


## `why` diz por que não dá para usar agora ("" = pode). `who` é o dono da barra.
func set_power(id: String, charge: int, why: String, who: int = 0) -> void:
	visible = id != ""
	if id == "":
		return
	if id != _id:
		_id = id
		_shown = charge / 100.0
		_emblem.set_power(id)
	_charge = charge / 100.0
	_ready_now = why == ""
	_emblem.lit = _charge >= 1.0
	_emblem.hush = 1.0 if _ready_now else 0.45
	_emblem.set_dimmed(_charge < 1.0)
	if _charge < 1.0:
		_told.erase(who)
	elif not _told.has(who):
		_told[who] = true
		_pop = 1.0
		filled.emit(id)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _ready_now else Control.CURSOR_ARROW
	balloon.set_power(CardLibrary.get_card(id), why)


func _has_point(p: Vector2) -> bool:
	return Rect2(Vector2.ZERO, Vector2(EMBLEM if compact else SIZE.x, SIZE.y)).has_point(p)


func _refresh_tag() -> void:
	var text: String = ("USAR" if _touch else "USAR (Q)") if _ready_now else "PRONTO!" if _charge >= 1.0 else "%d%%" % roundi(_charge * 100.0)
	if text != _tag_label.text:
		_tag_label.text = text
		_tag_label.add_theme_color_override("font_color", Color.WHITE)
		var sb := UiKit.flat(UiKit.ORANGE if _ready_now else UiKit.PANEL_DARK, 9)
		sb.content_margin_left = 8
		sb.content_margin_right = 8
		_tag.add_theme_stylebox_override("panel", sb)
		_tag.reset_size()
	_tag.position = Vector2((EMBLEM - _tag.size.x) * 0.5, SIZE.y - _tag.size.y)


func is_ready_now() -> bool:
	return _ready_now


## O meio do escudo, na tela.
func spot() -> Vector2:
	return _emblem.get_global_rect().get_center()


## O poder chegou voando no botão: ele dá um pulo.
func bump() -> void:
	_pop = 1.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_shown = lerpf(_shown, _charge, 1.0 - exp(-delta * 5.0))
	_emblem.level = _shown if _charge < 1.0 else 1.0
	_pop = move_toward(_pop, 0.0, delta * 1.8)
	scale = Vector2.ONE * (1.0 + 0.16 * sin(_pop * PI))
	_emblem.scale = Vector2.ONE * (1.04 + 0.05 * sin(_time * 5.0) if _ready_now else 1.0)
	balloon.follow(is_hovered() and UiKit.has_mouse(), Rect2(Vector2(0, 4), SIZE - Vector2(0, 8)), delta)
	if compact:
		_refresh_tag()
		return
	queue_redraw()


func _draw() -> void:
	if _id == "" or compact:
		return
	var full: bool = _charge >= 1.0
	var look: Array[Color] = PowerEmblem.colors(_id)
	var f: Font = UiKit.font(700)
	var plate := Rect2(PLATE_X, 10, SIZE.x - PLATE_X, SIZE.y - 20)
	var frame := UiKit.flat(look[1].darkened(0.62) if full else UiKit.PANEL_DARK, 14)
	frame.border_color = UiKit.YELLOW if _ready_now else look[0] if full else UiKit.EDGE
	frame.set_border_width_all(4 if _ready_now else 3 if full else 2)
	if _ready_now:
		frame.shadow_color = Color(look[0], 0.35 + 0.2 * sin(_time * 5.0))
		frame.shadow_size = 14
	draw_style_box(frame, plate)
	if _pop > 0.0:
		draw_style_box(UiKit.flat(Color(look[0], _pop * 0.5), 20), plate.grow(16.0 * (1.0 - _pop)))
	var w: float = SIZE.x - TEXT_X - 14.0
	draw_string(f, Vector2(TEXT_X, 32), "SEU PODER", HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.CAPTION, look[0].lightened(0.35))
	var title: String = CardLibrary.get_card(_id).title
	var fit: int = UiKit.H3
	while fit > 13 and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fit).x > w:
		fit -= 1
	draw_string(f, Vector2(TEXT_X, 53), title, HORIZONTAL_ALIGNMENT_LEFT, w, fit, Color.WHITE)
	var bar := Rect2(TEXT_X, 63, w, 28)
	if _ready_now:
		var glow: float = 0.5 + 0.5 * sin(_time * 5.0)
		draw_style_box(UiKit.flat(UiKit.ORANGE.lightened(0.25 * glow), 10), bar)
		_centered(f, "USAR" if _touch else "USAR  (Q)", bar, UiKit.BODY, Color.WHITE, true, UiKit.ON_ORANGE)
		_draw_arrow(plate)
		return
	draw_style_box(UiKit.flat(UiKit.FIELD, 10), bar)
	var fill: float = (w - 6.0) * (_shown if not full else 1.0)
	if fill > 8.0:
		draw_style_box(UiKit.flat(look[1].lerp(look[0], _shown * 0.6).darkened(0.15), 8), Rect2(bar.position + Vector2(3, 3), Vector2(fill, bar.size.y - 6.0)))
	_centered(f, "PRONTO!" if full else "%d%%" % roundi(_charge * 100.0), bar, UiKit.BODY, Color.WHITE, true)


func _centered(f: Font, text: String, area: Rect2, height: int, color: Color, outlined: bool, around: Color = UiKit.OUTLINE) -> void:
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	var at := Vector2(area.position.x + (area.size.x - tw) * 0.5, area.get_center().y + height * 0.36)
	if outlined:
		draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, 5, around)
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color)


## Seta que vai e volta ao lado, apontando para o botão.
func _draw_arrow(plate: Rect2) -> void:
	var tip := Vector2(plate.end.x + 12.0 + 8.0 * absf(sin(_time * 4.0)), plate.get_center().y)
	var shape := PackedVector2Array([tip, tip + Vector2(26, -22), tip + Vector2(26, -9), tip + Vector2(48, -9), tip + Vector2(48, 9), tip + Vector2(26, 9), tip + Vector2(26, 22)])
	draw_colored_polygon(shape, UiKit.YELLOW)
	shape.append(shape[0])
	draw_polyline(shape, UiKit.OUTLINE, 3.0, true)
