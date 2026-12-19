class_name Hud
extends CanvasLayer
## Interface: menu inicial, placar da vez, barra de força, mensagens e fim de jogo.
## Só mostra coisas e emite sinais; não conhece as regras.

signal start_requested(mode: String, difficulty: int)
signal menu_requested

const FONT_SIZE: int = 22

var _turn_label: Label
var _groups_label: Label
var _message_label: Label
var _power_bar: ProgressBar
var _menu: Control
var _game_over: Control
var _game_over_label: Label
var _help_label: Label
var _difficulty: int = 1
var _difficulty_buttons: Array[Button] = []


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	# Topo: de quem é a vez e grupos
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = 12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	_turn_label = _label("", 28)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_turn_label)
	_groups_label = _label("", 18)
	_groups_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_groups_label)

	# Mensagem no centro-baixo
	_message_label = _label("", 26)
	_message_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_label.offset_top = -110
	_message_label.offset_bottom = -70
	root.add_child(_message_label)

	# Ajuda dos controles
	_help_label = _label("Mire com o mouse/dedo • Clique e ARRASTE PARA TRÁS para dar força • Solte para tacar • Botão direito/Esc cancela", 16)
	_help_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_help_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_help_label.offset_top = -40
	_help_label.offset_bottom = -12
	root.add_child(_help_label)

	# Barra de força (lado esquerdo, vertical)
	_power_bar = ProgressBar.new()
	_power_bar.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	_power_bar.show_percentage = false
	_power_bar.max_value = 1.0
	_power_bar.step = 0.0
	_power_bar.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_power_bar.offset_left = 24
	_power_bar.offset_right = 54
	_power_bar.offset_top = -160
	_power_bar.offset_bottom = 160
	_power_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(1.0, 0.6, 0.15)
	fill.set_corner_radius_all(6)
	_power_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.45)
	bg.set_corner_radius_all(6)
	_power_bar.add_theme_stylebox_override("background", bg)
	root.add_child(_power_bar)

	_menu = _build_menu()
	root.add_child(_menu)
	_game_over = _build_game_over()
	root.add_child(_game_over)
	show_menu()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	# Botões com bom contraste (acessibilidade)
	var states: Dictionary = {
		"normal": Color(0.18, 0.26, 0.32),
		"hover": Color(0.25, 0.36, 0.44),
		"pressed": Color(0.95, 0.55, 0.12),
		"hover_pressed": Color(1.0, 0.62, 0.2),
		"focus": Color(0, 0, 0, 0),
	}
	for state_name: String in states:
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[state_name]
		sb.set_corner_radius_all(10)
		if state_name == "focus":
			sb.draw_center = false
			sb.border_color = Color(1, 1, 1, 0.8)
			sb.set_border_width_all(2)
		t.set_stylebox(state_name, "Button", sb)
	t.set_color("font_color", "Button", Color(0.95, 0.95, 0.95))
	t.set_color("font_pressed_color", "Button", Color(0.08, 0.08, 0.08))
	t.set_color("font_hover_pressed_color", "Button", Color(0.08, 0.08, 0.08))
	return t


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.1, 0.92)
	sb.set_corner_radius_all(16)
	sb.content_margin_left = 32
	sb.content_margin_right = 32
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", sb)
	return p


func _button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(360, 56)
	b.pressed.connect(cb)
	return b


func _build_menu() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title := _label("Baianinho", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := _label("Sinuca roguelike • protótipo v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"), 16)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	box.add_child(_label("Dificuldade dos bots:", 18))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	box.add_child(diff_row)
	for d: int in 3:
		var b := Button.new()
		b.text = BotPlayer.difficulty_name(d)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(114, 48)
		b.pressed.connect(_set_difficulty.bind(d))
		diff_row.add_child(b)
		_difficulty_buttons.append(b)
	_set_difficulty(_difficulty)

	box.add_child(_button("1v1 contra bot", func() -> void: start_requested.emit("vs_bot", _difficulty)))
	box.add_child(_button("2v2: você + bot vs 2 bots", func() -> void: start_requested.emit("2v2_bots", _difficulty)))
	box.add_child(_button("2 jogadores no mesmo aparelho", func() -> void: start_requested.emit("local_2p", _difficulty)))
	return center


func _set_difficulty(d: int) -> void:
	_difficulty = d
	for i: int in _difficulty_buttons.size():
		_difficulty_buttons[i].button_pressed = i == d


func _build_game_over() -> Control:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_game_over_label = _label("", 36)
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_label)
	box.add_child(_button("Voltar ao menu", func() -> void: menu_requested.emit()))
	return center


func show_menu() -> void:
	_menu.visible = true
	_game_over.visible = false
	_set_ingame_visible(false)


func show_game() -> void:
	_menu.visible = false
	_game_over.visible = false
	_set_ingame_visible(true)
	set_message("")


func show_game_over(text: String) -> void:
	_game_over_label.text = text
	_game_over.visible = true


func _set_ingame_visible(v: bool) -> void:
	_turn_label.visible = v
	_groups_label.visible = v
	_message_label.visible = v
	_power_bar.visible = v
	_help_label.visible = v


func set_turn(text: String) -> void:
	_turn_label.text = text


func set_groups(text: String) -> void:
	_groups_label.text = text


func set_message(text: String) -> void:
	_message_label.text = text


func set_power(p: float) -> void:
	_power_bar.value = p
