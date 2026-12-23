class_name PowerMeter
extends Button
## Barra de poder na partida: o desenho do poder, o nome e quanto falta para encher. Cheia e
## na sua vez, ela pulsa e um clique (ou Q) usa o poder. Só mostra e emite `pressed`.

const SIZE := Vector2(250, 74)
const FILL_FROM := Color("7c3aed")
const FILL_TO := Color("f472b6")

var _id: String = ""
var _charge: float = 0.0 # 0 a 1
var _shown: float = 0.0 # a barra enche deslizando
var _ready_now: bool = false
var _time: float = 0.0
var _pop: float = 0.0 # acabou de encher: dá um pulo e brilha
var _art: Control


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	pivot_offset = SIZE * 0.5
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	for s: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(s, StyleBoxEmpty.new())
	_art = Control.new()
	_art.position = Vector2(8, 8)
	_art.size = Vector2(58, 58)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)


## `why` diz por que não dá para usar agora ("" = pode).
func set_power(id: String, charge: int, why: String) -> void:
	visible = id != ""
	if id == "":
		return
	if id != _id:
		_id = id
		_shown = charge / 100.0
		UiKit.clear(_art)
		var picture: Control = CardView.art_view(id, 58)
		_art.add_child(picture)
		picture.size = _art.size
	if charge >= 100 and _charge < 1.0 and _id != "":
		_pop = 1.0
	_charge = charge / 100.0
	_ready_now = why == ""
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _ready_now else Control.CURSOR_ARROW
	var card: CardData = CardLibrary.get_card(id)
	tooltip_text = "%s: %s%s" % [card.title, card.description, "" if _ready_now else "\n" + why]


func is_ready_now() -> bool:
	return _ready_now


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_shown = lerpf(_shown, _charge, 1.0 - exp(-delta * 5.0))
	_pop = move_toward(_pop, 0.0, delta * 1.8)
	scale = Vector2.ONE * (1.0 + 0.16 * sin(_pop * PI) + (sin(_time * 5.0) * 0.02 + 0.02 if _ready_now else 0.0))
	queue_redraw()


func _draw() -> void:
	var full: bool = _charge >= 1.0
	var frame := UiKit.flat(UiKit.PANEL_DARK if not _ready_now else Color("4c1d95"), 16)
	frame.border_color = UiKit.YELLOW if _ready_now else FILL_TO if full else Color(1, 1, 1, 0.12)
	frame.set_border_width_all(3 if full else 2)
	draw_style_box(frame, Rect2(Vector2.ZERO, SIZE))
	if _pop > 0.0:
		draw_style_box(UiKit.flat(Color(FILL_TO, _pop * 0.5), 16), Rect2(Vector2.ZERO, SIZE).grow(10.0 * (1.0 - _pop)))
	var x: float = 74.0
	var w: float = SIZE.x - x - 12.0
	var f: Font = UiKit.font(700)
	draw_string(f, Vector2(x, 28), CardLibrary.get_card(_id).title if _id != "" else "", HORIZONTAL_ALIGNMENT_LEFT, w, 16, Color.WHITE)
	var bar := Rect2(x, 40, w, 20)
	draw_style_box(UiKit.flat(Color("12121c"), 10), bar)
	var fill: float = maxf((w - 4.0) * _shown, 0.0)
	if fill > 8.0:
		var glow: float = (0.5 + 0.5 * sin(_time * 6.0)) * 0.35 if full else 0.0
		draw_style_box(UiKit.flat(FILL_FROM.lerp(FILL_TO, _shown).lightened(glow), 8), Rect2(x + 2, 42, fill, 16))
	var text: String = "USAR PODER!" if _ready_now else "CHEIO" if full else "%d%%" % roundi(_charge * 100.0)
	var tw: float = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var at := Vector2(x + (w - tw) * 0.5, 55)
	draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, UiKit.OUTLINE)
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
