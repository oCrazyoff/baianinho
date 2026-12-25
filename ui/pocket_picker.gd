class_name PocketPicker
extends TablePicker
## Escolher uma caçapa na mesa vista de cima (Caçapa Fechada, Caçapa Gigante): um alvo grande
## em cima de cada uma. Serve também para escolher um dos 4 lados da mesa (Mesa Torta). Clique, toque ou teclas.

signal chosen(pocket: int)

const TARGET: float = 92.0

var _targets: Array[_Target] = []


func _ready() -> void:
	for i: int in SimTable.pockets().size():
		var t := _Target.new(i + 1)
		t.pressed.connect(_choose.bind(i))
		add_child(t)
		_targets.append(t)
	super()


## Com `closes`, a caçapa escolhida vai fechar para `who`; sem, ela ajuda quem escolhe.
func open(card_id: String, closes: bool, who: String) -> void:
	for t: _Target in _targets:
		t.closes = closes
		t.arrow = Vector2.ZERO
		t.visible = true
	_open(card_id, "Escolha a caçapa para fechar" if closes else "Escolha a caçapa",
		"Vale na próxima tacada de %s" % who if closes else CardLibrary.get_card(card_id).description)


## Escolher um lado da mesa: 4 alvos, cada um com a seta para onde ela inclina (a ordem é a de `SimTable.side_dir`).
func open_sides(card_id: String) -> void:
	for i: int in _targets.size():
		_targets[i].closes = false
		_targets[i].arrow = SimTable.side_dir(i) if i < 4 else Vector2.ZERO
		_targets[i].visible = i < 4
	_open(card_id, "Escolha o lado", CardLibrary.get_card(card_id).description)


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
		if _targets[key - KEY_1].visible:
			_choose(key - KEY_1)


## Alvo redondo: anel pulsando e o número da tecla; com o mouse em cima, acende (ou "fecha").
class _Target extends Button:
	var closes: bool = true
	var arrow: Vector2 = Vector2.ZERO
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
		draw_circle(c, r, Color(CardView.ATTACK if closes else CardView.HELP, 0.85 if hot else 0.28), true, -1.0, true)
		draw_arc(c, r, 0, TAU, 40, UiKit.OUTLINE, 9.0, true)
		draw_arc(c, r, 0, TAU, 40, Color.WHITE if hot else UiKit.ORANGE, 5.0, true)
		if hot and closes:
			for s: float in [-1.0, 1.0]:
				draw_line(c + Vector2(-11 * s, -11), c + Vector2(11 * s, 11), Color.WHITE, 7.0, true)
		if arrow != Vector2.ZERO:
			var tip: Vector2 = c + arrow * (17.0 if hot else 14.0 + sin(_time * 4.0) * 3.0)
			var wing: Vector2 = arrow.orthogonal() * 12.0
			for look: Array in [[UiKit.OUTLINE, 13.0], [Color.WHITE, 7.0]]:
				draw_line(c - arrow * 15.0, tip, look[0], look[1], true)
				draw_polyline(PackedVector2Array([tip - arrow * 12.0 + wing, tip, tip - arrow * 12.0 - wing]), look[0], look[1], true)
		var tag: Vector2 = c + Vector2(26, -26)
		draw_circle(tag, 12, UiKit.OUTLINE, true, -1.0, true)
		var font: Font = UiKit.font(700)
		var w: float = font.get_string_size(str(_number), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL).x
		draw_string(font, tag + Vector2(-w * 0.5, 5.5), str(_number), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SMALL, Color.WHITE)
