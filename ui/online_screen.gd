class_name OnlineScreen
extends Control
## Jogar com amigos: criar a sala, digitar o código e a sala em si, com quem chegou.
## Só mostra e emite sinais; quem conversa com a rede é o main.gd.

signal create_requested
signal join_requested(code: String)
signal leave_requested
signal start_requested
signal size_requested(players: int, cup: bool)
signal swap_requested(a: int, b: int)
signal customize_requested
signal options_changed(map: String, cards: bool, difficulty: int, balls: int)
signal power_requested
signal deck_requested

const KEY_COLUMNS: int = 8
## Modos da sala: [nome, vagas, é torneio].
const MODES: Array[Array] = [["1 x 1", 2, false], ["2 x 2", 4, false], ["Torneio de 4", 4, true], ["Torneio de 8", 8, true]]
const BALLS: Array[int] = [3, 5, 7] # de cada um, além da 8

var profile: PlayerProfile
var _entry: Control
var _waiting: Control
var _waiting_label: Label
var _room: Control
var _typed: String = ""
var _boxes: Array[Label] = []
var _enter: Button
var _note: Label
var _code_label: Label
var _players: VBoxContainer
var _room_side: VBoxContainer
var _map_preview: TextureRect
var _start: Button
var _start_note: Label
var _sizes: Array[Button] = []
var _maps: Array[Button] = []
var _levels: Array[Button] = []
var _level_row: Control
var _paces: Array[Button] = []
var _loadout: HBoxContainer # o seu poder e o seu deck, embaixo de quem chegou
var _power: Button
var _deck: Button
var _balls: Array[Button] = []
var _summary: Label
var _options: Control
var _data: Dictionary = {}
var _code: String = ""
var _host_name: String = ""
var asked_name: bool = false # já ofereceu trocar o nome padrão


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_entry = _build_entry()
	_waiting = _build_waiting()
	_room = _build_room()
	for page: Control in [_entry, _waiting, _room]:
		add_child(page)


func _show(page: Control) -> void:
	visible = true
	for p: Control in [_entry, _waiting, _room]:
		p.visible = p == page


func close() -> void:
	visible = false


## Esc ou "voltar" do Android.
func go_back() -> void:
	if _entry.visible:
		close()
	else:
		leave_requested.emit()


# --- criar ou entrar -------------------------------------------------------------------

## Primeira tela. `note` explica por que voltou para cá (sala cheia, código errado...).
func open(note: String = "") -> void:
	_note.text = note if note != "" else "Digite o código que seu amigo mandou"
	_note.add_theme_color_override("font_color", UiKit.WARNING if note != "" else UiKit.SOFT)
	_type("")
	_show(_entry)


func _build_entry() -> Control:
	var w := UiKit.window(0.55, 12)
	var box: VBoxContainer = w["box"]
	box.add_child(UiKit.header("Jogar com amigos", "duo"))
	box.add_child(UiKit.primary(UiKit.button("Criar sala", func() -> void: create_requested.emit(), Vector2(0, 72))))
	_note = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for i: int in NetConfig.CODE_LENGTH:
		var p := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
		p.custom_minimum_size = Vector2(66, 70)
		var l := UiKit.label("", UiKit.H1, UiKit.YELLOW)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(l)
		row.add_child(p)
		_boxes.append(l)
	# Teclado próprio: na Web o celular não abre o dele, e aqui só há letras que valem
	var keys := GridContainer.new()
	keys.columns = KEY_COLUMNS
	keys.add_theme_constant_override("h_separation", 7)
	keys.add_theme_constant_override("v_separation", 7)
	box.add_child(keys)
	for c: String in NetConfig.ALPHABET:
		var b := UiKit.button(c, func() -> void: _type(_typed + c), Vector2(72, 56))
		b.focus_mode = Control.FOCUS_NONE # Enter é "entrar", não repetir a letra
		b.add_theme_font_size_override("font_size", UiKit.H2)
		keys.add_child(b)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	box.add_child(foot)
	foot.add_child(UiKit.paint(UiKit.button("Voltar", close, Vector2(130, 60)), UiKit.GRAY))
	foot.add_child(UiKit.paint(UiKit.button("Apagar", func() -> void: _type(_typed.left(-1)), Vector2(130, 60)), UiKit.GRAY))
	if not OS.has_feature("web"):
		foot.add_child(UiKit.paint(UiKit.button("Colar", _paste, Vector2(120, 60)), UiKit.BLUE))
	_enter = UiKit.primary(UiKit.button("Entrar", _join, Vector2(0, 60)))
	_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enter.add_theme_color_override("font_disabled_color", UiKit.SOFT)
	foot.add_child(_enter)
	return w["dim"]


func _type(t: String) -> void:
	_typed = t.left(NetConfig.CODE_LENGTH)
	for i: int in _boxes.size():
		_boxes[i].text = _typed[i] if i < _typed.length() else ""
	_enter.disabled = _typed.length() < NetConfig.CODE_LENGTH
	_enter.modulate.a = 0.7 if _enter.disabled else 1.0


func _paste() -> void:
	var c: String = NetConfig.clean_code(DisplayServer.clipboard_get())
	if c == "":
		open("O que está copiado não é um código de sala")
	else:
		_type(c)


func _join() -> void:
	if NetConfig.clean_code(_typed) != "":
		join_requested.emit(_typed)


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not _entry.visible or not event.is_pressed():
		return
	var key := event as InputEventKey
	var c: String = String.chr(key.unicode).to_upper() if key.unicode > 32 else ""
	if key.keycode == KEY_BACKSPACE:
		_type(_typed.left(-1))
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_join()
	elif key.keycode == KEY_V and key.is_command_or_control_pressed():
		_paste()
	elif c != "" and c in NetConfig.ALPHABET:
		_type(_typed + c)
	else:
		return
	get_viewport().set_input_as_handled()


func _build_waiting() -> Control:
	var w := UiKit.window(0.55, 18)
	var box: VBoxContainer = w["box"]
	_waiting_label = UiKit.label("", UiKit.H2)
	_waiting_label.custom_minimum_size.x = 380
	_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_waiting_label)
	box.add_child(UiKit.paint(UiKit.button("Cancelar", func() -> void: leave_requested.emit(), Vector2(0, 58)), UiKit.GRAY))
	return w["dim"]


func show_waiting(text: String) -> void:
	_waiting_label.text = text
	_show(_waiting)


# --- sala --------------------------------------------------------------------------------

func _build_room() -> Control:
	var w := UiKit.window()
	var box: VBoxContainer = w["box"]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	box.add_child(top)
	var chip := UiKit.panel(UiKit.PANEL_DARK, 14, 8)
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(chip)
	var chip_row := HBoxContainer.new()
	chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chip_row.add_theme_constant_override("separation", 14)
	chip.add_child(chip_row)
	chip_row.add_child(UiKit.label("Código da sala", UiKit.BODY, UiKit.SOFT))
	_code_label = UiKit.label("", UiKit.H1, UiKit.YELLOW)
	chip_row.add_child(_code_label)
	top.add_child(UiKit.paint(UiKit.button("Copiar código", func() -> void: _copy(_code, "Código copiado!"), Vector2(180, 60)), UiKit.BLUE))
	top.add_child(UiKit.paint(UiKit.button("Copiar convite", func() -> void: _copy(NetConfig.invite_link(_code), "Link copiado! Mande para o seu amigo."), Vector2(190, 60)), UiKit.BLUE))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 20)
	box.add_child(cols)
	_players = VBoxContainer.new()
	_players.custom_minimum_size = Vector2(400, 356)
	_players.add_theme_constant_override("separation", 8)
	cols.add_child(_players)
	_power = UiKit.paint(UiKit.button("", func() -> void: power_requested.emit(), Vector2(0, 50)), UiKit.BLUE)
	_power.add_theme_font_size_override("font_size", UiKit.BODY)
	_power.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_loadout = HBoxContainer.new()
	_loadout.add_theme_constant_override("separation", 8)
	_loadout.add_child(_power)
	_deck = UiKit.paint(UiKit.button("", func() -> void: deck_requested.emit(), Vector2(118, 50)), UiKit.BLUE)
	_deck.add_theme_font_size_override("font_size", UiKit.BODY)
	_loadout.add_child(_deck)
	_room_side = VBoxContainer.new()
	_room_side.add_theme_constant_override("separation", 10)
	cols.add_child(_room_side)
	var frame := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
	_room_side.add_child(frame)
	_map_preview = TextureRect.new()
	_map_preview.custom_minimum_size = Vector2(500, 76)
	_map_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_map_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_map_preview)

	_summary = UiKit.label("", UiKit.BODY, UiKit.TEXT)
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_room_side.add_child(_summary)
	var opts := VBoxContainer.new()
	opts.add_theme_constant_override("separation", 8)
	_room_side.add_child(opts)
	_options = opts
	var map_row := _row(opts)
	for m: Dictionary in MapCatalog.MAPS:
		_maps.append(_toggle(map_row, String(m["name"]).replace("Salão ", ""), 121, func() -> void: _change({"map": m["id"]})))
	var size_row := _row(opts)
	for m: Array in MODES:
		_sizes.append(_toggle(size_row, m[0], 121, func() -> void: size_requested.emit(m[1], m[2])))
	var ball_row := _row(opts)
	ball_row.add_child(UiKit.label("Tamanho", UiKit.BODY, UiKit.SOFT))
	for n: int in BALLS:
		_balls.append(_toggle(ball_row, "%d bolas" % n, 110, func() -> void: _change({"balls": n})))
		UiKit.tip(_balls[-1], UiKit.match_size(n))
	var pace_row := _row(opts)
	pace_row.add_child(UiKit.label("Modo", UiKit.BODY, UiKit.SOFT))
	for i: int in CardPace.CHOICES.size():
		_paces.append(_toggle(pace_row, CardPace.CHOICES[i], 110, func() -> void: _change({"cards": i == 1})))
		UiKit.tip(_paces[i], CardPace.ABOUT[i])
	var levels := _row(opts)
	_level_row = levels
	levels.add_child(UiKit.label("Bots", UiKit.BODY, UiKit.SOFT))
	for d: int in 3:
		_levels.append(_toggle(levels, BotPlayer.difficulty_name(d), 110, func() -> void: _change({"difficulty": d})))

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	box.add_child(foot)
	foot.add_child(UiKit.paint(UiKit.button("Sair da sala", func() -> void: leave_requested.emit(), Vector2(190, 64)), UiKit.GRAY))
	_start = UiKit.primary(UiKit.button("Começar partida", func() -> void: start_requested.emit(), Vector2(0, 64)))
	_start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_start)
	_start_note = UiKit.label("", UiKit.H3, UiKit.SOFT)
	_start_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(_start_note)
	return w["dim"]


func _row(parent: Control) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 8)
	parent.add_child(r)
	return r


func _toggle(parent: Control, text: String, width: float, cb: Callable) -> Button:
	var b := UiKit.button(text, cb, Vector2(width, 50))
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	parent.add_child(b)
	return b


func _copy(text: String, done: String) -> void:
	DisplayServer.clipboard_set(text)
	_start_note.text = done
	_start_note.visible = true


func _change(what: Dictionary) -> void:
	var d: Dictionary = _data.merged(what, true)
	options_changed.emit(String(d["map"]), bool(d["cards"]), int(d["difficulty"]), int(d["balls"]))


## Mostra a sala como ela está em quem a criou (mensagem "room").
func show_room(data: Dictionary, code: String) -> void:
	_data = data
	_code = code
	_code_label.text = code
	if _loadout.get_parent() != null:
		_players.remove_child(_loadout)
	UiKit.clear(_players)
	var list: Array = data["players"]
	var host: bool = data["host"]
	var bots: int = 0
	_host_name = "quem criou"
	for i: int in list.size():
		var p: Dictionary = list[i]
		if int(p["seat"]) == 0:
			bots += 1
		if int(p["seat"]) == 1:
			_host_name = p["name"]
		_players.add_child(_player_line(p, i, list.size(), host, i == int(data["you"]), bool(data["cup"])))
	_players.add_child(_loadout)
	refresh_loadout()
	_start.visible = host
	_start.text = "Começar torneio" if bool(data["cup"]) else "Começar com bot" if host and bots == list.size() - 1 else "Começar partida"
	_start_note.visible = not host
	# Com cartas, a partida espera todos fecharem o deck
	var late: PackedStringArray = []
	for i: int in list.size():
		if bool(data["cards"]) and i != int(data["you"]) and not bool(list[i].get("deck_ok", true)):
			late.append(list[i]["name"])
	_start.disabled = not late.is_empty()
	if not late.is_empty():
		_start.text = "Esperando %s fechar o deck" % " e ".join(late) if late.size() < 3 else "Esperando %d decks" % late.size()
	_options.visible = host
	_players.add_theme_constant_override("separation", 4 if list.size() > 4 else 8)
	_map_preview.custom_minimum_size.y = 76 if host else 250
	_level_row.visible = bots > 0
	_map_preview.texture = load("res://assets/ui/maps/%s.png" % MapCatalog.get_map(data["map"])["id"])
	_refresh_options()
	_show(_room)
	if profile.name == "Jogador" and not asked_name:
		customize_requested.emit() # ninguém sabe quem é quem se todos se chamam Jogador
	asked_name = true


## Cada um escolhe o próprio poder e o próprio deck; eles só valem no Caótico.
func refresh_loadout() -> void:
	if _data.is_empty():
		return
	_loadout.visible = bool(_data["cards"])
	_power.text = "Poder: %s" % CardLibrary.get_card(profile.power_in(true)).title
	var closed: bool = Deck.is_closed(profile.deck_in(true))
	if not bool(_data["host"]):
		_start_note.text = "Feche o seu deck para a partida começar" if bool(_data["cards"]) and not closed else "Esperando %s começar..." % _host_name
	_deck.text = "Seu deck" if closed else "Deck %d/%d" % [profile.deck_in(true).size(), Deck.MIN_SIZE]
	UiKit.paint(_deck, UiKit.BLUE if closed else UiKit.ERROR)


func _refresh_options() -> void:
	var list: Array = _data["players"]
	var people: int = list.filter(func(p: Dictionary) -> bool: return int(p["seat"]) > 0).size()
	var mode: String = ""
	for i: int in MODES.size():
		var on: bool = list.size() == MODES[i][1] and bool(_data["cup"]) == MODES[i][2]
		_sizes[i].set_pressed_no_signal(on)
		_sizes[i].disabled = people > int(MODES[i][1])
		_sizes[i].modulate.a = 0.5 if _sizes[i].disabled else 1.0
		if on:
			mode = MODES[i][0]
	var balls: int = int(_data["balls"])
	for i: int in _balls.size():
		_balls[i].set_pressed_no_signal(BALLS[i] == balls)
	_summary.text = "%s  •  Modo %s\n%s" % [mode, CardPace.CHOICES[1 if bool(_data["cards"]) else 0], UiKit.match_size(balls)]
	for i: int in _paces.size():
		_paces[i].set_pressed_no_signal(bool(_data["cards"]) == (i == 1))
	for i: int in _maps.size():
		var id: String = MapCatalog.MAPS[i]["id"]
		_maps[i].set_pressed_no_signal(id == _data["map"])
	for i: int in _levels.size():
		_levels[i].set_pressed_no_signal(i == int(_data["difficulty"]))


func _player_line(p: Dictionary, slot: int, total: int, host: bool, me: bool, cup: bool) -> Control:
	var small: bool = total > 4 # torneio de 8: linhas finas
	var line := UiKit.panel(UiKit.PANEL_DARK, 14, 2 if small else 8)
	var sb := line.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = UiKit.GRAY if cup else UiKit.ORANGE if slot % 2 == 0 else UiKit.BLUE.lightened(0.2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	line.add_child(row)
	var face := Portrait.new(36 if small else 64)
	row.add_child(face)
	face.set_look(CharacterKit.look_for(int(p["character"]), p.get("outfit", {})))
	var texts: BoxContainer = HBoxContainer.new() if small else VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_BEGIN if small else BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 10 if small else 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var bot: bool = int(p["seat"]) == 0
	texts.add_child(UiKit.label(p["name"] if not (small and bot) else "Vaga livre", UiKit.BODY if small else 21))
	var note: String = ("um bot completa" if small else "Vaga livre, um bot completa") if bot else "Nível %d" % int(p["level"])
	var title: String = Titles.text(str(p.get("title", "")))
	if title != "":
		note += " • " + title
	if me:
		note += " • você"
	elif not bool(p["online"]):
		note = "Sem conexão"
	elif bool(_data["cards"]) and not bool(p.get("deck_ok", true)):
		note = "Montando o deck"
	if total > 2 and not cup:
		note = "Time %s • " % ["A", "B"][slot % 2] + note
	texts.add_child(UiKit.label(note, UiKit.BODY, UiKit.SOFT))
	if me:
		var edit := UiKit.paint(UiKit.button("Trocar", func() -> void: customize_requested.emit(), Vector2(90, 32 if small else 48)), UiKit.BLUE)
		UiKit.tip(edit, "Trocar seu nome e personagem")
		edit.add_theme_font_size_override("font_size", UiKit.BODY)
		edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(edit)
	# Montar as duplas: quem criou é sempre o primeiro do time A
	if host and total > 2 and not cup and not bot and not me:
		var mine: bool = slot == 2
		var b := UiKit.paint(UiKit.button("Time B" if mine else "Time A", func() -> void: swap_requested.emit(slot, 1 if mine else 2), Vector2(96, 48)), UiKit.BLUE)
		b.add_theme_font_size_override("font_size", UiKit.BODY)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
	return line
