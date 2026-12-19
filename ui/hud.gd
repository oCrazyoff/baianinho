class_name Hud
extends CanvasLayer
## Interface no estilo da arte de referência (docs/concept/art_direction.png):
## lobby com menu lateral, modos de jogo, personalização e o HUD da partida.
## Só mostra coisas e emite sinais; não conhece as regras.

signal start_requested(mode: String, difficulty: int)
signal menu_requested
signal view_toggle_requested
signal power_drag(power: float)
signal power_release(power: float)
signal profile_changed
signal spin_changed(spin: Vector2)

const ORANGE := Color(0.98, 0.56, 0.12)
const YELLOW := Color(1.0, 0.74, 0.25)
const PANEL := Color(0.14, 0.12, 0.27, 0.94)
const PANEL_LIGHT := Color(0.2, 0.18, 0.36, 0.95)
const TEXT := Color(0.97, 0.95, 0.92)

var profile: PlayerProfile
var audio: GameAudio
var _settings: Control
var _view_button: IconButton

var _root: Control
var _lobby: Control
var _game: Control
var _modes: Control
var _custom: Control
var _game_over: Control
var _toast: Label
var _toast_tween: Tween

# Lobby
var _name_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _coins_label: Label
var _difficulty: int = 1
var _difficulty_buttons: Array[Button] = []
var _custom_portrait: Portrait
var _char_buttons: Array[Button] = []
var _color_buttons: Array[Button] = []

# Partida
var _portraits: Array[Portrait] = []
var _score_labels: Array[Label] = []
var _side_frames: Array[PanelContainer] = []
var _side_names: Array[Label] = []
var _timer_label: Label
var _turn_label: Label
var _groups_label: Label
var _message_label: Label
var _help_label: Label
var _power_bar: PowerBar
var _spin_picker: SpinPicker
var _spin_box: Control
var _game_over_label: Label


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_theme()
	add_child(_root)
	_lobby = _build_lobby()
	_root.add_child(_lobby)
	_game = _build_game()
	_root.add_child(_game)
	_modes = _build_modes()
	_root.add_child(_modes)
	_custom = _build_customize()
	_root.add_child(_custom)
	_game_over = _build_game_over()
	_root.add_child(_game_over)
	_settings = _build_settings()
	_root.add_child(_settings)
	_toast = _label("", 22)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.offset_top = 90
	_toast.modulate.a = 0.0
	_root.add_child(_toast)
	_hook_clicks(_root)


## Todo botão faz um "clique" ao ser apertado.
func _hook_clicks(node: Node) -> void:
	for c: Node in node.get_children():
		if c is BaseButton:
			(c as BaseButton).pressed.connect(func() -> void:
				if audio:
					audio.play("click", 0.6))
		_hook_clicks(c)


func _build_settings() -> Control:
	var dim := _overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(460, 0)
	panel.add_child(box)
	box.add_child(_title_chip("Configurações"))
	for item: Array in [["Música", "Music", "music_volume"], ["Efeitos sonoros", "SFX", "sfx_volume"]]:
		box.add_child(_label(item[0], 22, YELLOW))
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(420, 36)
		slider.value = float(profile.get(item[2])) if profile else 0.8
		var bus: String = item[1]
		var key: String = item[2]
		slider.value_changed.connect(func(v: float) -> void:
			if audio:
				audio.set_volume(bus, v)
				if bus == "SFX":
					audio.play("ball", 0.7)
			if profile:
				profile.set(key, v)
				profile.save())
		box.add_child(slider)
	var done := _primary(_button("Pronto", func() -> void: dim.visible = false, Vector2(180, 54)))
	done.add_theme_font_size_override("font_size", 24)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(done)
	return dim


func set_view_button_visible(v: bool) -> void:
	if _view_button:
		_view_button.visible = v


# --- tema e helpers -----------------------------------------------------------

func _make_theme() -> Theme:
	var t := Theme.new()
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	t.default_font = font
	t.default_font_size = 22
	var states: Dictionary = {
		"normal": PANEL_LIGHT,
		"hover": Color(0.28, 0.25, 0.48),
		"pressed": ORANGE,
		"hover_pressed": ORANGE.lightened(0.1),
		"disabled": Color(0.16, 0.14, 0.26, 0.8),
	}
	for state_name: String in states:
		var sb := _flat(states[state_name], 12)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		t.set_stylebox(state_name, "Button", sb)
	t.set_stylebox("focus", "Button", _border_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(0.1, 0.06, 0.02))
	t.set_color("font_hover_pressed_color", "Button", Color(0.1, 0.06, 0.02))
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.58, 0.7))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "LineEdit", _flat(Color(0.08, 0.06, 0.16), 10))
	return t


func _flat(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _border_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	return sb


func _label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel(color: Color = PANEL, radius: int = 18, margin: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _flat(color, radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Etiqueta amarela de título, como "Modos de Jogo" na arte.
func _title_chip(text: String) -> Control:
	var p := _panel(Color(0.1, 0.08, 0.2, 0.95), 12, 10)
	p.add_child(_label(text, 28, YELLOW))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p


func _button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	return b


func _primary(b: Button) -> Button:
	var sb := _flat(ORANGE, 12)
	sb.content_margin_left = 20
	sb.shadow_color = Color(0.6, 0.25, 0.0, 0.6)
	sb.shadow_offset = Vector2(0, 4)
	sb.shadow_size = 1
	b.add_theme_stylebox_override("normal", sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = ORANGE.lightened(0.12)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 30)
	return b


func toast(text: String) -> void:
	_toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast.modulate.a = 1.0
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


func _soon() -> void:
	toast("Em breve!")


# --- lobby --------------------------------------------------------------------

func _build_lobby() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var left := VBoxContainer.new()
	left.position = Vector2(28, 24)
	left.add_theme_constant_override("separation", 12)
	root.add_child(left)

	# Card do jogador: coroa, nome, nível e barra de XP
	var card := _panel(Color(0.1, 0.08, 0.2, 0.85), 14, 12)
	left.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var crown := _CrownIcon.new()
	crown.custom_minimum_size = Vector2(52, 52)
	row.add_child(crown)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)
	_name_label = _label("Jogador", 24)
	info.add_child(_name_label)
	var lv_row := HBoxContainer.new()
	info.add_child(lv_row)
	_level_label = _label("Nv. 1", 16)
	lv_row.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(150, 12)
	_xp_bar.show_percentage = false
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.add_theme_stylebox_override("background", _flat(Color(0.05, 0.04, 0.1), 6))
	_xp_bar.add_theme_stylebox_override("fill", _flat(Color(0.55, 0.35, 1.0), 6))
	lv_row.add_child(_xp_bar)

	left.add_child(Control.new()) # espaço
	var play := _primary(_button("Jogar", _open_modes, Vector2(280, 66)))
	left.add_child(play)
	left.add_child(_button("Personalizar", _open_customize))
	left.add_child(_button("Loja", _soon))
	left.add_child(_button("Configurações", func() -> void: _settings.visible = true))
	if OS.get_name() != "Web":
		left.add_child(_button("Sair", func() -> void: get_tree().quit()))

	# Banner "Desafie seus amigos!"
	var banner := _button("  Desafie seus amigos!  ›", func() -> void: toast("Online chega na próxima fase!"), Vector2(300, 70))
	banner.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	banner.offset_left = 28
	banner.offset_top = -100
	banner.offset_bottom = -28
	banner.offset_right = 340
	banner.add_theme_stylebox_override("normal", _flat(Color(0.1, 0.08, 0.22, 0.92), 16))
	root.add_child(banner)

	# Moedas no canto superior direito
	var coins := _panel(Color(0.1, 0.08, 0.2, 0.85), 24, 10)
	coins.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	coins.offset_left = -220
	coins.offset_right = -24
	coins.offset_top = 22
	root.add_child(coins)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	coins.add_child(crow)
	var coin := _CoinIcon.new()
	coin.custom_minimum_size = Vector2(30, 30)
	crow.add_child(coin)
	_coins_label = _label("0", 24)
	_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(_coins_label)
	crow.add_child(_label("+", 30, YELLOW))
	return root


func _open_modes() -> void:
	_modes.visible = true


func _open_customize() -> void:
	_refresh_customize()
	_custom.visible = true


func _overlay() -> Control:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	return dim


func _build_modes() -> Control:
	var dim := _overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_title_chip("Modos de Jogo"))

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	box.add_child(cards)
	cards.add_child(_mode_card("trophy", "Clássico", "1v1 contra\num bot", func() -> void: _start("vs_bot")))
	cards.add_child(_mode_card("duo", "2x2", "Você e um bot\ncontra 2 bots", func() -> void: _start("2v2_bots")))
	cards.add_child(_mode_card("clock", "Tempo", "Faça o maior\nnúmero de pontos", _soon, true))
	cards.add_child(_mode_card("target", "Desafio", "Complete objetivos\nespeciais", _soon, true))

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	box.add_child(diff_row)
	diff_row.add_child(_label("Bots:", 22))
	for d: int in 3:
		var b := Button.new()
		b.text = BotPlayer.difficulty_name(d)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(120, 46)
		b.pressed.connect(_set_difficulty.bind(d))
		diff_row.add_child(b)
		_difficulty_buttons.append(b)
	_set_difficulty(_difficulty)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 12)
	box.add_child(bottom)
	bottom.add_child(_button("2 jogadores no mesmo aparelho", func() -> void: _start("local_2p"), Vector2(380, 50)))
	var back := _button("Voltar", func() -> void: dim.visible = false, Vector2(140, 50))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom.add_child(back)
	return dim


func _mode_card(icon: String, title: String, desc: String, cb: Callable, soon: bool = false) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(170, 200)
	b.pressed.connect(cb)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var ic := _ModeIcon.new()
	ic.kind = icon
	ic.custom_minimum_size = Vector2(70, 70)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var t := _label(title, 26)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var d := _label(desc if not soon else "Em breve", 15, Color(0.85, 0.82, 0.9))
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(d)
	if soon:
		b.modulate = Color(1, 1, 1, 0.6)
	return b


func _start(mode: String) -> void:
	_modes.visible = false
	start_requested.emit(mode, _difficulty)


func _set_difficulty(d: int) -> void:
	_difficulty = d
	for i: int in _difficulty_buttons.size():
		_difficulty_buttons[i].button_pressed = i == d


func _build_customize() -> Control:
	var dim := _overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_title_chip("Personagens"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var big := _panel(Color(0.1, 0.08, 0.2, 0.9), 14, 6)
	row.add_child(big)
	_custom_portrait = Portrait.new(260, true)
	big.add_child(_custom_portrait)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	right.add_child(_label("Rosto e cabelo", 20, YELLOW))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	for i: int in CharacterPresets.PRESETS.size():
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(100, 100)
		var p := Portrait.new(92)
		p.position = Vector2(4, 4)
		b.add_child(p)
		p.set_look(CharacterPresets.get_look(i))
		b.tooltip_text = CharacterPresets.PRESETS[i]["name"]
		b.pressed.connect(func() -> void:
			profile.character = i
			_profile_updated())
		grid.add_child(b)
		_char_buttons.append(b)

	right.add_child(_label("Cor da roupa", 20, YELLOW))
	var colors := HBoxContainer.new()
	colors.add_theme_constant_override("separation", 8)
	right.add_child(colors)
	for i: int in range(-1, CharacterPresets.TOP_COLORS.size()):
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(46, 46)
		var sb := _flat(CharacterPresets.TOP_COLORS[i] if i >= 0 else Color(0.3, 0.28, 0.4), 23)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		var sel := sb.duplicate() as StyleBoxFlat
		sel.border_color = ORANGE
		sel.set_border_width_all(4)
		b.add_theme_stylebox_override("pressed", sel)
		b.add_theme_stylebox_override("hover_pressed", sel)
		if i < 0:
			b.text = "A"
			b.tooltip_text = "Cor original"
		b.pressed.connect(func() -> void:
			profile.top_color = i
			_profile_updated())
		colors.add_child(b)
		_color_buttons.append(b)

	right.add_child(_label("Nome", 20, YELLOW))
	var name_edit := LineEdit.new()
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(300, 46)
	name_edit.name = "NameEdit"
	name_edit.text_changed.connect(func(t: String) -> void:
		profile.name = t.strip_edges() if t.strip_edges() != "" else "Jogador"
		_profile_updated())
	right.add_child(name_edit)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	for t: String in ["Roupas", "Acessórios", "Mesas e tacos", "Ambientes"]:
		tabs.add_child(_button(t + " (em breve)", _soon, Vector2(150, 44)))
	var done := _primary(_button("Pronto", func() -> void: dim.visible = false, Vector2(180, 54)))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.add_theme_font_size_override("font_size", 24)
	box.add_child(done)
	return dim


func _refresh_customize() -> void:
	if profile == null:
		return
	for i: int in _char_buttons.size():
		_char_buttons[i].button_pressed = i == profile.character
	for i: int in _color_buttons.size():
		_color_buttons[i].button_pressed = (i - 1) == profile.top_color
	_custom_portrait.set_look(profile.look())
	var edit: LineEdit = _custom.find_child("NameEdit", true, false)
	if edit and edit.text != profile.name:
		edit.text = profile.name


func _profile_updated() -> void:
	profile.save()
	_refresh_customize()
	refresh_profile()
	profile_changed.emit()


func refresh_profile() -> void:
	if profile == null:
		return
	_name_label.text = profile.name
	_level_label.text = "Nv. %d " % profile.level
	_xp_bar.max_value = profile.xp_to_next()
	_xp_bar.value = profile.xp
	_coins_label.text = str(profile.coins)


# --- partida -------------------------------------------------------------------

func _build_game() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Placar no topo: [retrato A][pontos A] vs [pontos B][retrato B] e o tempo
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 12
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 4)
	root.add_child(top)
	var board := HBoxContainer.new()
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	board.add_theme_constant_override("separation", 10)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(board)
	for side: int in 2:
		var frame := _panel(Color(0.1, 0.08, 0.2, 0.9), 12, 6)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(inner)
		var portrait := Portrait.new(64)
		var score := _label("0", 36)
		score.custom_minimum_size = Vector2(44, 0)
		score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if side == 0:
			inner.add_child(portrait)
			inner.add_child(score)
		else:
			inner.add_child(score)
			inner.add_child(portrait)
		_portraits.append(portrait)
		_score_labels.append(score)
		_side_frames.append(frame)
		board.add_child(frame)
		if side == 0:
			board.add_child(_label("vs", 30))
	var names := HBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 120)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(names)
	for side: int in 2:
		var n := _label("", 16)
		_side_names.append(n)
		names.add_child(n)
	var timer_box := _panel(Color(0.1, 0.08, 0.2, 0.85), 14, 6)
	timer_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_label = _label("00:00", 22)
	timer_box.add_child(_timer_label)
	top.add_child(timer_box)
	_turn_label = _label("", 22, YELLOW)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_turn_label)
	_groups_label = _label("", 16)
	_groups_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_groups_label)

	# Mensagem
	_message_label = _label("", 28, YELLOW)
	_message_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_label.offset_top = -120
	_message_label.offset_bottom = -80
	root.add_child(_message_label)

	_help_label = _label("", 16, Color(0.9, 0.88, 0.95))
	_help_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_help_label.offset_left = 24
	_help_label.offset_top = -44
	_help_label.offset_bottom = -16
	_help_label.offset_right = 900
	root.add_child(_help_label)

	# Barra de força na direita
	_power_bar = PowerBar.new()
	_power_bar.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_power_bar.offset_left = -90
	_power_bar.offset_right = -30
	_power_bar.offset_top = -200
	_power_bar.offset_bottom = 160
	_power_bar.power_drag.connect(func(p: float) -> void: power_drag.emit(p))
	_power_bar.power_release.connect(func(p: float) -> void: power_release.emit(p))
	root.add_child(_power_bar)

	# Efeito na branca, embaixo à esquerda (acima da ajuda)
	var spin_box := VBoxContainer.new()
	spin_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	spin_box.offset_left = 24
	spin_box.offset_top = -210
	spin_box.offset_bottom = -54
	spin_box.offset_right = 150
	spin_box.alignment = BoxContainer.ALIGNMENT_END
	var spin_title := _label("Efeito", 18, YELLOW)
	spin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spin_box.add_child(spin_title)
	_spin_picker = SpinPicker.new()
	_spin_picker.spin_changed.connect(func(s: Vector2) -> void: spin_changed.emit(s))
	spin_box.add_child(_spin_picker)
	_spin_box = spin_box
	root.add_child(spin_box)

	# Botão de pausa/menu no canto superior direito
	var pause := IconButton.new("pause", 60)
	pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -84
	pause.offset_right = -24
	pause.offset_top = 20
	pause.offset_bottom = 80
	pause.tooltip_text = "Voltar ao menu"
	pause.pressed.connect(func() -> void: menu_requested.emit())
	root.add_child(pause)

	# Botões redondos no canto inferior direito
	var buttons := HBoxContainer.new()
	buttons.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	buttons.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	buttons.grow_vertical = Control.GROW_DIRECTION_BEGIN
	buttons.offset_right = -24
	buttons.offset_bottom = -20
	buttons.add_theme_constant_override("separation", 14)
	root.add_child(buttons)
	var cards := IconButton.new("cue", 68)
	cards.tooltip_text = "Cartas (em breve)"
	cards.pressed.connect(func() -> void: toast("Cartas chegam na próxima versão!"))
	buttons.add_child(cards)
	var view := IconButton.new("crosshair", 68)
	_view_button = view
	view.tooltip_text = "Trocar câmera (V)"
	view.pressed.connect(func() -> void: view_toggle_requested.emit())
	buttons.add_child(view)
	var chat := IconButton.new("chat", 68)
	chat.tooltip_text = "Chat (em breve)"
	chat.pressed.connect(_soon)
	buttons.add_child(chat)
	return root


func _build_game_over() -> Control:
	var dim := _overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := _panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_game_over_label = _label("", 34)
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_label)
	var back := _primary(_button("Voltar ao lobby", func() -> void: menu_requested.emit(), Vector2(300, 60)))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(back)
	return dim


# --- API usada pelo main.gd ------------------------------------------------------

func show_menu() -> void:
	refresh_profile()
	_lobby.visible = true
	_game.visible = false
	_game_over.visible = false
	_modes.visible = false


func show_game() -> void:
	_lobby.visible = false
	_modes.visible = false
	_custom.visible = false
	_game_over.visible = false
	_game.visible = true
	set_message("")


func show_game_over(text: String) -> void:
	_game_over_label.text = text
	_game_over.visible = true


func set_sides(looks: Array, names: Array) -> void:
	for side: int in 2:
		_portraits[side].set_look(looks[side])
		_side_names[side].text = names[side]


func set_active_side(side: int) -> void:
	for i: int in 2:
		var sb := (_side_frames[i].get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = ORANGE if i == side else Color(1, 1, 1, 0.08)
		sb.set_border_width_all(4 if i == side else 2)
		_side_frames[i].add_theme_stylebox_override("panel", sb)


func set_scores(a: int, b: int) -> void:
	_score_labels[0].text = str(a)
	_score_labels[1].text = str(b)


func set_timer(seconds: float) -> void:
	var s: int = int(seconds)
	_timer_label.text = "%02d:%02d" % [s / 60, s % 60]


func set_turn(text: String) -> void:
	_turn_label.text = text


func set_groups(text: String) -> void:
	_groups_label.text = text


func set_message(text: String) -> void:
	_message_label.text = text


func set_help(text: String) -> void:
	_help_label.text = text


func set_power(p: float) -> void:
	_power_bar.power = p


func set_power_interactive(v: bool) -> void:
	_power_bar.interactive = v
	if not v:
		_power_bar.cancel()


## Mostra o seletor de efeito (só na sua vez) e volta o efeito para o meio.
func set_spin_visible(v: bool, reset: bool = false) -> void:
	_spin_box.visible = v
	if reset:
		_spin_picker.spin = Vector2.ZERO


# --- ícones desenhados ------------------------------------------------------------

class _CrownIcon extends Control:
	func _draw() -> void:
		var s: Vector2 = size
		var pts := PackedVector2Array([
			Vector2(s.x * 0.1, s.y * 0.8), Vector2(s.x * 0.1, s.y * 0.3), Vector2(s.x * 0.32, s.y * 0.55),
			Vector2(s.x * 0.5, s.y * 0.15), Vector2(s.x * 0.68, s.y * 0.55), Vector2(s.x * 0.9, s.y * 0.3),
			Vector2(s.x * 0.9, s.y * 0.8),
		])
		draw_colored_polygon(pts, Color(1.0, 0.74, 0.2))
		draw_rect(Rect2(s.x * 0.1, s.y * 0.72, s.x * 0.8, s.y * 0.12), Color(0.95, 0.55, 0.1))


class _CoinIcon extends Control:
	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, size.x * 0.5, Color(0.9, 0.6, 0.1))
		draw_circle(c, size.x * 0.38, Color(1.0, 0.78, 0.2))


class _ModeIcon extends Control:
	var kind: String = "trophy"

	func _draw() -> void:
		var s: Vector2 = size
		var c: Vector2 = s * 0.5
		var gold := Color(1.0, 0.74, 0.2)
		var white := Color(0.96, 0.95, 0.92)
		match kind:
			"trophy":
				draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.25, s.y * 0.12), Vector2(s.x * 0.75, s.y * 0.12), Vector2(s.x * 0.68, s.y * 0.5), Vector2(s.x * 0.32, s.y * 0.5)]), gold)
				draw_circle(Vector2(c.x, s.y * 0.48), s.x * 0.18, gold)
				draw_rect(Rect2(s.x * 0.45, s.y * 0.6, s.x * 0.1, s.y * 0.15), gold)
				draw_rect(Rect2(s.x * 0.3, s.y * 0.75, s.x * 0.4, s.y * 0.1), gold)
				draw_arc(Vector2(s.x * 0.25, s.y * 0.28), s.x * 0.12, PI * 0.5, PI * 1.5, 12, gold, 4)
				draw_arc(Vector2(s.x * 0.75, s.y * 0.28), s.x * 0.12, -PI * 0.5, PI * 0.5, 12, gold, 4)
			"duo":
				for dx: float in [-0.17, 0.17]:
					draw_circle(Vector2(c.x + s.x * dx, s.y * 0.3), s.x * 0.13, white)
					draw_colored_polygon(PackedVector2Array([Vector2(c.x + s.x * (dx - 0.22), s.y * 0.85), Vector2(c.x + s.x * (dx - 0.15), s.y * 0.5), Vector2(c.x + s.x * (dx + 0.15), s.y * 0.5), Vector2(c.x + s.x * (dx + 0.22), s.y * 0.85)]), white)
			"clock":
				draw_arc(c, s.x * 0.38, 0, TAU, 32, white, 5, true)
				draw_line(c, c + Vector2(0, -s.y * 0.25), white, 5)
				draw_line(c, c + Vector2(s.x * 0.18, 0), white, 5)
			"target":
				draw_arc(c, s.x * 0.4, 0, TAU, 32, white, 5, true)
				draw_arc(c, s.x * 0.26, 0, TAU, 32, white, 5, true)
				draw_circle(c, s.x * 0.1, white)
