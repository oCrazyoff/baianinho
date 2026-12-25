class_name Hud
extends CanvasLayer
## Interface no estilo da arte de referência (docs/concept/art_direction.png):
## lobby com menu lateral, modos de jogo, personalização e o HUD da partida.
## Só mostra coisas e emite sinais; não conhece as regras.

## `balls`: de cada lado, além da 8. `places`: vagas do campeonato.
signal start_requested(mode: String, difficulty: int, balls: int, places: int)
signal menu_requested
## Quem assiste no torneio: ver a chave ou ir para a próxima mesa.
signal cup_requested
signal table_requested
signal view_toggle_requested
signal power_drag(power: float)
signal power_release(power: float)
signal profile_changed
## Fechou a tela de personalizar.
signal customize_closed
signal spin_changed(spin: Vector2)
signal map_changed
signal pause_changed(paused: bool)
signal settings_changed
## Abrir a Jornada (guardada: hoje nenhum botão do menu leva a ela); `restart` joga fora a que estava salva.
signal run_requested(restart: bool)
signal story_requested
## O aviso de uma jogada de carta apareceu na tela.
signal play_shown(play: Dictionary)
signal card_sell_requested(index: int)
signal card_play_requested(index: int)
## Caçapa escolhida na mesa (-1 = desistiu).
signal pocket_picked(pocket: int)
## Inimigo escolhido para a carta (-1 = desistiu).
signal enemy_picked(player: int)
## Bolas escolhidas na mesa (vazio = desistiu).
signal balls_picked(balls: Array[int])
## Usar o poder da barra cheia.
signal power_use_requested
## Escolheu outro poder no perfil.
signal loadout_changed ## trocou o poder ou o deck
signal game_over_closed
## Celular: quanto os controles se afastam dos lados.
signal side_margin_changed(margin: float)

var profile: PlayerProfile
var audio: GameAudio
var _settings: Control
var _view_button: IconButton

var _root: Control
var _lobby: Control
var menu: MainMenu # o mesmo _lobby, com o nome dele
var _game: Control
var _modes: Control
var _solo: Control
var _room: Control
var _pause: Control
var _asking: Control # pergunta aberta (confirm)
var _custom: Control
var _game_over: Control
var _toast: PanelContainer
var _toast_text: Label
var _toast_icon: Control
var _toast_kind: String = "info"
var _toast_tween: Tween

# Lobby
var _difficulty: int = 1
var _difficulty_buttons: Array[Button] = []
var _custom_portrait: Portrait
## Cor que a pessoa mexeu por último na aba Cores: diz o que o boneco grande tira para mostrar.
var _color_focus: String = ""
const SWATCH := Vector2(46, 46)
var _char_buttons: Array[Button] = []
var _char_ids: Array[String] = [] # "" = o montado; os outros, ids de Story.PEOPLE
var _hero_info: Label
var _custom_tabs: Array[Button] = []
var _custom_pages: Array[Control] = []
## Botões das roupas e acessórios: "lugar|valor" -> botão (para marcar o escolhido).
var _outfit_buttons: Dictionary = {}
var _body_flow: HFlowContainer
var _head_flow: HFlowContainer
var _slot_flows: Dictionary = {} # lugar -> grade do inventário
var _item_tiles: Dictionary = {} # "lugar|id" -> botão com a foto
var _thumbs: ShopThumbs
var _pages_height: float = 0.0 # altura comum das abas do Personalizar
var _color_buttons: Array[Button] = []

# Partida
var _score_labels: Array[Label] = []
var _sides: Array[SideCard] = []
var _timer_label: Label
var _turn_box: PanelContainer
var _turn_label: Label
var _clear_view: bool = false # mirando de perto: nada em cima do fundo da mesa
var _short_note: String = ""
var _turn_side: int = 0
var _groups_label: Label
var _message_box: PanelContainer
var _turn_banner: TurnBanner
var sync_overlay: SyncOverlay
var _play_notice: PlayNotice
var flights: CardFlights
var _cards_waiting: Array[Callable] = [] # avisos de cartas que esperam a faixa ou o anterior sair
var _message_label: Label
var _message_tween: Tween
var _help_box: PanelContainer
var _help_lines: VBoxContainer
var _help_text: String = ""
var _help_tween: Tween
var _picker: PocketPicker
var _enemy_picker: EnemyPicker
var _ball_picker: BallPicker
var _power_picker: PowerPicker
var _power_meter: PowerMeter
var power_scene: PowerScene # o poder pronto e o poder usado
var steal_picker: StealPicker
var golden_vote: GoldenVote
var update_notice: UpdateNotice
var cup_view: CupView
var _watch_bar: HBoxContainer
var _other_table: Button
## Colocar a branca depois da falta.
var placer: CuePlacer
var _power_bar: PowerBar
var _spin_picker: SpinPicker
var _spin_box: Control
var _spin_window: SpinWindow
var _game_over_label: Label
var _game_over_note: CoinText
var _game_over_back: Button
var _can_rematch: bool = false
var _game_over_button: Button
var _hand: HandView
var _tags: NameTags
var ball_balloon: BallBalloon
var _partner: PartnerHand
var _effects: EffectsPanel
var _one_eye: ColorRect
var _guard_border: GuardBorder # a tela inteira brilha enquanto você está protegido
var _one_eye_tween: Tween
var _one_eye_closed: bool = false
var _one_eye_amount: float = 0.0 # 0 = aberto, 1 = fechado

## Salas online com amigos.
var online_screen: OnlineScreen
## Telas da jornada entre as partidas.
var run_screen: RunScreen
var deck_screen: DeckScreen
var _deck_button: Button # na sala do Solo
var profile_screen: ProfileScreen
var awards: AwardNotice
var shop: ShopScreen
## Mapa da história e as conversas dela.
var story_map: StoryMap
var dialogue: DialogueBox
var _story_button: Button
var _story_note: Label
var _pace_buttons: Array[Button] = []
var _power_button: Button
var _map_buttons: Array[Button] = []
var _map_preview: TextureRect
var _bots_label: Label
var _room_players: VBoxContainer
var _room_mode: String = "vs_bot"
var _room_title: Label
var _go: Button
var _size_buttons: Array[Button] = []
var _place_buttons: Array[Button] = []
var _places_row: HBoxContainer
var _match_balls: Dictionary = {"vs_bot": 7, "2v2_bots": 7, "cup": 5} # o campeonato são várias partidas: começa mais curto
var _places: int = 4
const SOLO_MODES: Dictionary = {"vs_bot": "1v1 com IA", "2v2_bots": "2v2 com IA", "cup": "Campeonato"}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # o menu de pausa funciona com o jogo parado
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			_hook_button(n as BaseButton))
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.make_theme()
	add_child(_root)
	if NetConfig.is_app():
		_fit_phone.call_deferred()
		get_viewport().size_changed.connect(_fit_phone)
	_lobby = _build_lobby()
	_root.add_child(_lobby)
	_game = _build_game()
	_root.add_child(_game)
	_picker = PocketPicker.new()
	_picker.process_mode = Node.PROCESS_MODE_PAUSABLE
	_picker.chosen.connect(func(i: int) -> void: pocket_picked.emit(i))
	_picker.cancelled.connect(func() -> void: pocket_picked.emit(-1))
	_root.add_child(_picker)
	_enemy_picker = EnemyPicker.new()
	_enemy_picker.process_mode = Node.PROCESS_MODE_PAUSABLE
	_enemy_picker.chosen.connect(func(i: int) -> void: enemy_picked.emit(i))
	_enemy_picker.cancelled.connect(func() -> void: enemy_picked.emit(-1))
	_root.add_child(_enemy_picker)
	_ball_picker = BallPicker.new()
	_ball_picker.process_mode = Node.PROCESS_MODE_PAUSABLE
	_ball_picker.chosen.connect(func(ids: Array[int]) -> void: balls_picked.emit(ids))
	_ball_picker.cancelled.connect(func() -> void: balls_picked.emit([] as Array[int]))
	_root.add_child(_ball_picker)
	steal_picker = StealPicker.new()
	steal_picker.process_mode = Node.PROCESS_MODE_PAUSABLE
	_root.add_child(steal_picker)
	golden_vote = GoldenVote.new()
	_root.add_child(golden_vote)
	_modes = _build_modes()
	_root.add_child(_modes)
	_solo = _build_solo()
	_root.add_child(_solo)
	_room = _build_room()
	_root.add_child(_room)
	_custom = _build_customize()
	_root.add_child(_custom)
	_game_over = _build_game_over()
	_root.add_child(_game_over)
	run_screen = RunScreen.new()
	run_screen.audio = audio
	run_screen.profile = profile
	_root.add_child(run_screen)
	story_map = StoryMap.new()
	story_map.audio = audio
	_root.add_child(story_map)
	story_map.power_requested.connect(func() -> void: _power_picker.open())
	online_screen = OnlineScreen.new()
	online_screen.profile = profile
	_root.add_child(online_screen)
	online_screen.customize_requested.connect(_open_customize)
	_root.move_child(_custom, -1) # também abre por cima da sala online
	shop = ShopScreen.new()
	shop.profile = profile
	shop.audio = audio
	_root.add_child(shop) # por cima do Personalizar, de onde também se abre
	shop.changed.connect(_profile_updated)
	shop.story_requested.connect(func() -> void:
		_custom.visible = false
		story_requested.emit())
	deck_screen = DeckScreen.new()
	deck_screen.profile = profile
	deck_screen.audio = audio
	_root.add_child(deck_screen)
	deck_screen.changed.connect(func() -> void:
		refresh_modes()
		story_map.refresh()
		loadout_changed.emit())
	story_map.deck_screen = deck_screen
	online_screen.deck_requested.connect(func() -> void: deck_screen.open(true))
	profile_screen = ProfileScreen.new()
	profile_screen.profile = profile
	_root.add_child(profile_screen)
	profile_screen.customize_requested.connect(_open_customize)
	profile_screen.changed.connect(refresh_profile)
	_power_picker = PowerPicker.new()
	_power_picker.profile = profile
	_root.add_child(_power_picker)
	_power_picker.changed.connect(func() -> void:
		refresh_modes()
		if run_screen.visible:
			run_screen.refresh()
		loadout_changed.emit())
	_power_picker.changed.connect(story_map.refresh)
	_power_picker.changed.connect(deck_screen.refresh_power)
	deck_screen.power_requested.connect(func() -> void: _power_picker.open(deck_screen.online))
	var cutscene := CutsceneView.new()
	_root.add_child(cutscene)
	dialogue = DialogueBox.new()
	dialogue.audio = audio
	dialogue.cutscene = cutscene
	_root.add_child(dialogue)
	run_screen.power_requested.connect(_power_picker.open)
	online_screen.power_requested.connect(func() -> void: _power_picker.open(true))
	_spin_window = SpinWindow.new()
	_root.add_child(_spin_window)
	_spin_window.spin_changed.connect(func(s: Vector2) -> void:
		_spin_picker.spin = s
		spin_changed.emit(s))
	_spin_picker.open_requested.connect(func() -> void: _spin_window.open(_spin_picker.spin))
	cup_view = CupView.new()
	_root.add_child(cup_view)
	_pause = _build_pause()
	_root.add_child(_pause)
	_settings = _build_settings()
	_root.add_child(_settings)
	update_notice = UpdateNotice.new()
	_root.add_child(update_notice)
	_toast = _build_toast()
	_root.add_child(_toast)
	awards = AwardNotice.new()
	awards.audio = audio
	_root.add_child(awards)


## Todo botão que entra na tela cresce com o mouse em cima e faz um "clique".
func _hook_button(b: BaseButton) -> void:
	if b.has_meta("hooked"):
		return # voltou para a tela: já está ligado
	b.set_meta("hooked", true)
	UiKit.animate(b)
	b.pressed.connect(func() -> void:
		if audio:
			audio.play("click", 0.6))


## [nome, chave no perfil, barramento de som (ou ""), mínimo, máximo]
const SETTINGS: Array[Array] = [
	["Música", "music_volume", "Music", 0.0, 1.0],
	["Efeitos do jogo", "sfx_volume", "SFX", 0.0, 1.0],
	["Botões", "ui_volume", "UI", 0.0, 1.0],
	["Sensibilidade da mira", "aim_sensitivity", "", 0.4, 2.0],
]


func _build_settings() -> Control:
	var w := UiKit.window()
	var box: VBoxContainer = w["box"]
	box.add_child(UiKit.header("Configurações", "settings"))
	var sliders: Array[HSlider] = []
	for item: Array in SETTINGS:
		var key: String = item[1]
		var bus: String = item[2]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		box.add_child(row)
		var title := UiKit.label(item[0], UiKit.H3)
		title.custom_minimum_size.x = 220
		row.add_child(title)
		var slider := HSlider.new()
		slider.min_value = item[3]
		slider.max_value = item[4]
		slider.step = 0.05
		slider.custom_minimum_size = Vector2(300, 48)
		slider.value = float(profile.get(key)) if profile else 0.8
		row.add_child(slider)
		var shown := UiKit.label("%d%%" % roundi(slider.value * 100.0), UiKit.BODY, UiKit.SOFT)
		shown.custom_minimum_size.x = 58
		shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(shown)
		slider.value_changed.connect(func(v: float) -> void:
			shown.text = "%d%%" % roundi(v * 100.0)
			if audio and bus != "":
				audio.set_volume(bus, v)
				if bus != "Music":
					audio.play("click" if bus == "UI" else "ball", 0.7)
			if profile:
				profile.set(key, v)
				profile.save()
			settings_changed.emit())
		sliders.append(slider)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	box.add_child(foot)
	foot.add_child(UiKit.paint(UiKit.button("Restaurar padrão", func() -> void:
		var fresh := PlayerProfile.new()
		for i: int in sliders.size():
			sliders[i].value = float(fresh.get(SETTINGS[i][1])), Vector2(230, 54)), UiKit.GRAY))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	var dim: Control = w["dim"]
	var done := UiKit.primary(UiKit.button("Pronto", func() -> void: dim.visible = false, Vector2(180, 54)))
	done.add_theme_font_size_override("font_size", UiKit.H2)
	foot.add_child(done)
	return dim


func set_view_button_visible(v: bool) -> void:
	if _view_button:
		_view_button.visible = v



## Aviso curto no alto da tela. `kind`: "info" (azul), "good" (verde, deu certo) ou "bad" (vermelho, não deu).
func toast(text: String, kind: String = "info") -> void:
	_toast_kind = kind
	_toast_text.text = text
	(_toast.get_theme_stylebox("panel") as StyleBoxFlat).border_color = TOASTS[kind][1]
	_toast_icon.queue_redraw()
	_toast.reset_size()
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast.modulate.a = 1.0
	_toast_tween.tween_interval(maxf(1.6, text.length() * 0.05))
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)


const TOASTS: Dictionary = {"info": ["info", UiKit.BLUE], "good": ["tick", UiKit.SUCCESS], "bad": ["close", UiKit.ERROR]}


func _build_toast() -> PanelContainer:
	var p := UiKit.panel(UiKit.PANEL, 14, 12)
	p.set_anchors_preset(Control.PRESET_CENTER_TOP)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.offset_top = 90
	p.modulate.a = 0.0
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	_toast_icon = Control.new()
	_toast_icon.custom_minimum_size = Vector2(32, 32)
	_toast_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_toast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for kind: String in TOASTS:
		GameIcon.texture(TOASTS[kind][0]) # carrega antes do primeiro desenho
	_toast_icon.draw.connect(func() -> void:
		UiKit.icon_disc(_toast_icon, Rect2(0, 0, 32, 32), TOASTS[_toast_kind][0], TOASTS[_toast_kind][1]))
	row.add_child(_toast_icon)
	_toast_text = UiKit.label("", UiKit.BODY)
	_toast_text.add_theme_font_override("font", UiKit.font(600))
	row.add_child(_toast_text)
	return p


## A pessoa está no menu ou na sala, e não no meio da Jornada, da história ou de uma partida?
func on_menu() -> bool:
	return _lobby.visible


## Pergunta com dois botões. `yes` só roda se a pessoa confirmar; `push_yes` dá o destaque a esse botão.
func confirm(question: String, yes_text: String, yes: Callable, no_text: String = "Continuar jogando", push_yes: bool = false) -> void:
	var dim := UiKit.overlay(0.7)
	dim.visible = true
	_root.add_child(dim)
	_asking = dim
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var q := CoinText.new(question, UiKit.H3, UiKit.TEXT, 480)
	box.add_child(q)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	var stay := UiKit.button(no_text, func() -> void:
		dim.queue_free()
		_asking = null
		set_paused(false), Vector2(170 if push_yes else 290, 58))
	var go := UiKit.button(yes_text, func() -> void:
		dim.queue_free()
		_asking = null
		yes.call(), Vector2(290 if push_yes else 170, 58))
	UiKit.primary(go if push_yes else stay).add_theme_font_size_override("font_size", UiKit.H2)
	UiKit.paint(stay if push_yes else go, UiKit.GRAY)
	row.add_child(go if push_yes else stay)
	row.add_child(stay if push_yes else go)


## Celular: afasta dos lados o que ficaria embaixo do furo da câmera ou da borda curva. Vale o
## maior recuo nos dois lados, porque a tela pode virar.
func _fit_phone() -> void:
	var full: Vector2 = Vector2(DisplayServer.screen_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if full.x < full.y or safe.size.x <= 0:
		return # ainda abrindo, em pé
	var cut: float = maxf(safe.position.x, full.x - safe.end.x) * _root.size.x / full.x
	side_margin_changed.emit(clampf(cut, 0.0, 90.0))
	for page: Control in [_lobby, _game]:
		push_from_sides(page, clampf(cut, 0.0, 90.0))


## Move para dentro os filhos presos à esquerda ou à direita de `page`.
static func push_from_sides(page: Control, margin: float) -> void:
	for node: Node in page.get_children():
		var c := node as Control
		if c == null or c.anchor_left != c.anchor_right:
			continue
		var side: float = 1.0 if c.anchor_left == 0.0 else (-1.0 if c.anchor_left == 1.0 else 0.0)
		var move: float = side * (margin - float(c.get_meta("side_margin", 0.0)))
		c.set_meta("side_margin", margin)
		c.offset_left += move
		c.offset_right += move


## No Android o teclado cobre metade da tela: a janela sobe para o campo continuar à vista.
func _process(_delta: float) -> void:
	if not NetConfig.is_app():
		set_process(false)
		return
	var up: float = 0.0
	var keyboard: int = DisplayServer.virtual_keyboard_get_height()
	var field := get_viewport().gui_get_focus_owner() as LineEdit
	if keyboard > 0 and field != null:
		var free: float = _root.size.y * (1.0 - float(keyboard) / DisplayServer.screen_get_size().y)
		up = minf(0.0, free - 16.0 - (field.get_global_rect().end.y - _root.position.y))
	_root.position.y = up


## "Voltar" do Android: o mesmo que Esc. No lobby, sem nada aberto, sai do jogo.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if _lobby.visible and not _something_open():
		get_tree().quit()
		return
	var esc := InputEventAction.new()
	esc.action = "ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)


func _something_open() -> bool:
	for c: Control in [_settings, _modes, _solo, _room, _custom, shop, online_screen, run_screen, story_map, dialogue, _pause, update_notice, cup_view]:
		if c.visible:
			return true
	return _asking != null or _power_picker.is_open() or deck_screen.is_open() or profile_screen.is_open() or _spin_window.is_open()


func _soon() -> void:
	toast("Em breve!")


# --- lobby --------------------------------------------------------------------

func _build_lobby() -> Control:
	menu = MainMenu.new()
	menu.play_requested.connect(_open_modes)
	menu.deck_requested.connect(func() -> void: deck_screen.open(false, true))
	menu.customize_requested.connect(_open_customize)
	menu.shop_requested.connect(open_shop)
	menu.settings_requested.connect(_open_settings)
	menu.profile_requested.connect(func() -> void:
		awards.clear()
		profile_screen.open())
	menu.quit_requested.connect(func() -> void:
		confirm("Quer sair do jogo?", "Sair", func() -> void: get_tree().quit(), "Ficar"))
	return menu


func _open_settings() -> void:
	_settings.visible = true


func _open_modes() -> void:
	_solo.visible = false
	_modes.visible = true


func _open_online() -> void:
	if NetConfig.server_url() == "":
		toast("O servidor do online ainda não está no ar", "bad")
		return
	_close_menus()
	online_screen.open()


func open_shop(tab: int = -1) -> void:
	shop.story_allowed = not online_screen.visible
	shop.open(tab)


## Dá para jogar com cartas? Com o deck aberto, avisa e oferece fechar (pedido do dono).
func deck_ready(online: bool = false) -> bool:
	var deck: Array[String] = profile.deck_in(online)
	if Deck.is_closed(deck):
		return true
	confirm("Seu deck tem %d cartas, e precisa de pelo menos %d para jogar." % [deck.size(), Deck.MIN_SIZE], "Montar deck", deck_screen.open.bind(online), "Agora não", true)
	return false


func _open_customize() -> void:
	_refresh_customize()
	_custom.visible = true


func _close_customize() -> void:
	_custom.visible = false
	customize_closed.emit()


## Jogar: sozinho (o foco do jogo) ou online.
func _build_modes() -> Control:
	var w := UiKit.window()
	var box: VBoxContainer = w["box"]
	box.add_child(UiKit.header("Como você quer jogar?"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	row.add_child(_way_card("trophy", "Solo", "Modo história e\npartidas contra bots", _open_solo, true))
	row.add_child(_way_card("duo", "Online", "Com amigos,\npor código de sala", _open_online, false))
	var back := UiKit.paint(UiKit.button("Voltar", _close_menus, Vector2(170, 52)), UiKit.GRAY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(back)
	return w["dim"]


func _way_card(icon: String, title: String, desc: String, cb: Callable, main: bool) -> Button:
	var b := UiKit.button("", cb, Vector2(460, 300) if main else Vector2(300, 300))
	b = UiKit.primary(b) if main else UiKit.paint(b, UiKit.BLUE)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var ic := GameIcon.new(icon, GameIcon.WHITE)
	ic.custom_minimum_size = Vector2.ONE * (120 if main else 90)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(ic)
	var t := UiKit.label(title, UiKit.DISPLAY if main else 36)
	t.add_theme_font_override("font", UiKit.font(800))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var d := UiKit.label(desc, UiKit.BODY)
	d.add_theme_font_override("font", UiKit.font(600))
	if main:
		for l: Label in [t, d]:
			l.add_theme_color_override("font_outline_color", UiKit.ON_ORANGE)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(d)
	return b


func _build_solo() -> Control:
	var w := UiKit.window()
	var box: VBoxContainer = w["box"]
	box.add_child(UiKit.header("Solo", "person"))
	_story_button = UiKit.primary(UiKit.button("Modo história", func() -> void: story_requested.emit(), Vector2(0, 96)))
	box.add_child(_story_button)
	_story_note = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_story_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_story_note)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 12)
	box.add_child(cards)
	cards.add_child(_mode_card("target", SOLO_MODES["vs_bot"], "Você contra um bot", open_room.bind("vs_bot")))
	cards.add_child(_mode_card("duo", SOLO_MODES["2v2_bots"], "Você e um bot\ncontra 2 bots", open_room.bind("2v2_bots")))
	cards.add_child(_mode_card("trophy", SOLO_MODES["cup"], "4 ou 8 na chave,\naté a final", open_room.bind("cup")))
	var back := UiKit.paint(UiKit.button("Voltar", _open_modes, Vector2(170, 52)), UiKit.GRAY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(back)
	return w["dim"]


func _open_solo() -> void:
	refresh_modes()
	_modes.visible = false
	_solo.visible = true


func _close_menus() -> void:
	_modes.visible = false
	_solo.visible = false


# --- sala ------------------------------------------------------------------------

## Sala de jogo do guia: quem vai jogar à esquerda, a mesa à direita e o botão
## de começar embaixo. É a mesma tela que vai receber os amigos no online.
func _build_room() -> Control:
	var w := UiKit.window()
	var box: VBoxContainer = w["box"]
	var chip := UiKit.header("", "trophy")
	_room_title = chip.get_node("Title")
	box.add_child(chip)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	box.add_child(cols)

	_room_players = VBoxContainer.new()
	_room_players.custom_minimum_size = Vector2(320, 0)
	_room_players.add_theme_constant_override("separation", 10)
	cols.add_child(_room_players)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	cols.add_child(right)
	var frame := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
	right.add_child(frame)
	_map_preview = TextureRect.new()
	_map_preview.custom_minimum_size = Vector2(560, 116)
	_map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_map_preview)

	var map_row := HBoxContainer.new()
	map_row.add_theme_constant_override("separation", 8)
	right.add_child(map_row)
	for m: Dictionary in MapCatalog.MAPS:
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(137, 62)
		b.pressed.connect(_on_map_pressed.bind(String(m["id"])))
		map_row.add_child(b)
		_map_buttons.append(b)

	var opts := HBoxContainer.new()
	opts.add_theme_constant_override("separation", 8)
	right.add_child(opts)
	_bots_label = UiKit.label("Bots", UiKit.BODY, UiKit.SOFT)
	opts.add_child(_bots_label)
	for d: int in 3:
		var b := Button.new()
		b.text = BotPlayer.difficulty_name(d)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(98, 50)
		b.add_theme_font_size_override("font_size", UiKit.BODY)
		b.pressed.connect(_set_difficulty.bind(d))
		opts.add_child(b)
		_difficulty_buttons.append(b)
	var sizes := HBoxContainer.new()
	sizes.add_theme_constant_override("separation", 8)
	right.add_child(sizes)
	sizes.add_child(UiKit.label("Bolas de cada lado", UiKit.BODY, UiKit.SOFT))
	for n: int in OnlineScreen.BALLS:
		_size_buttons.append(_small_toggle(sizes, str(n), 64, func() -> void:
			_match_balls[_room_mode] = n
			refresh_modes()))
	_places_row = HBoxContainer.new()
	_places_row.add_theme_constant_override("separation", 8)
	sizes.add_child(_places_row)
	_places_row.add_child(UiKit.label("  Vagas", UiKit.BODY, UiKit.SOFT))
	for n: int in [4, 8]:
		_place_buttons.append(_small_toggle(_places_row, str(n), 64, func() -> void:
			_places = n
			refresh_modes()))
	var pace := HBoxContainer.new()
	pace.add_theme_constant_override("separation", 8)
	right.add_child(pace)
	pace.add_child(UiKit.label("Modo", UiKit.BODY, UiKit.SOFT))
	for i: int in CardPace.CHOICES.size():
		var b := Button.new()
		b.text = CardPace.CHOICES[i]
		UiKit.tip(b, CardPace.ABOUT[i])
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(98, 50)
		b.add_theme_font_size_override("font_size", UiKit.BODY)
		b.pressed.connect(_set_pace.bind(i))
		pace.add_child(b)
		_pace_buttons.append(b)
	_power_button = UiKit.paint(UiKit.button("", func() -> void: _power_picker.open(), Vector2(0, 50)), UiKit.BLUE)
	_power_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_power_button.add_theme_font_size_override("font_size", UiKit.BODY)
	_deck_button = UiKit.paint(UiKit.button("Deck", func() -> void: deck_screen.open(), Vector2(92, 50)), UiKit.BLUE)
	_deck_button.add_theme_font_size_override("font_size", UiKit.BODY)
	pace.add_child(_deck_button)
	pace.add_child(_power_button)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	box.add_child(foot)
	foot.add_child(UiKit.paint(UiKit.button("Voltar", func() -> void:
		_room.visible = false
		_open_solo(), Vector2(170, 64)), UiKit.GRAY))
	_go = UiKit.primary(UiKit.button("Começar partida", func() -> void: _start(_room_mode), Vector2(0, 64)))
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_go)
	return w["dim"]


func _small_toggle(row: Control, text: String, width: float, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(width, 50)
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	b.pressed.connect(cb)
	row.add_child(b)
	return b


## Monta uma partida do Solo (`SOLO_MODES`).
func open_room(mode: String) -> void:
	_room_mode = mode
	_close_menus()
	_room.visible = true
	_set_difficulty(_difficulty)
	refresh_modes()


func _set_pace(i: int) -> void:
	profile.cards_on = i == 1
	profile.save()
	refresh_modes()


## Lista de quem vai jogar, na mesma ordem e com os mesmos nomes da partida.
func _refresh_room_players() -> void:
	UiKit.clear(_room_players)
	var others: Array[int] = CharacterPresets.others(profile.worn_character())
	var bot_note: String = "Bot %s" % BotPlayer.difficulty_name(_difficulty).to_lower()
	var list: Array[Dictionary] = [{"name": profile.name, "note": "Nível %d" % profile.level, "look": profile.look(), "side": 0}]
	match _room_mode:
		"local_2p":
			list[0]["name"] = "Jogador 1"
			list[0]["note"] = "Neste aparelho"
			list.append({"name": "Jogador 2", "note": "Neste aparelho", "look": CharacterPresets.get_look(others[0]), "side": 1})
		"cup":
			for i: int in _places - 1:
				list.append({"name": CharacterPresets.PRESETS[others[i]]["name"], "note": bot_note, "look": CharacterPresets.get_look(others[i]), "side": 1})
		"2v2_bots":
			for i: int in 3:
				list.append({"name": CharacterPresets.PRESETS[others[i]]["name"], "note": bot_note, "look": CharacterPresets.get_look(others[i]), "side": (i + 1) % 2})
		_:
			list.append({"name": CharacterPresets.PRESETS[others[0]]["name"], "note": bot_note, "look": CharacterPresets.get_look(others[0]), "side": 1})
	var small: bool = list.size() > 4
	_room_players.add_theme_constant_override("separation", 4 if small else 10)
	for p: Dictionary in list:
		var line := UiKit.panel(UiKit.PANEL_DARK, 14, 2 if small else 8)
		var accent: Color = UiKit.ORANGE if int(p["side"]) == 0 else UiKit.BLUE.lightened(0.2)
		var sb := line.get_theme_stylebox("panel") as StyleBoxFlat
		sb.border_color = accent
		_room_players.add_child(line)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		line.add_child(row)
		var face := Portrait.new(40 if small else 68)
		row.add_child(face)
		face.set_look(p["look"])
		var texts: BoxContainer = HBoxContainer.new() if small else VBoxContainer.new()
		texts.alignment = BoxContainer.ALIGNMENT_BEGIN if small else BoxContainer.ALIGNMENT_CENTER
		texts.add_theme_constant_override("separation", 12 if small else 0)
		row.add_child(texts)
		texts.add_child(UiKit.label(p["name"], UiKit.H3))
		texts.add_child(UiKit.label(("Time %s • " % ["A", "B"][int(p["side"])] if _room_mode == "2v2_bots" else "") + String(p["note"]), UiKit.BODY, UiKit.SOFT))


## Atualiza a história, a sala, mapas liberados e o botão de cartas.
func refresh_modes() -> void:
	if profile == null:
		return
	var fights: int = Story.playable()
	var at: int = mini(profile.story_step, fights)
	_story_button.text = "Continuar história" if at > 0 and at < fights else "Modo história"
	if at < fights:
		var where: Dictionary = Story.locate(at)
		_story_note.text = "Ato %d: %s  •  %d de %d vitórias" % [int(where["act"]) + 1, Story.act_of(at)["name"], at, fights]
	else:
		_story_note.text = "Ato %d completo  •  o próximo vem em breve" % Story.OPEN_ACTS
	for i: int in _map_buttons.size():
		var m: Dictionary = MapCatalog.MAPS[i]
		var open: bool = profile.has_map(m["id"])
		_map_buttons[i].text = m["name"] if open else "%s\n%d moedas" % [m["name"], m["price"]]
		_map_buttons[i].icon = null if open else GameIcon.texture("coins")
		_map_buttons[i].add_theme_constant_override("icon_max_width", 26)
		_map_buttons[i].add_theme_font_size_override("font_size", UiKit.BODY if open else 14)
		_map_buttons[i].modulate = Color.WHITE if open else Color(0.78, 0.77, 0.85)
		_map_buttons[i].set_pressed_no_signal(profile.map == m["id"])
	_map_preview.texture = load("res://assets/ui/maps/%s.png" % profile.map)
	for i: int in _pace_buttons.size():
		_pace_buttons[i].set_pressed_no_signal(profile.cards_on == (i == 1))
	menu.refresh(profile)
	_deck_button.visible = profile.cards_on
	_deck_button.text = "Deck" if Deck.is_closed(profile.deck_in(false)) else "Deck %d/%d" % [profile.deck_in(false).size(), Deck.MIN_SIZE]
	_power_button.visible = profile.cards_on
	_power_button.text = "Poder: %s" % CardLibrary.get_card(profile.power_in(false)).title
	for i: int in _size_buttons.size():
		_size_buttons[i].set_pressed_no_signal(OnlineScreen.BALLS[i] == int(_match_balls.get(_room_mode, 7)))
	_place_buttons[0].set_pressed_no_signal(_places == 4)
	_place_buttons[1].set_pressed_no_signal(_places == 8)
	_places_row.visible = _room_mode == "cup"
	_room_title.text = SOLO_MODES.get(_room_mode, "Lado a lado")
	_go.text = "Começar campeonato" if _room_mode == "cup" else "Começar partida"
	if _room.visible:
		_refresh_room_players()
		for b: Button in _difficulty_buttons:
			b.visible = _room_mode != "local_2p"
		_bots_label.visible = _room_mode != "local_2p"


func _on_map_pressed(id: String) -> void:
	if not profile.has_map(id):
		var m: Dictionary = MapCatalog.get_map(id)
		refresh_modes() # solta o botão: ainda não é seu
		if profile.coins < int(m["price"]):
			toast("%s: chegue ao nível %d ou junte %d moedas" % [m["name"], m["level"], m["price"]], "bad")
			return
		confirm("Comprar %s por %d moedas? Ele também libera de graça no nível %d." % [m["name"], m["price"], m["level"]], "Comprar", func() -> void:
			if profile.buy_map(id):
				toast("%s é seu!" % m["name"], "good")
				if audio:
					audio.play("chips", 0.8)
				_use_map(id), "Agora não", true)
		return
	_use_map(id)


func _use_map(id: String) -> void:
	profile.map = id
	profile.save()
	refresh_profile()
	refresh_modes()
	map_changed.emit()


func _mode_card(icon: String, title: String, desc: String, cb: Callable) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(270, 190)
	UiKit.tile(b, false)
	b.pressed.connect(cb)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var ic := GameIcon.new(icon, GameIcon.GOLD if icon in ["trophy", "pass"] else GameIcon.WHITE)
	ic.custom_minimum_size = Vector2(84, 84)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(ic)
	var t := UiKit.label(title, UiKit.H2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	var d := UiKit.label(desc, UiKit.BODY, UiKit.SOFT)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(d)
	return b


func _start(mode: String) -> void:
	if profile.cards_on and not deck_ready():
		return
	_close_menus()
	_room.visible = false
	start_requested.emit(mode, _difficulty, int(_match_balls.get(mode, 7)), _places)


func _set_difficulty(d: int) -> void:
	_difficulty = d
	for i: int in _difficulty_buttons.size():
		_difficulty_buttons[i].set_pressed_no_signal(i == d)
	if _room.visible:
		_refresh_room_players()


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
	box.add_child(UiKit.header("Personalizar", "wardrobe"))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var big := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
	row.add_child(big)
	_custom_portrait = Portrait.new(260, true)
	_custom_portrait.drag_to_turn = true
	UiKit.tip(_custom_portrait, "Arraste para girar. Dois cliques: de frente")
	big.add_child(_custom_portrait)

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	# Personagens da história: cada um abre quando é vencido (pedido do dono). O primeiro é o
	# que a pessoa monta nas outras abas.
	var grid := GridContainer.new()
	grid.columns = 7 # em duas fileiras: com três, a janela passa da altura da tela
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 8)
	right.add_child(grid)
	_char_buttons.clear()
	_char_ids.clear()
	for id: String in [""] + PlayerProfile.heroes():
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(96, 112)
		var p := Portrait.new(82)
		p.position = Vector2(7, 4)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(p)
		var cap := UiKit.label("Montar" if id == "" else Story.short_name(id), UiKit.CAPTION)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cap.position = Vector2(0, 88)
		cap.size = Vector2(96, 20)
		cap.clip_text = true
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cap)
		var lock := GameIcon.new("lock", UiKit.TEXT)
		lock.position = Vector2(32, 26)
		lock.size = Vector2(32, 32)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.name = "Lock"
		b.add_child(lock)
		b.set_meta("portrait", p)
		var mark := UiKit.check_mark(24.0)
		mark.offset_top -= 20.0
		mark.offset_bottom -= 20.0
		b.add_child(mark)
		b.set_meta("check", mark)
		b.pressed.connect(func() -> void: _pick_hero(id))
		grid.add_child(b)
		_char_buttons.append(b)
		_char_ids.append(id)
	_hero_info = UiKit.text("", UiKit.BODY, 600, UiKit.SOFT)
	right.add_child(_hero_info)

	right.add_child(UiKit.label("Nome", UiKit.H3, UiKit.YELLOW))
	var name_edit := LineEdit.new()
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(300, 46)
	name_edit.name = "NameEdit"
	name_edit.text_changed.connect(func(t: String) -> void:
		profile.name = t.strip_edges() if t.strip_edges() != "" else "Jogador"
		_profile_updated())
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	right.add_child(name_row)
	name_row.add_child(name_edit)
	if OS.has_feature("web") and DisplayServer.is_touchscreen_available():
		# No navegador do celular o jogo não consegue abrir o teclado: a pergunta do navegador abre
		name_edit.editable = false
		name_edit.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_row.add_child(UiKit.paint(UiKit.button("Digitar nome", _ask_name, Vector2(170, 46)), UiKit.BLUE))

	# Abas: o personagem (acima), as roupas e os acessórios trocam o lado direito
	var page_char: Control = right
	var page_body := _build_body_page()
	var page_clothes := _build_clothes_page()
	var page_acc := _build_accessories_page()
	row.add_child(page_body)
	row.add_child(page_clothes)
	row.add_child(page_acc)
	var page_gear := _build_gear_page()
	row.add_child(page_gear)
	var pages: Array[Control] = [page_char, page_body, page_clothes, page_acc, page_gear]
	_custom_pages = pages
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	box.add_child(tabs)
	_custom_tabs.clear()
	for i: int in pages.size():
		var t: String = ["Personagens", "Roupas", "Cores", "Acessórios", "Taco e mesa"][i]
		var tb := UiKit.button(t, func() -> void: _show_custom_page(i), Vector2(132, 44))
		tb.add_theme_font_size_override("font_size", UiKit.BODY)
		tabs.add_child(tb)
		_custom_tabs.append(tb)
	_show_custom_page(0)
	tabs.add_child(UiKit.label("Em breve:", UiKit.BODY, UiKit.SOFT))
	for t: String in ["Ambientes"]:
		var soon := UiKit.button(t, _soon, Vector2(132, 44))
		soon.add_theme_font_size_override("font_size", UiKit.BODY)
		soon.modulate.a = 0.65
		tabs.add_child(soon)
	var done := UiKit.primary(UiKit.button("Pronto", _close_customize, Vector2(180, 54)))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.add_theme_font_size_override("font_size", UiKit.H2)
	box.add_child(done)
	return dim



# --- roupas e acessórios (game/character_kit.gd) --------------------------------

## Aba Roupas (era "Corpo"; nome do dono): o corpo de cada modelo, que é a roupa, e a cabeça,
## numerados e sem nome de ninguém, numa grade com a foto só do corpo ou só da cabeça.
func _build_body_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.custom_minimum_size = Vector2(600, 0)
	var list := _inventory_scroll(page)
	list.add_child(UiKit.label("Roupa", UiKit.H3, UiKit.YELLOW))
	_body_flow = _tile_flow(list)
	list.add_child(UiKit.label("Cabeça", UiKit.H3, UiKit.YELLOW))
	_head_flow = _tile_flow(list)
	return page


## Aba Cores (era "Roupas"; nome do dono): cor da blusa, da calça, da pele e do cabelo.
func _build_clothes_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.custom_minimum_size = Vector2(600, 0)
	var list := _inventory_scroll(page)
	list.add_child(UiKit.text("Enquanto você escolhe as cores, o boneco tira o chapéu (e os óculos ou a barba, nos olhos e na boca).", UiKit.BODY, 600, UiKit.SOFT))
	var named := func(table: Dictionary) -> Array:
		var out: Array = []
		for id: String in table:
			out.append([id, CharacterKit.tone_color(table, id), String(table[id][2])])
		return out
	var listed := func(colors: Array[String], label: String) -> Array:
		var out: Array = []
		for n: int in colors.size():
			out.append([colors[n], Color.html(colors[n]), "%s %d" % [label, n + 1]])
		return out
	var kinds: Array = [
		["skin_tone", "Pele", named.call(CharacterKit.SKIN_TONES)],
		["hair", "Cabelo", named.call(CharacterKit.HAIR_TONES)],
		["eyes", "Olhos", listed.call(CharacterKit.EYE_COLORS, "Olhos")],
		["mouth", "Boca", listed.call(CharacterKit.MOUTH_COLORS, "Boca")],
		["shirt", "Blusa", listed.call(CharacterKit.COLORS, "Blusa")],
		["legs", "Calça", listed.call(CharacterKit.COLORS, "Calça")],
		["shoes", "Tênis", listed.call(CharacterKit.COLORS, "Tênis")],
	]
	for kind: Array in kinds:
		list.add_child(UiKit.label(kind[1], UiKit.H3, UiKit.YELLOW))
		var grid := GridContainer.new()
		grid.columns = 10
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		list.add_child(grid)
		# "Original" do mesmo tamanho das outras amostras (pedido do dono)
		var orig := _outfit_button(kind[0], "", "", SWATCH, UiKit.GRAY)
		var mark := UiKit.label("Orig.", UiKit.SMALL, Color.WHITE)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		orig.add_child(mark)
		UiKit.tip(orig, "Original: a cor do próprio modelo")
		grid.add_child(orig)
		for c: Array in kind[2]:
			var sw := _outfit_button(kind[0], c[0], "", SWATCH, c[1])
			UiKit.tip(sw, c[2])
			grid.add_child(sw)
	return page


## Aba Acessórios: o inventário, com a foto de cada peça em grade por lugar (pedido do dono).
## Um clique veste; clicar na que está no corpo tira. As da loja que faltam comprar aparecem
## com cadeado e as de um ato fechado nem aparecem.
func _build_accessories_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	page.custom_minimum_size = Vector2(600, 0)
	var list := _inventory_scroll(page)
	for slot: String in CharacterKit.OUTFIT_SLOTS:
		if not ShopCatalog.has_choices(slot):
			continue # só tem peça de um ato que ainda não abriu
		list.add_child(UiKit.label(CharacterKit.SLOT_TITLES[slot], UiKit.H3, UiKit.YELLOW))
		_slot_flows[slot] = _tile_flow(list)
	page.add_child(_shop_link("Mais peças na loja", 1))
	return page


## Aba Taco e mesa: o mesmo inventário, com os tacos e as mesas.
func _build_gear_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	page.custom_minimum_size = Vector2(600, 0)
	var list := _inventory_scroll(page, 330.0)
	for slot: String in ["cue", "table"]:
		list.add_child(UiKit.label("Taco" if slot == "cue" else "Mesa", UiKit.H3, UiKit.YELLOW))
		_slot_flows[slot] = _tile_flow(list)
	page.add_child(UiKit.text("A mesa vale nas suas partidas. No online, vale a de quem criou a sala.", UiKit.BODY, 560, UiKit.SOFT))
	page.add_child(_shop_link("Mais tacos e mesas na loja", 0))
	return page


func _shop_link(text: String, tab: int) -> Button:
	var b := UiKit.paint(UiKit.button(text, func() -> void: open_shop(tab), Vector2(0, 46)), UiKit.BLUE)
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return b


## Lista que rola dentro da aba (a janela não passa da altura da tela).
func _inventory_scroll(page: Control, height: float = 390.0) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, height)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


func _tile_flow(list: Control) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	list.add_child(flow)
	return flow


## O que cada lugar mostra no inventário: o livre, o comprado e, trancado, o que a loja já vende.
## Peça de um ato que ainda não abriu fica de fora, para não contar quem vem (pedido do dono).
func _inventory_ids(slot: String) -> Array[String]:
	var out: Array[String] = []
	for id: String in {"cue": CueModels.SKINS.keys(), "table": TableSkins.SKINS.keys()}.get(slot, CharacterKit.OUTFIT_SLOTS.get(slot, [])):
		if id == "":
			continue
		var it: Dictionary = ShopCatalog.find(id)
		if it.is_empty() or ShopCatalog.fight_of(it["owner"]) < Story.playable():
			out.append(id)
	return out


## Refaz as grades da aba que abriu: assim entra o que foi comprado ou liberado na história.
## As fotos ficam guardadas (ShopThumbs), então só a primeira vez demora.
func _fill_inventory() -> void:
	if _thumbs == null:
		_thumbs = ShopThumbs.new()
		add_child(_thumbs)
	_thumbs.cancel()
	_item_tiles.clear()
	for slot: String in _slot_flows:
		var flow: HFlowContainer = _slot_flows[slot]
		for c: Node in flow.get_children():
			c.queue_free()
		if not flow.is_visible_in_tree():
			continue
		flow.add_child(_item_tile(slot, ""))
		for id: String in _inventory_ids(slot):
			flow.add_child(_item_tile(slot, id))
	for pair: Array in [[_body_flow, "@body"], [_head_flow, "@head"]]:
		var flow: HFlowContainer = pair[0]
		for c: Node in flow.get_children():
			c.queue_free()
		if not flow.is_visible_in_tree():
			continue
		for n: int in CharacterPresets.PRESETS.size():
			flow.add_child(_item_tile(pair[1], str(n)))
	_refresh_outfit_buttons()


## O item que a foto mostra: peças, tacos e mesas são os da loja; corpo e cabeça são um
## personagem pronto (só para a foto).
## Corpo e cabeça usam "@body" e "@head": "body" já é o lugar da Barriga e da Lâmina nos
## Acessórios (com o mesmo nome, elas viravam "Corpo 1" e trocavam o corpo).
func _tile_item(slot: String, id: String) -> Dictionary:
	match slot:
		"@body", "@head":
			var look: Dictionary = CharacterPresets.get_look(int(id))
			look.erase("outfit")
			return {"id": "look_%s_%s" % [slot, id], "type": ShopStage.LOOK, "look": look, "only": slot.substr(1), "frame": "face" if slot == "@head" else "torso"}
		"cue":
			return {"id": id, "type": ShopCatalog.CUE}
		"table":
			return {"id": id, "type": ShopCatalog.TABLE}
	return {"id": id, "type": ShopCatalog.PART}


func _tile_name(slot: String, id: String) -> String:
	return Hud.tile_name(slot, id)


static func tile_name(slot: String, id: String) -> String:
	match slot:
		"@body":
			return "Roupa %d" % (int(id) + 1)
		"@head":
			return "Cabeça %d" % (int(id) + 1)
	if id == "":
		return {"cue": "Taco comum", "table": "A do lugar"}.get(slot, "Nada")
	return CharacterKit.SLOT_NAMES.get(id, ShopCatalog.find(id).get("name", id))


const TILE := Vector2(108, 96)


func _item_tile(slot: String, id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = TILE if slot != "@head" and slot != "@body" else Vector2(82, 82)
	var name := _tile_name(slot, id)
	UiKit.tip(b, name)
	if id == "":
		var t := UiKit.label(name, UiKit.BODY)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(t)
	else:
		var photo := TextureRect.new()
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if slot in ["@head", "@body"] else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
		photo.clip_contents = true
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(photo)
		_thumbs.fill(_tile_item(slot, id), photo)
		if slot in ["@head", "@body"]:
			var num := UiKit.label(str(int(id) + 1), UiKit.BODY)
			num.position = Vector2(6, 2)
			num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(num)
		else:
			var lock := GameIcon.new("lock", UiKit.TEXT)
			lock.size = Vector2(30, 30)
			lock.position = (b.custom_minimum_size - lock.size) * 0.5
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock.name = "Lock"
			b.add_child(lock)
	var mark := UiKit.check_mark(24.0)
	b.add_child(mark)
	b.set_meta("check", mark)
	b.pressed.connect(func() -> void: _tap_tile(slot, id))
	_item_tiles["%s|%s" % [slot, id]] = b
	return b


func _worn_in(slot: String) -> String:
	return Hud.worn_in(slot, profile.character, profile.outfit)


## O que está no corpo agora, no lugar do inventário (puro, para o teste).
static func worn_in(slot: String, character: int, outfit: Dictionary) -> String:
	match slot:
		"@body":
			return str(character)
		"@head":
			var models: Array[String] = []
			for p: Dictionary in CharacterPresets.PRESETS:
				models.append(p["model"])
			return str(models.find(Hud.worn_head(character, outfit)))
	return str(outfit.get(slot, ""))


func _tap_tile(slot: String, id: String) -> void:
	var r: Dictionary = Hud.tile_change(slot, id, profile.character, profile.outfit, profile.owns)
	if r["shop"]:
		open_shop(0 if slot in ["cue", "table"] else 1) # trancado: a loja vende
		return
	profile.character = r["character"]
	profile.outfit = CharacterKit.sanitize(r["outfit"])
	_profile_updated()


## O clique num quadro do inventário: devolve o corpo e as peças novos, ou "shop" quando falta
## comprar. Clicar no que já está no corpo tira. Puro, para o teste (tests/shop_tests.gd).
static func tile_change(slot: String, id: String, character: int, outfit: Dictionary, owns: Callable) -> Dictionary:
	var o: Dictionary = outfit.duplicate()
	var ch: int = character
	match slot:
		"@body":
			var head: String = Hud.worn_head(character, outfit)
			ch = int(id)
			if head == String(CharacterPresets.PRESETS[ch]["model"]):
				o.erase("head")
			else:
				o["head"] = head
		"@head":
			var model: String = CharacterPresets.PRESETS[int(id)]["model"]
			if model == String(CharacterPresets.PRESETS[ch]["model"]):
				o.erase("head")
			else:
				o["head"] = model
		_:
			if id != "" and not owns.call(id):
				return {"shop": true, "character": ch, "outfit": o}
			if id == "" or id == worn_in(slot, character, outfit):
				o.erase(slot)
			else:
				o[slot] = id
	return {"shop": false, "character": ch, "outfit": o}


func _worn_head() -> String:
	return Hud.worn_head(profile.character, profile.outfit)


## O modelo da cabeça que está no corpo agora.
static func worn_head(character: int, outfit: Dictionary) -> String:
	var head: String = str(outfit.get("head", ""))
	return head if head != "" else String(CharacterPresets.PRESETS[character]["model"])


## Um botão de roupa: com texto ("Original") ou só a cor (amostra).
func _outfit_button(slot: String, value: String, text: String, min_size: Vector2, swatch: Color = Color.WHITE) -> Button:
	var b := UiKit.button(text, func() -> void: _set_outfit(slot, value), min_size)
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	b.set_meta("swatch", swatch)
	_outfit_buttons["%s|%s" % [slot, value]] = b
	return b


func _set_outfit(slot: String, value: String) -> void:
	_color_focus = slot
	if value == "":
		profile.outfit.erase(slot)
	else:
		profile.outfit[slot] = value
	profile.outfit = CharacterKit.sanitize(profile.outfit)
	_profile_updated()


func _refresh_outfit_buttons() -> void:
	for key: String in _outfit_buttons:
		var b: Button = _outfit_buttons[key]
		var parts: PackedStringArray = key.split("|")
		var chosen: bool = str(profile.outfit.get(parts[0], "")) == parts[1]
		if b.text == "":
			# Amostra de cor: borda branca grossa na escolhida
			var sb := StyleBoxFlat.new()
			sb.bg_color = b.get_meta("swatch", Color.WHITE)
			sb.set_corner_radius_all(10)
			sb.set_border_width_all(4 if chosen else 2)
			sb.border_color = UiKit.ORANGE if chosen else UiKit.EDGE
			for s: String in ["normal", "hover", "pressed", "focus"]:
				b.add_theme_stylebox_override(s, sb)
		else:
			UiKit.tab(b, chosen)
	for key: String in _item_tiles:
		var tile: Button = _item_tiles[key]
		if not is_instance_valid(tile):
			continue
		var parts: PackedStringArray = key.split("|")
		var worn: bool = _worn_in(parts[0]) == parts[1]
		var locked: bool = parts[1] != "" and not parts[0] in ["@body", "@head"] and not profile.owns(parts[1])
		UiKit.tile(tile, worn, locked)
		(tile.get_meta("check") as Control).visible = worn
		if tile.has_node("Lock"):
			(tile.get_node("Lock") as Control).visible = locked
		for c: Node in tile.get_children():
			if c is TextureRect:
				(c as TextureRect).modulate = Color(0.35, 0.33, 0.4) if locked else Color.WHITE
		UiKit.tip(tile, _tile_name(parts[0], parts[1]) + (" (na loja)" if locked else ""))


## As abas ficam no mesmo lugar em todas as páginas: todas ganham a altura da maior (antes a
## janela, centrada, mudava de altura e os botões subiam e desciam).
func _same_page_height() -> void:
	if _pages_height > 0.0:
		return
	for p: Control in _custom_pages:
		_pages_height = maxf(_pages_height, p.get_combined_minimum_size().y)
	_pages_height += 8.0 # folga: o texto do personagem da história pode ganhar uma linha
	for p: Control in _custom_pages:
		p.custom_minimum_size.y = _pages_height


## Corpo, Roupas e Acessórios só valem para o personagem montado: os da história são prontos.
func _show_custom_page(i: int) -> void:
	_same_page_height()
	var locked: bool = profile != null and profile.hero_ready() and i in [1, 2, 3]
	if locked:
		i = 0
	for j: int in _custom_pages.size():
		_custom_pages[j].visible = j == i
		var off: bool = profile != null and profile.hero_ready() and j in [1, 2, 3]
		UiKit.tab(_custom_tabs[j], j == i)
		_custom_tabs[j].modulate.a = 0.4 if off else 1.0
		UiKit.tip(_custom_tabs[j], "Personagem da história: só o taco e a mesa mudam" if off else "")
	_color_focus = ""
	if profile != null:
		_fill_inventory()
		_custom_portrait.set_look(_preview_look())


func _pick_hero(id: String) -> void:
	if id != "" and not profile.hero_open(id):
		_refresh_customize() # trancado: o botão não fica marcado
		return
	profile.hero = id
	_profile_updated()
	for j: int in _custom_pages.size():
		if _custom_pages[j].visible:
			_show_custom_page(j)


func _refresh_heroes() -> void:
	for i: int in _char_buttons.size():
		var id: String = _char_ids[i]
		var b: Button = _char_buttons[i]
		var open: bool = id == "" or profile.hero_open(id)
		var on: bool = id == (profile.hero if profile.hero_ready() else "")
		b.button_pressed = on
		UiKit.tile(b, on, not open)
		(b.get_meta("check") as Control).visible = on
		var p: Portrait = b.get_meta("portrait")
		p.set_look(profile.custom_look() if id == "" else profile.hero_look(id))
		p.modulate = Color.WHITE if open else Color(0.12, 0.1, 0.16)
		(b.get_node("Lock") as Control).visible = not open
		if id == "":
			UiKit.tip(b, "O seu personagem: troque cabeça, roupa e peças nas outras abas")
		elif open:
			UiKit.tip(b, Story.PEOPLE[id]["name"])
		else:
			UiKit.tip(b, "Vença %s na história para liberar" % Story.short_name(id))
	if _hero_info == null:
		return
	if profile.hero_ready():
		_hero_info.text = "Jogando como %s. Personagem da história vem pronto: dá para trocar só o taco e a mesa." % Story.PEOPLE[profile.hero]["name"]
	else:
		_hero_info.text = "Vença os personagens da história para jogar com eles. Em \"Montar\", você troca cabeça, roupa e peças."


func _ask_name() -> void:
	var typed: Variant = JavaScriptBridge.eval("prompt('Qual é o seu nome?', %s)" % JSON.stringify(profile.name), true)
	if typed is String and (typed as String).strip_edges() != "":
		profile.name = (typed as String).strip_edges().left(16)
		_profile_updated()


func _refresh_customize() -> void:
	if profile == null:
		return
	_refresh_heroes()
	_custom_portrait.set_look(_preview_look())
	_refresh_outfit_buttons()
	var edit: LineEdit = _custom.find_child("NameEdit", true, false)
	if edit and edit.text != profile.name:
		edit.text = profile.name


## O boneco grande. Na aba Cores ele tira o chapéu, que esconde o cabelo, e, nos olhos e na boca,
## o que vai no rosto (óculos escuros, barba): a cor nova aparece de verdade. Só na tela.
func _preview_look() -> Dictionary:
	var look: Dictionary = profile.look()
	if _custom_pages.size() < 3 or not _custom_pages[2].visible or profile.hero_ready():
		return look
	look = preview_without(look, _color_focus)
	return look


static func preview_without(look: Dictionary, focus: String) -> Dictionary:
	var out: Dictionary = look.duplicate(true)
	var outfit: Dictionary = out.get("outfit", {})
	outfit.erase("hat")
	if focus in ["eyes", "mouth"]:
		outfit.erase("face")
	out["outfit"] = outfit
	return out


func _profile_updated() -> void:
	profile.save()
	_refresh_customize()
	refresh_profile()
	profile_changed.emit()


func refresh_profile() -> void:
	if profile == null:
		return
	menu.refresh(profile)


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

	_guard_border = GuardBorder.new()
	root.add_child(_guard_border)

	# Placar do guia: rosto, nome, bolas que faltam, cartas e giz de cada lado, e os pontos no meio
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 10
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	root.add_child(top)
	var board := HBoxContainer.new()
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	board.add_theme_constant_override("separation", 6)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(board)
	for side: int in 2:
		if side == 1:
			board.add_child(_build_score_box())
		_sides.append(SideCard.new(side))
		board.add_child(_sides[side])
	_turn_box = _pill(16)
	top.add_child(_turn_box)
	var turn_row := _turn_box.get_child(0) as HBoxContainer
	_turn_label = UiKit.label("", UiKit.H2)
	_turn_label.add_theme_font_override("font", UiKit.font(700))
	turn_row.add_child(_turn_label)
	_groups_label = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	turn_row.add_child(_groups_label)

	# Mensagem ("Boa! Joga de novo.")
	_message_box = _pill(20)
	_message_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_message_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_message_box.offset_top = MESSAGE_TOP
	(_message_box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.ORANGE
	_message_label = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	_message_box.get_child(0).add_child(_message_label)
	_message_box.visible = false
	root.add_child(_message_box)

	# Ajuda dos controles: aparece quando muda e some sozinha
	_help_box = UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	_help_box.position = Vector2(12, 12)
	_help_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_lines = VBoxContainer.new()
	_help_lines.add_theme_constant_override("separation", 3)
	_help_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_help_box.add_child(_help_lines)
	root.add_child(_help_box)

	# Barra de força na direita. À esquerda dela, de -172 a -112, fica livre para o ângulo do taco.
	_power_bar = PowerBar.new()
	_power_bar.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_power_bar.offset_left = -90
	_power_bar.offset_right = -30
	_power_bar.offset_top = -200
	_power_bar.offset_bottom = 160
	_power_bar.power_drag.connect(func(p: float) -> void: power_drag.emit(p))
	_power_bar.power_release.connect(func(p: float) -> void: power_release.emit(p))
	root.add_child(_power_bar)

	# Efeito na branca, embaixo à esquerda
	var spin_box := UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	spin_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	spin_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	spin_box.offset_left = 24
	spin_box.offset_top = -14
	spin_box.offset_bottom = -14
	var spin_col := VBoxContainer.new()
	spin_col.add_theme_constant_override("separation", 4)
	spin_box.add_child(spin_col)
	var spin_title := UiKit.label("Efeito", UiKit.BODY, UiKit.YELLOW)
	spin_title.add_theme_font_override("font", UiKit.font(700))
	spin_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spin_col.add_child(spin_title)
	_spin_picker = SpinPicker.new()
	_spin_picker.spin_changed.connect(func(s: Vector2) -> void: spin_changed.emit(s))
	spin_col.add_child(_spin_picker)
	_spin_box = spin_box
	root.add_child(spin_box)

	# Botão de pausa/menu no canto superior direito
	var pause := IconButton.new("pause", 60)
	pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause.offset_left = -84
	pause.offset_right = -24
	pause.offset_top = 20
	pause.offset_bottom = 80
	UiKit.tip(pause, "Pausar (Esc)")
	pause.pressed.connect(set_paused.bind(true))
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
	var view := IconButton.new("camera", 68)
	_view_button = view
	UiKit.tip(view, "Trocar câmera (V)")
	view.pressed.connect(func() -> void: view_toggle_requested.emit())
	buttons.add_child(view)
	var chat := IconButton.new("chat", 68)
	UiKit.tip(chat, "Chat (em breve)")
	chat.pressed.connect(_soon)
	buttons.add_child(chat)

	# Barra de poder, em cima do efeito da branca
	_power_meter = PowerMeter.new()
	_power_meter.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_power_meter.position = Vector2(24, -290)
	_power_meter.pressed.connect(func() -> void: power_use_requested.emit())
	_power_meter.visible = false
	# Só no fim do quadro: a barra costuma encher junto com a troca de vez, e a faixa da vez interrompia a
	# cena recém-aberta. Ela voltava depois, com o som tocando de novo
	_power_meter.filled.connect(func(id: String) -> void:
		_announce(func() -> void: power_scene.open_ready(id, _power_meter.spot() - _root.global_position)), CONNECT_DEFERRED)
	root.add_child(_power_meter)

	_tags = NameTags.new()
	root.add_child(_tags)
	root.move_child(_tags, 1) # por baixo dos botões e do placar
	placer = CuePlacer.new()
	root.add_child(placer)
	root.move_child(placer, 2)
	ball_balloon = BallBalloon.new()
	root.add_child(ball_balloon)
	_effects = EffectsPanel.new()
	root.add_child(_effects)
	_partner = PartnerHand.new()
	root.add_child(_partner)
	_hand = HandView.new()
	_hand.process_mode = Node.PROCESS_MODE_PAUSABLE
	_hand.sell_requested.connect(func(i: int) -> void: card_sell_requested.emit(i))
	_hand.play_requested.connect(func(i: int) -> void: card_play_requested.emit(i))
	root.add_child(_hand)
	_play_notice = PlayNotice.new()
	_play_notice.finished.connect(_show_waiting_cards)
	_play_notice.opened.connect(func(play: Dictionary) -> void: play_shown.emit(play))
	root.add_child(_play_notice)
	power_scene = PowerScene.new()
	power_scene.finished.connect(_show_waiting_cards)
	power_scene.released.connect(func(play: Dictionary) -> void: play_shown.emit(play))
	power_scene.landed.connect(_power_meter.bump)
	root.add_child(power_scene)
	flights = CardFlights.new()
	root.add_child(flights)
	_turn_banner = TurnBanner.new()
	_turn_banner.finished.connect(_show_waiting_cards)
	_hand.announced.connect(_show_waiting_cards)
	root.add_child(_turn_banner)
	_watch_bar = HBoxContainer.new()
	_watch_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_watch_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_watch_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_watch_bar.offset_bottom = -20
	_watch_bar.add_theme_constant_override("separation", 12)
	_watch_bar.visible = false
	root.add_child(_watch_bar)
	var tag := UiKit.panel(UiKit.PANEL_DARK, 14, 12)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.add_child(UiKit.label("Você está assistindo", UiKit.H3, UiKit.SOFT))
	_watch_bar.add_child(tag)
	_other_table = UiKit.paint(UiKit.button("Ver outra mesa", func() -> void: table_requested.emit(), Vector2(190, 58)), UiKit.BLUE)
	_watch_bar.add_child(_other_table)
	_watch_bar.add_child(UiKit.primary(UiKit.button("Chave", func() -> void: cup_requested.emit(), Vector2(140, 58))))
	sync_overlay = SyncOverlay.new()
	sync_overlay.leave_requested.connect(func() -> void: menu_requested.emit())
	root.add_child(sync_overlay)
	return root


## Pastilha escura que se ajusta ao conteúdo. O primeiro filho é a linha onde ele entra.
func _pill(margin: int) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.flat(UiKit.PANEL_DARK, 14)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	sb.border_color = UiKit.EDGE
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	return p


## Meio do placar: "0 - 0" e o tempo embaixo.
func _build_score_box() -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", -4)
	box.custom_minimum_size.x = 112
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(row)
	for side: int in 2:
		var score := UiKit.label("0", UiKit.H1)
		score.add_theme_font_override("font", UiKit.font(700))
		_score_labels.append(score)
		row.add_child(score)
		if side == 0:
			row.add_child(UiKit.label("-", UiKit.H2, UiKit.MUTED))
	var clock_row := HBoxContainer.new()
	clock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	clock_row.add_theme_constant_override("separation", 5)
	clock_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(clock_row)
	var clock := GameIcon.new("clock", UiKit.SOFT)
	clock.custom_minimum_size = Vector2(16, 16)
	clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	clock_row.add_child(clock)
	_timer_label = UiKit.label("00:00", UiKit.BODY, UiKit.SOFT)
	clock_row.add_child(_timer_label)
	return p


# --- pausa -----------------------------------------------------------------------

func _build_pause() -> Control:
	var w := UiKit.window(0.65, 16)
	var box: VBoxContainer = w["box"]
	box.custom_minimum_size.x = 340
	box.add_child(UiKit.header("Pausado", "pause"))
	box.add_child(UiKit.primary(UiKit.button("Continuar", set_paused.bind(false), Vector2(0, 66))))
	box.add_child(UiKit.paint(UiKit.button("Configurações", _open_settings, Vector2(0, 58)), UiKit.GRAY))
	box.add_child(UiKit.paint(UiKit.button("Sair da partida", func() -> void: menu_requested.emit(), Vector2(0, 58)), UiKit.GRAY))
	return w["dim"]


## Abre ou fecha o menu de pausa. Quem para o jogo de verdade é o main.gd.
func set_paused(v: bool) -> void:
	if _pause.visible == v:
		return
	_pause.visible = v
	pause_changed.emit(v)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode == KEY_Q \
			and _power_meter.is_visible_in_tree() and _power_meter.is_ready_now() and not get_tree().paused:
		power_use_requested.emit()
		get_viewport().set_input_as_handled()


## Esc (ou o "voltar" do Android): fecha a janela de cima ou pausa a partida.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	if _settings.visible:
		_settings.visible = false
	elif dialogue.visible:
		dialogue.skip_all()
	elif update_notice.visible:
		update_notice.later()
	elif _asking != null:
		return
	elif _picker.visible:
		pocket_picked.emit(-1)
	elif _enemy_picker.visible:
		enemy_picked.emit(-1)
	elif _ball_picker.visible:
		balls_picked.emit([] as Array[int])
	elif _spin_window.is_open():
		_spin_window.close()
	elif _power_picker.is_open():
		_power_picker.close()
	elif deck_screen.is_open():
		deck_screen.close()
	elif profile_screen.is_open():
		profile_screen.close()
	elif cup_view.visible:
		cup_view.go_back()
	elif _game.visible and not _game_over.visible:
		set_paused(not _pause.visible)
	elif story_map.visible:
		story_map.go_back()
	elif shop.visible:
		shop.close()
	elif _custom.visible:
		_close_customize()
	elif online_screen.visible:
		online_screen.go_back()
	elif _room.visible:
		_room.visible = false
		_open_solo()
	elif _solo.visible:
		_open_modes()
	else:
		_close_menus()
	get_viewport().set_input_as_handled()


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
	_game_over_label = UiKit.label("", UiKit.H1, UiKit.YELLOW)
	_game_over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_game_over_label)
	_game_over_note = CoinText.new("", UiKit.H3, UiKit.SOFT)
	box.add_child(_game_over_note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_game_over_back = UiKit.paint(UiKit.button("Voltar ao lobby", func() -> void: game_over_closed.emit(), Vector2(230, 62)), UiKit.GRAY)
	row.add_child(_game_over_back)
	_game_over_button = UiKit.primary(UiKit.button("Revanche", func() -> void:
		if _can_rematch:
			start_requested.emit(_room_mode, _difficulty, int(_match_balls.get(_room_mode, 7)), _places)
		else:
			game_over_closed.emit(), Vector2(270, 62)))
	row.add_child(_game_over_button)
	return dim


# --- API usada pelo main.gd ------------------------------------------------------

func show_menu() -> void:
	_picker.close()
	_enemy_picker.close()
	_ball_picker.close()
	steal_picker.close()
	golden_vote.close()
	placer.close()
	set_paused(false)
	_room.visible = false
	run_screen.visible = false
	story_map.visible = false
	refresh_profile()
	_lobby.visible = true
	_game.visible = false
	_game_over.visible = false
	_close_menus()


## Que partida o botão "Revanche" pede de novo.
func set_rematch_mode(mode: String) -> void:
	_room_mode = mode


func show_game() -> void:
	deck_screen.close()
	_power_picker.close()
	online_screen.close()
	cup_view.visible = false
	_picker.close()
	_enemy_picker.close()
	_ball_picker.close()
	steal_picker.close()
	golden_vote.close()
	placer.close()
	set_paused(false)
	_room.visible = false
	run_screen.visible = false
	story_map.visible = false
	_clear_banners()
	sync_overlay.set_text("")
	_lobby.visible = false
	_close_menus()
	_custom.visible = false
	_game_over.visible = false
	_game.visible = true
	set_message("")


## Resultado. Com `rematch`, oferece revanche; sem, só continuar (Jornada).
func show_game_over(text: String, rematch: bool) -> void:
	_clear_banners()
	sync_overlay.set_text("")
	_can_rematch = rematch
	_game_over_back.text = "Voltar ao lobby"
	_game_over_button.text = "Revanche" if rematch else "Continuar"
	_game_over_back.visible = rematch
	var lines: PackedStringArray = text.split("\n")
	_game_over_label.text = "\n".join(lines.slice(0, 2))
	_game_over_note.write("\n".join(lines.slice(2)))
	_game_over.visible = true


## No torneio não há revanche: do resultado se vai para a chave.
func offer_cup() -> void:
	_game_over_button.text = "Ver a chave"
	_game_over_back.text = "Sair do %s" % cup_view.word()


func hide_game_over() -> void:
	_game_over.visible = false


## Só assistindo: mostra os botões de ver a chave e, se houver, de ir para outra mesa.
func set_watching(on: bool, other_tables: bool) -> void:
	_watch_bar.visible = on
	_other_table.visible = other_tables


## `looks` e `names`: para cada lado, a lista de quem joga (um, ou os dois da dupla).
func set_sides(looks: Array, names: Array) -> void:
	for side: int in 2:
		_sides[side].set_players(looks[side], names[side])


## Quem está na vez: acende o lado e, na dupla, o rosto e o nome dele.
func set_active_player(side: int, place: int, look: Dictionary) -> void:
	_turn_side = side
	_refresh_note()
	_sides[side].set_look(place, look)
	for s: int in 2:
		_sides[s].set_active(place if s == side else -1)


func set_tags(tags: Array[Dictionary]) -> void:
	var blocked: Array[Rect2] = _effects.rects()
	for box: Control in [_help_box, _message_box, _partner]:
		if box.is_visible_in_tree():
			blocked.append(box.get_global_rect())
	_tags.set_tags(tags, blocked)


## O mouse está sobre a mesa (e não em cima de um botão, painel ou carta)?
func is_over_table() -> bool:
	var over: Control = get_viewport().gui_get_hovered_control()
	return (over == null or over is TablePicker or over is CuePlacer) and _hand.hit(_hand.get_local_mouse_position()) < 0


## Quanto a mão de cartas ocupa, de baixo para cima, no meio da tela.
func hand_height(wide: float) -> float:
	return _hand.height_in(wide) if _hand.is_visible_in_tree() else 0.0


## Até onde, de baixo para cima, uma carta levantada segura o mouse (a barra de mira fica logo acima).
func set_hand_roof(height: float) -> void:
	_hand.roof = height


func set_partner(who: String, ids: Array[String], chalk: int) -> void:
	_partner.set_partner(who, ids, chalk)


func set_scores(a: int, b: int) -> void:
	_score_labels[0].text = str(a)
	_score_labels[1].text = str(b)


func set_timer(seconds: float) -> void:
	var s: int = int(seconds)
	_timer_label.text = "%02d:%02d" % [s / 60, s % 60]


const MESSAGE_TOP: float = 142.0

## Com o taco inclinado, o fundo da mesa sobe até embaixo do placar. Enquanto a pessoa mira de perto, o
## aviso da vez sai de lá (o cartão de quem joga já está aceso) e o grupo passa para esse cartão.
func set_clear_view(on: bool) -> void:
	if on == _clear_view:
		return
	_clear_view = on
	_turn_box.visible = not on
	_message_box.offset_top = MESSAGE_TOP - 44.0 if on else MESSAGE_TOP
	_message_box.reset_size()
	_refresh_note()


func _refresh_note() -> void:
	for side: int in 2:
		_sides[side].set_note(_short_note if _clear_view and side == _turn_side else "")


## De quem é a vez. `mine` deixa a pastilha laranja; `note` é o apoio ao lado, e `short`, o mesmo em
## poucas letras, para o cartão de quem joga.
func set_turn(text: String, note: String, mine: bool, short: String = "") -> void:
	_short_note = short
	_refresh_note()
	if text != _turn_label.text:
		_pulse_turn()
	_turn_label.text = text
	_groups_label.text = note
	_groups_label.visible = note != ""
	var sb := _turn_box.get_theme_stylebox("panel") as StyleBoxFlat
	sb.bg_color = UiKit.CHOSEN if mine else UiKit.PANEL_DARK
	sb.border_color = UiKit.ORANGE if mine else UiKit.EDGE
	_groups_label.add_theme_color_override("font_color", UiKit.TEXT if mine else UiKit.SOFT)


## Mudou quem joga: faixa no meio da tela, com o rosto do placar daquele lado.
func show_turn_banner(title: String, note: String, side: int, mine: bool) -> void:
	_hand.clear_banner()
	var unread: Dictionary = _play_notice.interrupt()
	if not unread.is_empty():
		_cards_waiting.push_front(_play_notice.open.bind(unread["play"], unread["players"], unread["me"]))
	var scene: Dictionary = power_scene.interrupt()
	if not scene.is_empty():
		_cards_waiting.push_front(power_scene.reopen.bind(scene))
	_turn_banner.open(title, note, _sides[side].face_texture(), UiKit.ORANGE if side == 0 else UiKit.BLUE.lightened(0.2), mine)


func _show_waiting_cards() -> void:
	if not _cards_waiting.is_empty():
		(_cards_waiting.pop_front() as Callable).call()


func _clear_banners() -> void:
	_cards_waiting.clear()
	_play_notice.interrupt()
	power_scene.interrupt()
	flights.clear()
	_turn_banner.close()
	_hand.clear_banner()


## Mudou quem joga: a pastilha dá um pulo para chamar a atenção.
func _pulse_turn() -> void:
	_turn_box.pivot_offset = _turn_box.size * 0.5
	var t := create_tween()
	t.tween_property(_turn_box, "scale", Vector2.ONE * 1.3, 0.15).set_ease(Tween.EASE_OUT)
	t.tween_property(_turn_box, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func set_message(text: String) -> void:
	if text == "":
		_message_box.visible = false
		return
	_message_label.text = text
	_message_box.visible = true
	_message_box.reset_size()
	_message_box.pivot_offset = _message_box.size * 0.5
	if _message_tween:
		_message_tween.kill()
	_message_box.scale = Vector2.ONE * 0.7
	_message_box.modulate.a = 1.0
	_message_tween = create_tween()
	_message_tween.tween_property(_message_box, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_message_tween.tween_interval(3.5)
	_message_tween.tween_property(_message_box, "modulate:a", 0.0, 0.5)
	_message_tween.tween_callback(_message_box.hide)


## Ajuda dos controles, uma linha por item (separados por " • "). Fica uns segundos e some.
func set_help(text: String) -> void:
	if text == _help_text:
		return
	_help_text = text
	UiKit.clear(_help_lines)
	for line: String in text.split(" • ", false):
		_help_lines.add_child(UiKit.text(line, UiKit.SMALL, 204, UiKit.SOFT))
	_help_box.reset_size()
	if _help_tween:
		_help_tween.kill()
	_help_box.modulate.a = 1.0
	_help_tween = create_tween()
	_help_tween.tween_interval(7.0)
	_help_tween.tween_property(_help_box, "modulate:a", 0.0, 0.6)


func set_power(p: float) -> void:
	_power_bar.power = p


func set_power_interactive(v: bool) -> void:
	_power_bar.interactive = v
	_power_bar.modulate.a = 1.0 if v else 0.6
	if not v:
		_power_bar.cancel()


## Mostra o seletor de efeito (só na sua vez) e volta o efeito para o meio.
func set_spin_visible(v: bool, reset: bool = false) -> void:
	_spin_box.visible = v
	if not v or reset:
		_spin_window.close()
	if reset:
		_spin_picker.spin = Vector2.ZERO

## Telas da jornada: some com o lobby e com a partida.
func show_run(run: RunState, summary: String = "") -> void:
	_picker.close()
	_enemy_picker.close()
	_ball_picker.close()
	steal_picker.close()
	golden_vote.close()
	placer.close()
	set_paused(false)
	_room.visible = false
	_lobby.visible = false
	_close_menus()
	_custom.visible = false
	_game.visible = false
	_game_over.visible = false
	run_screen.summary = summary
	run_screen.player_character = profile.character
	run_screen.open(run)


## Tira tudo da frente para a conversa: ficam os personagens e o lugar.
func hide_for_talk() -> void:
	story_map.visible = false
	_game.visible = false
	_game_over.visible = false


## Mapa da história, no lugar do lobby e da partida.
func show_story() -> void:
	show_menu()
	_lobby.visible = false
	story_map.open(profile)


# --- cartas na partida ---------------------------------------------------------------

func set_cards_enabled(v: bool) -> void:
	_hand.visible = v


func set_hand(ids: Array[String], chalk: int, max_chalk: int, reasons: Array[String]) -> void:
	_hand.set_hand(ids, chalk, max_chalk, reasons)


## O que dá para vender agora (vazio = não é hora): por que não (`""` = dá) e quanto giz rende cada carta.
func set_sale(reasons: Array[String], values: Array[int]) -> void:
	_hand.set_sale(reasons, values)


## Vendeu: a carta vai para o giz em vez de voar para a mesa.
func sell_card(id: String) -> void:
	_hand.sell(id)


## A defesa que está protegendo você ("" = nenhuma) e quantas rodadas faltam.
func set_guard(id: String, rounds: int) -> void:
	_hand.set_guard(id, rounds)
	_guard_border.set_guard(id)


func set_hand_visible(v: bool) -> void:
	_hand.set_hand_visible(v)


func set_effects(list: Array[Dictionary]) -> void:
	# Embaixo vem a barra do poder e, na dupla, as cartas do parceiro em cima dela
	_effects.set_effects(list, _root.size.y - EffectsPanel.TOP - (412.0 if _partner.visible else 300.0))


func announce_cards(headline: String, ids: Array[String], chalk: int = 0) -> void:
	if not ids.is_empty() or chalk > 0:
		_announce(_hand.announce.bind(headline, ids, chalk))


## A sua mão, como está na tela (as regras podem já ter mudado).
func hand_ids() -> Array[String]:
	return _hand.ids()


## Vão roubar esta carta da sua mão: devolve onde ela está, e a mão não a solta como jogada.
func take_card(id: String) -> Vector2:
	return _hand.take(id)


## De onde sai o poder do jogador deste aparelho.
func power_spot() -> Vector2:
	return _power_meter.spot()


## O rosto do placar de quem joga na posição `place` deste lado.
func face_spot(side: int, place: int) -> Vector2:
	return _sides[side].face_spot(place)


## Quem usou qual carta em quem, e no que deu (ver `PlayNotice`).
func announce_play(play: Dictionary, players: Array[Dictionary], me: int) -> void:
	_announce(_play_notice.open.bind(play, players, me))


## Alguém usou um poder: a cena grande, para todos. A do próprio jogador não espera na fila.
func announce_power(play: Dictionary, top: String, note: String, side: int, mine: bool) -> void:
	var show_it: Callable = func() -> void: power_scene.open_used(play, top, note, _sides[side].face_texture())
	if mine:
		_hand.clear_banner()
		_play_notice.interrupt()
		_turn_banner.close()
		show_it.call()
	else:
		_announce(show_it)


## Tem aviso na tela, ou esperando a vez dele?
func is_telling() -> bool:
	return _turn_banner.visible or _hand.is_announcing() or _play_notice.visible or power_scene.visible or not _cards_waiting.is_empty()


## Um aviso de cartas por vez, e nenhum por cima da faixa da vez.
func _announce(show_it: Callable) -> void:
	if _turn_banner.visible or _hand.is_announcing() or _play_notice.visible or power_scene.visible:
		_cards_waiting.append(show_it)
	else:
		show_it.call()


## A sua barra de poder ("" = sem poder nesta partida).
## Onde está a branca na tela: o balão do poder não fica em cima dela.
func set_ball_spot(at: Vector2) -> void:
	_power_meter.balloon.ball = at
	_effects.ball = at


## Na vista de cima só fica o escudo do poder: a barra inteira cobria a quina da mesa.
func set_power_compact(on: bool) -> void:
	_power_meter.compact = on


func set_power_meter(id: String, charge: int, why: String, who: int) -> void:
	_power_meter.set_power(id, charge, why, who)
	_partner.offset_top = -298 if id != "" else -188 # a mão do parceiro fica em cima da barra
	_partner.offset_bottom = _partner.offset_top


## Um lado do placar: bolas do grupo, as que faltam e, com `cards` >= 0, cartas e giz. `powers` é o
## poder de cada um deste lado: [{"id", "charge"}].
func set_side_info(side: int, ids: Array[int], left: Array[int], total: int, cards: int, chalk: int, powers: Array[Dictionary]) -> void:
	_sides[side].set_info(ids, left, total, cards, chalk)
	_sides[side].set_powers(powers)


## Tempo para jogar uma carta na vez do inimigo, de 1 a 0 (negativo = esconde).
func set_react(left: float) -> void:
	_hand.set_react(left)


func is_hand_busy() -> bool:
	return _hand.is_busy()


## Escolha de caçapa: a partida sai da frente e ficam só os alvos em cima da mesa.
func open_pocket_picker(card_id: String, closes: bool, who: String) -> void:
	_game.visible = false
	_picker.open(card_id, closes, who)


func open_side_picker(card_id: String) -> void:
	_game.visible = false
	_picker.open_sides(card_id)


func picked_balls() -> Array[int]:
	return _ball_picker.picked()


func open_ball_picker(card_id: String, need: int) -> void:
	_game.visible = false
	_ball_picker.open(card_id, need)


func set_ball_points(balls: Array[Dictionary]) -> void:
	_ball_picker.set_balls(balls)


func open_enemy_picker(card: CardData, options: Array[Dictionary]) -> void:
	_enemy_picker.open(card, options)


func close_pickers() -> void:
	_enemy_picker.close()
	if _picker.visible or _ball_picker.visible:
		_picker.close()
		_ball_picker.close()
		_game.visible = true


func set_pocket_points(points: PackedVector2Array) -> void:
	_picker.set_points(points)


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
