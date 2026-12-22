class_name PocketPicker
extends Control
## Escolher uma caçapa na mesa vista de cima (carta Caçapa Fechada): um alvo grande em
## cima de cada caçapa. Clique, toque ou teclas 1 a 6. Só mostra e emite sinais.

signal chosen(pocket: int)
signal cancelled

const TARGET: float = 92.0

var _targets: Array[_Target] = []
var _sub: Label
var _art: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	for i: int in SimTable.pockets().size():
		var t := _Target.new(i + 1)
		t.pressed.connect(_choose.bind(i))
		add_child(t)
		_targets.append(t)
	var top := UiKit.panel(UiKit.PANEL, 16, 12)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 14
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(54, 54)
	row.add_child(_art)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	texts.add_child(UiKit.label("Escolha a caçapa para fechar", 24, UiKit.YELLOW))
	_sub = UiKit.label("", 16, UiKit.SOFT)
	texts.add_child(_sub)
	var back := UiKit.paint(UiKit.button("Cancelar", func() -> void: cancelled.emit(), Vector2(190, 54)), UiKit.GRAY)
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.grow_horizontal = Control.GROW_DIRECTION_BOTH
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.offset_top = -14
	back.offset_bottom = -14
	add_child(back)


func open(card_id: String, victim: String) -> void:
	UiKit.clear(_art)
	var picture: Control = CardView.art_view(card_id, 54)
	_art.add_child(picture)
	picture.size = Vector2(54, 54)
	_sub.text = "Vale na próxima tacada de %s" % victim
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25).set_delay(0.15)


func close() -> void:
	visible = false


## Onde cada caçapa está na tela agora (a câmera pode estar andando).
func set_points(points: PackedVector2Array) -> void:
	for i: int in mini(points.size(), _targets.size()):
		_targets[i].position = points[i] - Vector2(TARGET, TARGET) * 0.5


func _choose(i: int) -> void:
	if visible:
		chosen.emit(i)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var key: int = (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_6:
		get_viewport().set_input_as_handled()
		_choose(key - KEY_1)


## Alvo redondo: anel pulsando e o número da tecla; com o mouse em cima, a caçapa "fecha".
class _Target extends Button:
	var _number: int
	var _time: float = 0.0

	func _init(number: int) -> void:
		_number = number
		size = Vector2(TARGET, TARGET)
		custom_minimum_size = size
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())

	func _has_point(p: Vector2) -> bool:
		return p.distance_to(size * 0.5) <= TARGET * 0.5

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var hot: bool = is_hovered() or has_focus()
		var r: float = 32.0 + (0.0 if hot else sin(_time * 4.0) * 2.5)
		draw_circle(c, r, Color(CardView.ATTACK, 0.85 if hot else 0.28), true, -1.0, true)
		draw_arc(c, r, 0, TAU, 40, UiKit.OUTLINE, 9.0, true)
		draw_arc(c, r, 0, TAU, 40, Color.WHITE if hot else UiKit.ORANGE, 5.0, true)
		if hot:
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(-11 * s, -11), c + Vector2(11 * s, 11), Color.WHITE, 7.0, true)
		var tag: Vector2 = c + Vector2(26, -26)
		draw_circle(tag, 12, UiKit.OUTLINE, true, -1.0, true)
		var font: Font = UiKit.text_font(700)
		var w: float = font.get_string_size(str(_number), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, tag + Vector2(-w * 0.5, 5.5), str(_number), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
