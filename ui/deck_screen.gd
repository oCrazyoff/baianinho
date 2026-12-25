class_name DeckScreen
extends Control
## Montar o deck, em duas partes que não se confundem: à esquerda, o poder em destaque e o
## seu deck; à direita, a coleção, só com as cartas que não estão nele. Dos dois lados a carta tem a mesma cara que na
## partida (pedido do dono: é assim que se aprende a reconhecer a raridade). Um toque leva a carta de um
## lado para o outro; com o deck cheio, ela espera você tocar na que sai. As regras moram em `Deck`.

signal changed
signal closed
signal power_requested

const LEFT_W: float = 446.0
const RIGHT_W: float = 708.0
const DECK_CARD_W: float = 114.0
const DECK_ROW: int = 3 ## duas fileiras de 3
const CARD_W: float = 112.0
const COLUMNS: int = 5
const SAME_H: int = 54
const MANY_NEW: int = 6 ## com mais novas que isso, o selo em todas só atrapalha

var profile: PlayerProfile
var audio: GameAudio
var _both: bool = false # aberta do menu: dá para arrumar os dois decks
var _same: Button # "Usar o mesmo deck nos dois modos"
var online: bool = false ## montando o deck do online, que pode ser outro
var _still: StillBackdrop # o que estava na tela, parado atrás da janela
var _dim: Control
var _views: Dictionary = {} # carta e estado dela -> CardView: mudar o deck só monta as que mudaram
var _used: Dictionary = {}
var _name: Label
var _count: Label
var _tabs: HBoxContainer
var _tab_buttons: Array[Button] = []
var _note: Label
var _rows: Array[HBoxContainer] = []
var _power: PowerHero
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
	_still = StillBackdrop.new()
	add_child(_still)
	add_child(_dim)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	(w["box"] as VBoxContainer).add_child(row)
	row.add_child(_build_deck())
	row.add_child(_build_collection())


func _build_deck() -> Control:
	var side := UiKit.panel(UiKit.PANEL_DARK, 14, 14)
	(side.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.ORANGE
	side.custom_minimum_size.x = LEFT_W
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	side.add_child(col)
	# Do menu, dá para arrumar os dois decks
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
	col.add_child(_tabs)
	for i: int in 2:
		var b := UiKit.button(["História e Solo", "Online"][i], _show_deck.bind(i == 1), Vector2(0, 42))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UiKit.BODY)
		_tabs.add_child(b)
		_tab_buttons.append(b)
	_power = PowerHero.new(LEFT_W - 28.0)
	_power.pressed.connect(func() -> void: power_requested.emit())
	col.add_child(_power)
	var head := HBoxContainer.new()
	col.add_child(head)
	_name = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	_name.add_theme_font_override("font", UiKit.font(700))
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_name)
	_count = UiKit.label("", UiKit.H2)
	_count.add_theme_font_override("font", UiKit.font(700))
	head.add_child(_count)
	_note = UiKit.text("", UiKit.BODY, LEFT_W - 28.0)
	col.add_child(_note)
	var cards := VBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cards.add_theme_constant_override("separation", 20)
	col.add_child(cards)
	for i: int in 2:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 20)
		cards.add_child(row)
		_rows.append(row)
	return side


func _build_collection() -> Control:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = RIGHT_W
	col.add_theme_constant_override("separation", 10)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	col.add_child(head)
	head.add_child(_build_info())
	var done := UiKit.primary(UiKit.button("Pronto", close, Vector2(160, 56)))
	done.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(done)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.y = 482 - (SAME_H + 10 if Unlocks.online_open else 0)
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	if Unlocks.online_open: # sem ela, os dois modos já usam o mesmo
		_same = _build_same()
		col.add_child(_same)
	return col


## Liga e desliga o deck único, com o interruptor desenhado à direita.
func _build_same() -> Button:
	var b := UiKit.paint(UiKit.button("Usar o mesmo deck nos dois modos", func() -> void: pass, Vector2(0, SAME_H)), UiKit.GRAY)
	b.toggle_mode = true
	# Ligado e com o mouse em cima, o tema pintaria de laranja, e o texto da direita sumiria
	b.add_theme_stylebox_override("hover_pressed", UiKit.button_box(UiKit.GRAY.lightened(0.12)))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	b.toggled.connect(_on_same)
	var about := UiKit.label("", UiKit.BODY, Color.WHITE)
	b.set_meta("about", about)
	about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	about.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	about.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	about.grow_vertical = Control.GROW_DIRECTION_BOTH
	about.offset_left = -92
	about.offset_right = -92
	b.add_child(about)
	b.draw.connect(func() -> void:
		var track := Rect2(b.size.x - 76.0, b.size.y * 0.5 - 15.0, 58, 30)
		b.draw_style_box(UiKit.flat(UiKit.SUCCESS if b.button_pressed else UiKit.PANEL_DARK, 15), track)
		b.draw_circle(Vector2(track.end.x - 15.0 if b.button_pressed else track.position.x + 15.0, track.get_center().y), 11.0, Color.WHITE, true, -1.0, true))
	return b


func _on_same(on: bool) -> void:
	profile.set_one_deck(on)
	profile.save()
	if audio != null:
		audio.play("click", 0.6)
	_show_deck(online)
	changed.emit()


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
	_title = UiKit.label("", UiKit.H3, UiKit.YELLOW)
	row.add_child(_title)
	var cost := ChalkIcon.new(22)
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	_cost_text = UiKit.label("", UiKit.BODY)
	row.add_child(_cost_text)
	_kind = UiKit.label("", UiKit.BODY)
	row.add_child(_kind)
	_about = UiKit.text("", UiKit.BODY, RIGHT_W - 200.0)
	col.add_child(_about)
	_where = UiKit.text("", UiKit.BODY, RIGHT_W - 200.0, UiKit.YELLOW)
	col.add_child(_where)
	return info


## `for_online`: o deck do online. `both`: com os botões para arrumar os dois.
func open(for_online: bool = false, both: bool = false) -> void:
	_fresh = profile.new_cards()
	_both = both
	_show_deck(for_online)
	_still.freeze()
	_dim.visible = true


func _show_deck(for_online: bool) -> void:
	online = for_online
	_incoming = ""
	_tabs.visible = _both and Unlocks.online_open and not profile.shares_deck()
	if _same != null:
		_same.set_pressed_no_signal(profile.shares_deck())
		(_same.get_meta("about") as Label).text = "Só as cartas já liberadas na história" if profile.shares_deck() else "História, Solo e Online"
		_same.queue_redraw()
	for i: int in 2:
		UiKit.tab(_tab_buttons[i], (i == 1) == online)
	_scroll.scroll_vertical = 0
	_refresh()
	_show_info(_deck()[0] if not _deck().is_empty() else Deck.BASE[0])


func close() -> void:
	if not is_open():
		return
	_dim.visible = false
	_still.thaw()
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
	_power.set_power(profile.power_in(online))


func _refresh() -> void:
	refresh_power()
	_name.text = "Deck do online" if profile.split_online(online) else "Seu deck"
	_count.text = "%d/%d" % [_deck().size(), Deck.MAX_SIZE]
	_count.add_theme_color_override("font_color", UiKit.TEXT if Deck.is_closed(_deck()) else UiKit.WARNING)
	_say()
	_used = {}
	for v: CardView in _views.values():
		if v.get_parent() != null:
			v.get_parent().remove_child(v)
	for row: HBoxContainer in _rows:
		UiKit.clear(row)
	for i: int in Deck.MAX_SIZE:
		_rows[i / DECK_ROW].add_child(_reuse(_deck()[i], "deck" + ("sai" if _incoming != "" else ""), _deck_card.bind(_deck()[i])) if i < _deck().size() else _hole(i >= Deck.MIN_SIZE))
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
	for key: String in _views:
		if not _used.has(key):
			(_views[key] as CardView).queue_free()
	_views = _used


## A carta de antes, se ela não mudou, ou uma nova de `build`. `state`: o que muda a cara dela.
func _reuse(id: String, state: String, build: Callable) -> CardView:
	var key: String = id + "|" + state
	_used[key] = _views[key] if _views.has(key) else build.call()
	var v: CardView = _used[key]
	v.scale = Vector2.ONE # saiu da tela no meio do aperto do botão
	return v


func _exit_tree() -> void:
	for v: CardView in _views.values():
		if v.get_parent() == null:
			v.queue_free()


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
	var head := UiKit.label("%s  (%d)" % [title, ids.size()], UiKit.BODY, UiKit.SOFT if locked else UiKit.TEXT)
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
		var mark: String = "entra" if id == _incoming else "nova" if _is_fresh(id) else ""
		grid.add_child(_reuse(id, "%s%s%s" % [locked, mark, _incoming != ""], _card.bind(id, locked)))


## A frase embaixo do nome do deck: o que fazer agora.
func _say() -> void:
	var left: int = Deck.MIN_SIZE - _deck().size()
	var color: Color = UiKit.SOFT
	if _incoming != "":
		_note.text = "Toque na carta que sai para %s entrar" % CardLibrary.get_card(_incoming).title
		color = UiKit.YELLOW
	elif left > 0:
		_note.text = "Escolha mais %s para poder jogar" % ("1 carta" if left == 1 else "%d cartas" % left)
		color = UiKit.WARNING
	elif _deck().size() < Deck.MAX_SIZE:
		_note.text = "Pronto para jogar. Cabe mais 1 carta, se quiser"
	elif profile.shares_deck():
		_note.text = "Vale em todos os modos, com o que a história já liberou"
	elif profile.split_online(online):
		_note.text = "Tudo liberado até a versão 1.0. Só cabe 1 lendária"
	else:
		_note.text = "Cada partida começa com 3 destas. Só cabe 1 lendária"
	_note.add_theme_color_override("font_color", color)


## Uma carta do deck. Tocar tira, ou troca pela que espera.
func _deck_card(id: String) -> Control:
	var v := CardView.new(id, DECK_CARD_W, false)
	v.pressed.connect(_on_deck_card.bind(id))
	v.mouse_entered.connect(_show_info.bind(id))
	v.focus_entered.connect(_show_info.bind(id))
	if _incoming != "":
		v.ready.connect(v.add_child.bind(_mark("Sai?", UiKit.ORANGE)))
	return v


## Lugar vazio. A sexta carta é opcional: não parece que falta algo.
func _hole(optional: bool) -> Control:
	var p := PanelContainer.new()
	var sb := UiKit.flat(Color(1, 1, 1, 0.04), 12)
	sb.border_color = Color(1, 1, 1, 0.16) if optional else UiKit.WARNING
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(DECK_CARD_W, DECK_CARD_W * 1.3)
	var l := UiKit.label("Mais uma\n(opcional)" if optional else "Falta\numa carta", UiKit.BODY, UiKit.SOFT if optional else UiKit.WARNING)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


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
	elif _is_fresh(id):
		top = _mark("Nova", UiKit.ERROR)
	if _incoming != "" and id != _incoming:
		v.modulate = Color(0.55, 0.53, 0.62)
	if top != null:
		# A carta monta o corpo no _ready, e isto vai por cima dele. Sem z_index: com ele, a etiqueta
		# passava na frente das janelas que abrem por cima desta tela
		v.ready.connect(v.add_child.bind(top))
	return v


## Ganha o selo de nova?
func _is_fresh(id: String) -> bool:
	return not online and id in _fresh and _fresh.size() <= MANY_NEW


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
	p.add_child(UiKit.label(text, UiKit.SMALL))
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


func _on_deck_card(id: String) -> void:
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
