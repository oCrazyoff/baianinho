class_name DeckScreen
extends Control
## Montar o deck, em duas partes que não se confundem: à esquerda, o seu deck, uma carta por linha, e o
## poder; à direita, a coleção, só com as cartas que não estão nele. Um toque leva a carta de um lado para
## o outro; com o deck cheio, ela espera você tocar na que sai. As regras moram em `Deck`.

signal changed
signal closed
signal power_requested

const LEFT_W: float = 318.0
const RIGHT_W: float = 836.0
const LINE_H: float = 68.0
const CARD_W: float = 112.0
const COLUMNS: int = 6
const MANY_NEW: int = 6 ## com mais novas que isso, o selo em todas só atrapalha

var profile: PlayerProfile
var audio: GameAudio
var online: bool = false ## montando o deck do online, que pode ser outro
var _dim: Control
var _name: Label
var _count: Label
var _tabs: HBoxContainer
var _tab_buttons: Array[Button] = []
var _note: Label
var _lines: VBoxContainer
var _power: Button
var _power_art: CenterContainer
var _power_name: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _cost_text: Label
var _kind: Label
var _about: Label
var _where: Label
var _incoming: String = "" # escolhida com o deck cheio: espera a que sai
var _fresh: Array[String] = [] # as que ganham o selo de nova desta vez


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var w := UiKit.window(0.78, 0)
	_dim = w["dim"]
	add_child(_dim)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	(w["box"] as VBoxContainer).add_child(row)
	row.add_child(_build_deck())
	row.add_child(_build_collection())


func _build_deck() -> Control:
	var side := UiKit.panel(UiKit.PANEL_DARK, 18, 14)
	(side.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.ORANGE
	side.custom_minimum_size.x = LEFT_W
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	side.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_name = UiKit.label("", 25, UiKit.YELLOW)
	_name.add_theme_font_override("font", UiKit.font(700))
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_count = UiKit.label("", 25)
	_count.add_theme_font_override("font", UiKit.font(700))
	head.add_child(_count)
	# Do menu, dá para arrumar os dois decks
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	col.add_child(_tabs)
	for i: int in 2:
		var b := UiKit.button(["História e Solo", "Online"][i], _show_deck.bind(i == 1), Vector2(0, 42))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 16)
		_tabs.add_child(b)
		_tab_buttons.append(b)
	_note = UiKit.text("", 15, LEFT_W - 28.0)
	_note.custom_minimum_size.y = 40
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(_note)
	_lines = VBoxContainer.new()
	_lines.add_theme_constant_override("separation", 7)
	col.add_child(_lines)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(gap)
	_power = UiKit.paint(UiKit.button("", func() -> void: power_requested.emit(), Vector2(0, LINE_H)), UiKit.PURPLE)
	col.add_child(_power)
	var power_row := _inside(_power)
	_power_art = CenterContainer.new()
	_power_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_row.add_child(_power_art)
	var texts := _texts(power_row)
	texts.add_child(UiKit.label("Seu poder: toque para trocar", 14, UiKit.YELLOW))
	_power_name = UiKit.label("", 18)
	texts.add_child(_power_name)
	return side


func _build_collection() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = RIGHT_W
	col.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	head.add_child(_build_info())
	var done := UiKit.primary(UiKit.button("Pronto", close, Vector2(160, 0)))
	head.add_child(done)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.y = 482
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	return col


## O que faz a carta em que o mouse está, ou a última tocada.
func _build_info() -> Control:
	var info := UiKit.panel(UiKit.PANEL_DARK, 14, 12)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.custom_minimum_size.y = 118
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	info.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_title = UiKit.label("", 21, UiKit.YELLOW)
	row.add_child(_title)
	var cost := ChalkIcon.new(22)
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	_cost_text = UiKit.label("", 17)
	row.add_child(_cost_text)
	_kind = UiKit.label("", 15)
	row.add_child(_kind)
	_about = UiKit.text("", 16, RIGHT_W - 200.0)
	col.add_child(_about)
	_where = UiKit.text("", 15, RIGHT_W - 200.0, UiKit.YELLOW)
	col.add_child(_where)
	return info


## `for_online`: o deck do online. `both`: com os botões para arrumar os dois.
func open(for_online: bool = false, both: bool = false) -> void:
	_fresh = profile.new_cards()
	_tabs.visible = both and Unlocks.online_open
	_show_deck(for_online)
	_dim.visible = true


func _show_deck(for_online: bool) -> void:
	online = for_online
	_incoming = ""
	for i: int in 2:
		_tab_buttons[i].set_pressed_no_signal((i == 1) == online)
	_scroll.scroll_vertical = 0
	_refresh()
	_show_info(_deck()[0] if not _deck().is_empty() else Deck.BASE[0])


func close() -> void:
	if not is_open():
		return
	_dim.visible = false
	profile.cards_seen = profile.story_step
	profile.save()
	changed.emit() # apaga o selo de novidade dos botões
	closed.emit()


func is_open() -> bool:
	return _dim.visible


func _deck() -> Array[String]:
	return profile.deck_in(online)


## Trocou o poder na janela dele, que abre por cima desta.
func refresh_power() -> void:
	UiKit.clear(_power_art)
	var id: String = profile.power_in(online)
	_power_art.add_child(CardView.art_view(id, LINE_H - 12.0))
	_power_name.text = CardLibrary.get_card(id).title


func _refresh() -> void:
	refresh_power()
	_name.text = "Deck do online" if PlayerProfile.split_online(online) else "Seu deck"
	_count.text = "%d/%d" % [_deck().size(), Deck.SIZE]
	_count.add_theme_color_override("font_color", UiKit.TEXT if Deck.is_closed(_deck()) else UiKit.WARNING)
	_say()
	UiKit.clear(_lines)
	for i: int in Deck.SIZE:
		_lines.add_child(_line(_deck()[i]) if i < _deck().size() else _hole())
	var kept: int = _scroll.scroll_vertical
	UiKit.clear(_list)
	var mine: Array[String] = profile.cards(online)
	var free: Array[String] = []
	var locked: Array[String] = []
	for id: String in Story.cards_at(Story.total()):
		if not id in mine:
			locked.append(id)
		elif not id in _deck():
			free.append(id)
	free = _by_rarity(free)
	_section("Coleção: toque para pôr no deck", free, false)
	_section("Trancadas: vença na história para liberar", locked, true)
	_scroll.set_deferred("scroll_vertical", kept)


## Da comum à lendária, sem mudar a ordem dentro de cada raridade; as novas vêm na frente.
func _by_rarity(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	if not online:
		out.append_array(ids.filter(func(id: String) -> bool: return id in _fresh))
	for rarity: int in CardData.Rarity.values():
		for id: String in ids:
			if not id in out and CardLibrary.get_card(id).rarity == rarity:
				out.append(id)
	return out


func _section(title: String, ids: Array[String], locked: bool) -> void:
	if ids.is_empty():
		return
	var head := UiKit.label("%s  (%d)" % [title, ids.size()], 18, UiKit.SOFT if locked else UiKit.TEXT)
	_list.add_child(head)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	_list.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 28)
	pad.add_child(grid)
	for id: String in ids:
		grid.add_child(_card(id, locked))


## A frase embaixo do nome do deck: o que fazer agora.
func _say() -> void:
	var left: int = Deck.SIZE - _deck().size()
	var color: Color = UiKit.SOFT
	if _incoming != "":
		_note.text = "Toque na carta que sai para %s entrar" % CardLibrary.get_card(_incoming).title
		color = UiKit.YELLOW
	elif left > 0:
		_note.text = "Escolha mais %s. Com o deck aberto você não joga" % ("1 carta" if left == 1 else "%d cartas" % left)
		color = UiKit.WARNING
	elif PlayerProfile.split_online(online):
		_note.text = "Online com tudo liberado até a versão 1.0. Só cabe 1 lendária"
	else:
		_note.text = "Cada partida começa com 3 destas. Só cabe 1 lendária"
	_note.add_theme_color_override("font_color", color)


## Uma carta do deck: linha com o desenho, o nome e o custo. Tocar tira, ou troca pela que espera.
func _line(id: String) -> Control:
	var card: CardData = CardLibrary.get_card(id)
	var b := UiKit.button("", _on_line.bind(id), Vector2(0, LINE_H))
	UiKit.paint(b, UiKit.ORANGE.darkened(0.35) if _incoming != "" else CardView.type_color(card).darkened(0.3))
	b.mouse_entered.connect(_show_info.bind(id))
	b.focus_entered.connect(_show_info.bind(id))
	var row := _inside(b)
	var art := CardView.art_view(id, LINE_H - 12.0)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var texts := _texts(row)
	texts.add_child(UiKit.label(card.title, 18))
	texts.add_child(UiKit.label(card.rarity_name(), 14, CardFrame.COLORS[card.rarity]) if _incoming == "" else UiKit.label("Toque para tirar", 14))
	var cost := ChalkIcon.new(36, str(card.cost))
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	return b


func _hole() -> Control:
	var p := PanelContainer.new()
	var sb := UiKit.flat(Color(1, 1, 1, 0.04), 12)
	sb.border_color = Color(1, 1, 1, 0.22)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = LINE_H
	var l := UiKit.label("Lugar vazio", 17, UiKit.SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Uma fileira que ocupa o botão `b` sem tirar o clique dele.
func _inside(b: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -12
	row.offset_bottom = -4
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	return row


func _texts(row: HBoxContainer) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", -2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	return col


func _card(id: String, locked: bool) -> Control:
	var v := CardView.new(id, CARD_W, false, locked)
	v.mouse_filter = Control.MOUSE_FILTER_PASS # deixa arrastar para rolar no toque
	v.pressed.connect(_on_card.bind(id))
	v.mouse_entered.connect(_show_info.bind(id))
	v.focus_entered.connect(_show_info.bind(id))
	var top: Control = null
	if locked:
		top = PowerPicker.padlock(CARD_W * 0.8)
		top.modulate = Color.WHITE
		top.position = Vector2(CARD_W * 0.1, CARD_W * 0.06)
	elif id == _incoming:
		top = _mark("Entra", UiKit.SUCCESS)
	elif not online and id in _fresh and _fresh.size() <= MANY_NEW:
		top = _mark("Nova", UiKit.ERROR)
	if _incoming != "" and id != _incoming:
		v.modulate = Color(0.55, 0.53, 0.62)
	if top != null:
		# A carta monta o corpo no _ready, e isto vai por cima dele. Sem z_index: com ele, a etiqueta
		# passava na frente das janelas que abrem por cima desta tela
		v.ready.connect(v.add_child.bind(top))
	return v


## Faixinha no alto da carta.
func _mark(text: String, color: Color) -> Control:
	var p := PanelContainer.new()
	var sb := UiKit.flat(color, 9)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.border_color = UiKit.OUTLINE
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(UiKit.label(text, 14))
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 8
	p.offset_right = 8
	p.offset_top = -8
	return p


func _show_info(id: String) -> void:
	var card: CardData = CardLibrary.get_card(id)
	_title.text = card.title
	_cost_text.text = str(card.cost)
	_kind.text = "  %s • %s" % [card.target_name(), card.rarity_name()]
	_kind.add_theme_color_override("font_color", CardFrame.COLORS[card.rarity])
	_about.text = card.description
	_where.visible = not id in profile.cards(online)
	if _where.visible:
		var at: int = Story.card_owner(id)
		_where.text = "Vença %s na história (Ato %d)" % [Story.title_of(at), int(Story.locate(at)["act"]) + 1]


func _on_card(id: String) -> void:
	_show_info(id)
	if not id in profile.cards(online):
		return
	if id == _incoming:
		_incoming = ""
		_refresh()
	elif Deck.fits(_deck(), id):
		_deck().append(id)
		_deck_changed()
	elif CardLibrary.is_legendary(id) and not Deck.legendaries(_deck()).is_empty():
		_swap(Deck.legendaries(_deck())[0], id) # só cabe uma: entra no lugar da outra
	else:
		_incoming = id
		_refresh()


func _on_line(id: String) -> void:
	_show_info(id)
	if _incoming != "":
		_swap(id, _incoming)
	else:
		_deck().erase(id)
		_deck_changed()


func _swap(old: String, fresh: String) -> void:
	_deck()[_deck().find(old)] = fresh
	_deck_changed()


func _deck_changed() -> void:
	_incoming = ""
	if audio != null:
		audio.play("card_draw", 0.7)
	profile.save()
	_refresh()
	changed.emit()
