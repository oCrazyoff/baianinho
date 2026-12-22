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
signal map_changed
## Abrir a jornada; `restart` joga fora a que estava salva.
signal run_requested(restart: bool)
signal card_play_requested(index: int)
signal game_over_closed

var profile: PlayerProfile
var audio: GameAudio
var _settings: Control
var _view_button: IconButton
var _cards_button: IconButton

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
var _game_over_button: Button
var _hand: HandView
var _one_eye: ColorRect
var _one_eye_tween: Tween
var _one_eye_closed: bool = false
var _one_eye_amount: float = 0.0 # 0 = aberto, 1 = fechado

## Telas da jornada entre as partidas.
var run_screen: RunScreen
var _collection: CardGrid
var _run_button: Button
var _run_restart: Button
var _run_note: Label
var _cards_toggle: Button
var _map_buttons: Array[Button] = []


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.make_theme()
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
	run_screen = RunScreen.new()
	run_screen.audio = audio
	_root.add_child(run_screen)
	_collection = CardGrid.new()
	_root.add_child(_collection)
	_settings = _build_settings()
	_root.add_child(_settings)
	_toast = UiKit.label("", 22)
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
	var dim := UiKit.overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(460, 0)
	panel.add_child(box)
	box.add_child(UiKit.title_chip("Configurações"))
	for item: Array in [["Música", "Music", "music_volume"], ["Efeitos sonoros", "SFX", "sfx_volume"]]:
		box.add_child(UiKit.label(item[0], 22, UiKit.YELLOW))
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
	var done := UiKit.primary(UiKit.button("Pronto", func() -> void: dim.visible = false, Vector2(180, 54)))
	done.add_theme_font_size_override("font_size", 24)
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(done)
	return dim


func set_view_button_visible(v: bool) -> void:
	if _view_button:
		_view_button.visible = v



func toast(text: String) -> void:
	_toast.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast.modulate.a = 1.0
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)

## Pergunta com dois botões. `yes` só roda se a pessoa confirmar.
func confirm(question: String, yes_text: String, yes: Callable) -> void:
	var dim := UiKit.overlay(0.7)
	dim.visible = true
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var q := UiKit.text(question, 24, 480)
	q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var stay := UiKit.primary(UiKit.button("Continuar jogando", dim.queue_free, Vector2(290, 58)))
	stay.add_theme_font_size_override("font_size", 24)
	row.add_child(stay)
	row.add_child(UiKit.button(yes_text, func() -> void:
		dim.queue_free()
		yes.call(), Vector2(170, 58)))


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
	var card := UiKit.panel(Color(0.1, 0.08, 0.2, 0.85), 14, 12)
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
	_name_label = UiKit.label("Jogador", 24)
	info.add_child(_name_label)
	var lv_row := HBoxContainer.new()
	info.add_child(lv_row)
	_level_label = UiKit.label("Nv. 1", 16)
	lv_row.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(150, 12)
	_xp_bar.show_percentage = false
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.add_theme_stylebox_override("background", UiKit.flat(Color(0.05, 0.04, 0.1), 6))
	_xp_bar.add_theme_stylebox_override("fill", UiKit.flat(Color(0.55, 0.35, 1.0), 6))
	lv_row.add_child(_xp_bar)

	left.add_child(Control.new()) # espaço
	var play := UiKit.primary(UiKit.button("Jogar", _open_modes, Vector2(280, 66)))
	left.add_child(play)
	left.add_child(UiKit.button("Personalizar", _open_customize))
	left.add_child(UiKit.button("Cartas", _open_collection))
	left.add_child(UiKit.button("Loja", _soon))
	left.add_child(UiKit.button("Configurações", func() -> void: _settings.visible = true))
	if OS.get_name() != "Web":
		left.add_child(UiKit.button("Sair", func() -> void: get_tree().quit()))

	# Banner "Desafie seus amigos!"
	var banner := UiKit.button("  Desafie seus amigos!  ›", func() -> void: toast("Online chega na próxima fase!"), Vector2(300, 70))
	banner.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	banner.offset_left = 28
	banner.offset_top = -100
	banner.offset_bottom = -28
	banner.offset_right = 340
	banner.add_theme_stylebox_override("normal", UiKit.flat(Color(0.1, 0.08, 0.22, 0.92), 16))
	root.add_child(banner)

	# Moedas no canto superior direito
	var coins := UiKit.panel(Color(0.1, 0.08, 0.2, 0.85), 24, 10)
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
	_coins_label = UiKit.label("0", 24)
	_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(_coins_label)
	crow.add_child(UiKit.label("+", 30, UiKit.YELLOW))
	return root


func _open_modes() -> void:
	refresh_modes()
	_modes.visible = true


func _open_collection() -> void:
	_collection.open("Coleção de cartas", "Suba de nível para liberar mais", CardLibrary.all_ids(), profile.level)


func _open_customize() -> void:
	_refresh_customize()
	_custom.visible = true


func _build_modes() -> Control:
	var dim := UiKit.overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiKit.title_chip("Modos de Jogo"))

	# Jornada: o modo principal, em destaque
	var run_row := HBoxContainer.new()
	run_row.add_theme_constant_override("separation", 12)
	box.add_child(run_row)
	_run_button = UiKit.primary(UiKit.button("Jornada", func() -> void: run_requested.emit(false), Vector2(0, 84)))
	_run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_row.add_child(_run_button)
	_run_restart = UiKit.button("Começar\noutra", func() -> void: run_requested.emit(true), Vector2(130, 84))
	_run_restart.alignment = HORIZONTAL_ALIGNMENT_CENTER
	run_row.add_child(_run_restart)
	_run_note = UiKit.label("", 17, UiKit.SOFT)
	box.add_child(_run_note)

	box.add_child(UiKit.label("Partida rápida", 22, UiKit.YELLOW))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	box.add_child(cards)
	cards.add_child(_mode_card("trophy", "Clássico", "1v1 contra\num bot", func() -> void: _start("vs_bot")))
	cards.add_child(_mode_card("duo", "2x2", "Você e um bot\ncontra 2 bots", func() -> void: _start("2v2_bots")))
	cards.add_child(_mode_card("pass", "Lado a lado", "2 jogadores no\nmesmo aparelho", func() -> void: _start("local_2p")))
	cards.add_child(_mode_card("clock", "Tempo", "", _soon, true))
	cards.add_child(_mode_card("target", "Desafio", "", _soon, true))

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	box.add_child(map_row)
	map_row.add_child(_row_title("Mapa"))
	for m: Dictionary in MapCatalog.MAPS:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(186, 58)
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_on_map_pressed.bind(String(m["id"])))
		map_row.add_child(b)
		_map_buttons.append(b)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 8)
	box.add_child(diff_row)
	diff_row.add_child(_row_title("Bots"))
	for d: int in 3:
		var b := Button.new()
		b.text = BotPlayer.difficulty_name(d)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(110, 50)
		b.pressed.connect(_set_difficulty.bind(d))
		diff_row.add_child(b)
		_difficulty_buttons.append(b)
	_set_difficulty(_difficulty)
	_cards_toggle = Button.new()
	_cards_toggle.toggle_mode = true
	_cards_toggle.custom_minimum_size = Vector2(190, 50)
	_cards_toggle.pressed.connect(func() -> void:
		profile.cards_on = _cards_toggle.button_pressed
		profile.save()
		refresh_modes())
	diff_row.add_child(_cards_toggle)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diff_row.add_child(gap)
	var back := UiKit.button("Voltar", func() -> void: dim.visible = false, Vector2(140, 50))
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	diff_row.add_child(back)
	return dim


func _row_title(text: String) -> Label:
	var l := UiKit.label(text, 22)
	l.custom_minimum_size.x = 70
	return l


## Atualiza jornada salva, mapas liberados e o botão de cartas.
func refresh_modes() -> void:
	if profile == null:
		return
	var saved := RunState.load_saved()
	var has_run: bool = saved != null and not saved.is_over()
	_run_button.text = "Continuar jornada" if has_run else "Jornada"
	_run_restart.visible = has_run
	if has_run:
		_run_note.text = "Ato %d, partida %d de %d  •  %d vidas  •  %d fichas" % [saved.act() + 1, saved.stage + 1, saved.total_stages(), saved.lives, saved.chips]
	else:
		_run_note.text = "Vença 9 partidas curtas em 3 lugares, ganhe cartas e derrote os chefes"
	for i: int in _map_buttons.size():
		var m: Dictionary = MapCatalog.MAPS[i]
		var open: bool = profile.has_map(m["id"])
		_map_buttons[i].text = m["name"] if open else "%s\nNv. %d ou %d moedas" % [m["name"], m["level"], m["price"]]
		_map_buttons[i].add_theme_font_size_override("font_size", 19 if open else 15)
		_map_buttons[i].modulate = Color.WHITE if open else Color(0.75, 0.72, 0.82)
		_map_buttons[i].set_pressed_no_signal(profile.map == m["id"])
	_cards_toggle.set_pressed_no_signal(profile.cards_on)
	_cards_toggle.text = "Com cartas" if profile.cards_on else "Sem cartas"


func _on_map_pressed(id: String) -> void:
	if not profile.has_map(id):
		if profile.buy_map(id):
			toast("%s é seu!" % MapCatalog.get_map(id)["name"])
			if audio:
				audio.play("chips", 0.8)
		else:
			var m: Dictionary = MapCatalog.get_map(id)
			toast("Libera no nível %d ou por %d moedas (você tem %d)" % [m["level"], m["price"], profile.coins])
			refresh_modes()
			return
	profile.map = id
	profile.save()
	refresh_profile()
	refresh_modes()
	map_changed.emit()


func _mode_card(icon: String, title: String, desc: String, cb: Callable, soon: bool = false) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(158, 164)
	b.pressed.connect(cb)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var ic := _ModeIcon.new()
	ic.kind = icon
	ic.custom_minimum_size = Vector2(56, 56)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var t := UiKit.label(title, 22)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var d := UiKit.label(desc if not soon else "Em breve", 15, Color(0.85, 0.82, 0.9))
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
	var dim := UiKit.overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiKit.title_chip("Personagens"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var big := UiKit.panel(Color(0.1, 0.08, 0.2, 0.9), 14, 6)
	row.add_child(big)
	_custom_portrait = Portrait.new(260, true)
	big.add_child(_custom_portrait)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	right.add_child(UiKit.label("Personagem", 20, UiKit.YELLOW))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	for i: int in CharacterPresets.PRESETS.size():
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(84, 84)
		var p := Portrait.new(76)
		p.position = Vector2(4, 4)
		b.add_child(p)
		p.set_look(CharacterPresets.get_look(i))
		b.tooltip_text = CharacterPresets.PRESETS[i]["name"]
		b.pressed.connect(func() -> void:
			profile.character = i
			_profile_updated())
		grid.add_child(b)
		_char_buttons.append(b)

	right.add_child(UiKit.label("Nome", 20, UiKit.YELLOW))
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
		tabs.add_child(UiKit.button(t + " (em breve)", _soon, Vector2(150, 44)))
	var done := UiKit.primary(UiKit.button("Pronto", func() -> void: dim.visible = false, Vector2(180, 54)))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.add_theme_font_size_override("font_size", 24)
	box.add_child(done)
	return dim


func _refresh_customize() -> void:
	if profile == null:
		return
	for i: int in _char_buttons.size():
		_char_buttons[i].button_pressed = i == profile.character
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

	# Carta "Fechou um Olho": pálpebra por cima da mesa e por baixo dos botões
	_one_eye = ColorRect.new()
	_one_eye.set_anchors_preset(Control.PRESET_FULL_RECT)
	_one_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var eye_mat := ShaderMaterial.new()
	eye_mat.shader = preload("res://game/shaders/one_eye.gdshader")
	_one_eye.material = eye_mat
	_one_eye.visible = false
	root.add_child(_one_eye)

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
		var frame := UiKit.panel(Color(0.1, 0.08, 0.2, 0.9), 12, 6)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 10)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(inner)
		var portrait := Portrait.new(64)
		var score := UiKit.label("0", 36)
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
			board.add_child(UiKit.label("vs", 30))
	var names := HBoxContainer.new()
	names.alignment = BoxContainer.ALIGNMENT_CENTER
	names.add_theme_constant_override("separation", 120)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(names)
	for side: int in 2:
		var n := UiKit.label("", 16)
		_side_names.append(n)
		names.add_child(n)
	var timer_box := UiKit.panel(Color(0.1, 0.08, 0.2, 0.85), 14, 6)
	timer_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	timer_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer_label = UiKit.label("00:00", 22)
	timer_box.add_child(_timer_label)
	top.add_child(timer_box)
	_turn_label = UiKit.label("", 22, UiKit.YELLOW)
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_turn_label)
	_groups_label = UiKit.label("", 16)
	_groups_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(_groups_label)

	# Mensagem
	_message_label = UiKit.label("", 28, UiKit.YELLOW)
	_message_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_label.offset_top = 232
	root.add_child(_message_label)

	_help_label = UiKit.text("", 15, 340, Color(0.9, 0.88, 0.95))
	_help_label.position = Vector2(24, 20)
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
	var spin_title := UiKit.label("Efeito", 18, UiKit.YELLOW)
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
	cards.tooltip_text = "Mostrar ou esconder as cartas"
	cards.pressed.connect(func() -> void: _hand.toggle_open())
	_cards_button = cards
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

	_hand = HandView.new()
	_hand.play_requested.connect(func(i: int) -> void: card_play_requested.emit(i))
	root.add_child(_hand)
	return root


func _build_game_over() -> Control:
	var dim := UiKit.overlay()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_game_over_label = UiKit.label("", 34)
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_label)
	var back := UiKit.primary(UiKit.button("Voltar ao lobby", func() -> void: game_over_closed.emit(), Vector2(300, 60)))
	_game_over_button = back
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(back)
	return dim


# --- API usada pelo main.gd ------------------------------------------------------

func show_menu() -> void:
	run_screen.visible = false
	refresh_profile()
	_lobby.visible = true
	_game.visible = false
	_game_over.visible = false
	_modes.visible = false


func show_game() -> void:
	run_screen.visible = false
	_hand.clear_banner()
	_lobby.visible = false
	_modes.visible = false
	_custom.visible = false
	_game_over.visible = false
	_game.visible = true
	set_message("")


func show_game_over(text: String, button_text: String = "Voltar ao lobby") -> void:
	_hand.clear_banner()
	_game_over_button.text = button_text
	_game_over_label.text = text
	_game_over.visible = true


func set_sides(looks: Array, names: Array) -> void:
	for side: int in 2:
		_portraits[side].set_look(looks[side])
		_side_names[side].text = names[side]


func set_active_side(side: int) -> void:
	for i: int in 2:
		var sb := (_side_frames[i].get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
		sb.border_color = UiKit.ORANGE if i == side else Color(1, 1, 1, 0.08)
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

## Telas da jornada: some com o lobby e com a partida.
func show_run(run: RunState, summary: String = "") -> void:
	_lobby.visible = false
	_modes.visible = false
	_custom.visible = false
	_game.visible = false
	_game_over.visible = false
	run_screen.summary = summary
	run_screen.open(run)


# --- cartas na partida ---------------------------------------------------------------

func set_cards_enabled(v: bool) -> void:
	_hand.visible = v
	_cards_button.visible = v


func set_hand(ids: Array[String], chalk: int, max_chalk: int, reasons: Array[String]) -> void:
	_hand.set_hand(ids, chalk, max_chalk, reasons)


func set_hand_visible(v: bool) -> void:
	_hand.set_hand_visible(v)


func set_effects(list: Array[Dictionary]) -> void:
	_hand.set_effects(list)


func announce_cards(who: String, ids: Array[String]) -> void:
	_hand.announce(who, ids)


## Nome embaixo do retrato (com quantas cartas e giz a pessoa tem).
func set_side_name(side: int, text: String) -> void:
	_side_names[side].text = text


## Fecha ou abre um olho. `side`: 1 = direito, -1 = esquerdo.
func set_one_eye(v: bool, side: float = 1.0) -> void:
	var mat := _one_eye.material as ShaderMaterial
	if v == _one_eye_closed:
		return
	_one_eye_closed = v
	if _one_eye_tween:
		_one_eye_tween.kill()
	_one_eye.visible = true
	if v:
		mat.set_shader_parameter("side", side)
	_one_eye_tween = create_tween()
	_one_eye_tween.tween_method(_set_one_eye_amount, _one_eye_amount, 1.0 if v else 0.0, 0.35).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	if not v:
		_one_eye_tween.tween_callback(_one_eye.hide)


func _set_one_eye_amount(x: float) -> void:
	_one_eye_amount = x
	(_one_eye.material as ShaderMaterial).set_shader_parameter("closed", x)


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
			"pass":
				for dx: float in [-0.22, 0.22]:
					draw_line(Vector2(c.x + s.x * dx * 1.6, s.y * 0.85), Vector2(c.x - s.x * dx * 1.2, s.y * 0.15), gold if dx > 0.0 else white, 6, true)
				draw_circle(Vector2(c.x, s.y * 0.86), s.x * 0.11, white)
			"target":
				draw_arc(c, s.x * 0.4, 0, TAU, 32, white, 5, true)
				draw_arc(c, s.x * 0.26, 0, TAU, 32, white, 5, true)
				draw_circle(c, s.x * 0.1, white)
