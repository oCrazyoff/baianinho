class_name PowerStrip
extends Control
## A barra de poder de um jogador no placar: o desenho do poder que ele escolheu e a barra grossa,
## nas cores dele, com quanto falta. Cheia, fica dourada, escreve "PRONTO!" e pulsa.
## Enche da esquerda para a direita dos dois lados. O seu poder, para usar, é o `PowerMeter`.
## Só redesenha enquanto a barra anda: placar que se redesenha a cada quadro pesa na Web.

const TRACK := Color("0f0e18")

var _icon: float
var _id: String = ""
var _charge: float = 0.0 # 0 a 1
var _shown: float = 0.0
var _art: Control
var _glow: Panel # só ele pisca, pela transparência
var _time: float = 0.0


## `icon`: lado do disco com o desenho. A largura é a que sobrar.
func _init(icon: float) -> void:
	_icon = icon
	custom_minimum_size = Vector2(icon * 3.0, icon)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = Panel.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.show_behind_parent = true
	_glow.visible = false
	var sb := UiKit.flat(Color(UiKit.YELLOW, 0.55), 12)
	sb.shadow_color = Color(UiKit.YELLOW, 0.45)
	sb.shadow_size = 7
	_glow.add_theme_stylebox_override("panel", sb)
	add_child(_glow)
	resized.connect(_place)


func _place() -> void:
	_glow.position = _bar().position - Vector2(1, 1)
	_glow.size = _bar().size + Vector2(2, 2)


## "" = sem poder nesta partida. `charge` de 0 a 100.
func set_power(id: String, charge: int) -> void:
	visible = id != ""
	if id == "":
		_id = ""
		return
	if id != _id:
		_id = id
		_shown = charge / 100.0
		if _art != null:
			_art.queue_free()
		_art = CardView.art_view(id, _icon - 6.0)
		_art.position = Vector2(3, 3)
		add_child(_art)
		_art.size = Vector2.ONE * (_icon - 6.0)
	_charge = charge / 100.0
	_glow.visible = _charge >= 1.0
	queue_redraw()


func _process(delta: float) -> void:
	if _id == "" or not is_visible_in_tree():
		return
	if _glow.visible:
		_time += delta
		_glow.modulate.a = 0.55 + 0.45 * sin(_time * 5.0)
	if _shown != _charge:
		_shown = lerpf(_shown, _charge, 1.0 - exp(-delta * 5.0))
		if absf(_shown - _charge) < 0.004:
			_shown = _charge
		queue_redraw()


## A barra sai de trás do desenho.
func _bar() -> Rect2:
	var h: float = roundf(_icon * 0.76)
	return Rect2(_icon * 0.5, (size.y - h) * 0.5, size.x - _icon * 0.5, h)


func _draw() -> void:
	if _id == "":
		return
	var full: bool = _charge >= 1.0
	var look: Array[Color] = PowerEmblem.colors(_id)
	var tint: Color = look[0] if look[0].s >= look[1].s else look[1] # a mais viva das duas
	var bar: Rect2 = _bar()
	var round: int = int(bar.size.y * 0.5)
	var track := UiKit.flat(TRACK, round)
	track.border_color = UiKit.YELLOW if full else Color(1, 1, 1, 0.22)
	track.set_border_width_all(2)
	draw_style_box(track, bar)
	var inside: Rect2 = bar.grow(-3.0)
	var start: float = _icon * 0.5 # o que fica atrás do desenho não conta
	if full:
		draw_style_box(UiKit.flat(UiKit.ORANGE.lightened(0.12), round - 3), inside)
	elif _shown > 0.0:
		var fill := Rect2(inside.position, Vector2(start + (inside.size.x - start) * _shown, inside.size.y))
		draw_style_box(UiKit.flat(tint.darkened(0.12), round - 3), fill)
		draw_style_box(UiKit.flat(Color(1, 1, 1, 0.22), 2), Rect2(fill.position + Vector2(round, 1), Vector2(maxf(fill.size.x - round * 2.0, 0.0), 3)))
	var text: String = "PRONTO!" if full else "%d%%" % roundi(_charge * 100.0)
	var f: Font = UiKit.text_font(800)
	var fs: int = int(bar.size.y * 0.72)
	var room: Rect2 = Rect2(_icon, bar.position.y, size.x - _icon, bar.size.y)
	var at := Vector2(room.get_center().x - f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * 0.5, room.get_center().y + fs * 0.36)
	if full:
		draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("2a1500"))
	else:
		draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, UiKit.OUTLINE)
		draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	var disc := UiKit.flat(look[1].darkened(0.7) if look[1].s > 0.2 else look[0].darkened(0.7), int(_icon * 0.5))
	disc.border_color = UiKit.YELLOW if full else tint
	disc.set_border_width_all(2)
	draw_style_box(disc, Rect2(0, (size.y - _icon) * 0.5, _icon, _icon))
