class_name DeckScreen
extends Control
## Montar o deck: em cima, os lugares do deck e o poder; embaixo, todas as cartas do jogo, com cadeado
## nas que ainda faltam liberar na história. Um toque põe a carta; com o deck cheio, ela espera você
## tocar na que sai. As regras moram em `Deck`.

signal changed
signal closed
signal power_requested

const SLOT_W: float = 104.0
const CARD_W: float = 104.0
const COLUMNS: int = 9

var profile: PlayerProfile
var audio: GameAudio
var _dim: Control
var _count: Label
var _slots: HBoxContainer
var _note: Label
var _grid: GridContainer
var _scroll: ScrollContainer
var _power: Button
var _power_art: CenterContainer
var _title: Label
var _cost: ChalkIcon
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
	var w := UiKit.window(0.78, 10)
	_dim = w["dim"]
	add_child(_dim)
	var box: VBoxContainer = w["box"]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	head.add_child(UiKit.title_chip("Seu deck"))
	_count = UiKit.label("", 24, UiKit.YELLOW)
	head.add_child(_count)
	_note = UiKit.label("", 17, UiKit.SOFT)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_note)
	head.add_child(UiKit.primary(UiKit.button("Pronto", close, Vector2(160, 52))))

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	var tray := UiKit.panel(UiKit.PANEL_DARK, 14, 16)
	top.add_child(tray)
	_slots = HBoxContainer.new()
	_slots.add_theme_constant_override("separation", 14)
	tray.add_child(_slots)
	_power = UiKit.paint(UiKit.button("", func() -> void: power_requested.emit(), Vector2(138, 0)), UiKit.PURPLE)
	top.add_child(_power)
	var power_box := VBoxContainer.new()
	power_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	power_box.alignment = BoxContainer.ALIGNMENT_CENTER
	power_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_power.add_child(power_box)
	var power_head := UiKit.label("Poder", 16, UiKit.YELLOW)
	power_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	power_box.add_child(power_head)
	_power_art = CenterContainer.new()
	_power_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	power_box.add_child(_power_art)
	top.add_child(_build_info())

	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(1172, 372)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 18)
	_scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 23)
	_grid.add_theme_constant_override("v_separation", 26)
	pad.add_child(_grid)


## A carta em que o mouse está, ou a última tocada.
func _build_info() -> Control:
	var info := UiKit.panel(UiKit.PANEL_DARK, 14, 12)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	info.add_child(col)
	_title = UiKit.label("", 21, UiKit.YELLOW)
	col.add_child(_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	_cost = ChalkIcon.new(22)
	row.add_child(_cost)
	_cost_text = UiKit.label("", 16)
	row.add_child(_cost_text)
	_kind = UiKit.label("", 15)
	row.add_child(_kind)
	_about = UiKit.text("", 16, 288)
	col.add_child(_about)
	_where = UiKit.text("", 14, 288, UiKit.YELLOW)
	col.add_child(_where)
	return info


func open() -> void:
	_incoming = ""
	_fresh = profile.new_cards()
	_scroll.scroll_vertical = 0
	_refresh()
	_show_info(profile.deck[0] if not profile.deck.is_empty() else Deck.BASE[0])
	_dim.visible = true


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


## Trocou o poder na janela dele, que abre por cima desta.
func refresh_power() -> void:
	UiKit.clear(_power_art)
	_power_art.add_child(CardView.art_view(profile.power, 92))
	UiKit.tip(_power, CardLibrary.get_card(profile.power).title)


func _refresh() -> void:
	refresh_power()
	_count.text = "%d de %d" % [profile.deck.size(), Deck.SIZE]
	_count.add_theme_color_override("font_color", UiKit.YELLOW if Deck.is_closed(profile.deck) else UiKit.WARNING)
	_say()
	UiKit.clear(_slots)
	for i: int in Deck.SIZE:
		_slots.add_child(_slot(i))
	var kept: int = _scroll.scroll_vertical
	UiKit.clear(_grid)
	var mine: Array[String] = profile.cards()
	for id: String in Story.cards_at(Story.total()):
		_grid.add_child(_card(id, id in mine))
	_scroll.set_deferred("scroll_vertical", kept)


## A frase do alto: o que falta fazer.
func _say() -> void:
	var left: int = Deck.SIZE - profile.deck.size()
	var color: Color = UiKit.SOFT
	if _incoming != "":
		_note.text = "Toque na carta do deck que sai para %s entrar" % CardLibrary.get_card(_incoming).title
		color = UiKit.YELLOW
	elif left > 0:
		_note.text = "Escolha mais %s: sem o deck fechado você não joga" % ("1 carta" if left == 1 else "%d cartas" % left)
		color = UiKit.WARNING
	else:
		_note.text = "Toda partida sorteia 3 destas cartas. Só cabe 1 lendária"
	_note.add_theme_color_override("font_color", color)


func _slot(i: int) -> Control:
	if i >= profile.deck.size():
		var hole := UiKit.panel(Color(1, 1, 1, 0.05), 12, 0)
		hole.custom_minimum_size = Vector2(SLOT_W, SLOT_W * 1.3)
		var plus := UiKit.label("+", 44, UiKit.SOFT)
		plus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hole.add_child(plus)
		return hole
	var id: String = profile.deck[i]
	var v := CardView.new(id, SLOT_W, false)
	v.pressed.connect(_on_slot.bind(id))
	_watch(v, id)
	if _incoming != "":
		v.add_child(_mark("Sai?", UiKit.ORANGE))
	return v


func _card(id: String, mine: bool) -> Control:
	var v := CardView.new(id, CARD_W, false, not mine)
	v.mouse_filter = Control.MOUSE_FILTER_PASS # deixa arrastar para rolar no toque
	v.pressed.connect(_on_card.bind(id))
	_watch(v, id)
	if not mine:
		var lock := PowerPicker.padlock(CARD_W * 0.8)
		lock.modulate = Color.WHITE
		lock.z_index = 1 # a carta monta o corpo dela depois, por cima dos filhos de antes
		lock.position = Vector2(CARD_W * 0.1, CARD_W * 0.06)
		v.add_child(lock)
	elif id == _incoming:
		v.add_child(_mark("Entra", UiKit.SUCCESS))
	elif id in profile.deck:
		v.modulate = Color(0.55, 0.53, 0.62)
		v.add_child(_mark("No deck", UiKit.GRAY))
	elif id in _fresh:
		v.add_child(_mark("Nova", UiKit.ERROR))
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
	p.z_index = 1
	p.add_child(UiKit.label(text, 14))
	p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_left = 8
	p.offset_right = 8
	p.offset_top = -8
	return p


func _watch(v: CardView, id: String) -> void:
	v.mouse_entered.connect(_show_info.bind(id))
	v.focus_entered.connect(_show_info.bind(id))


func _show_info(id: String) -> void:
	var card: CardData = CardLibrary.get_card(id)
	_title.text = card.title
	_cost_text.text = str(card.cost)
	_kind.text = "%s • %s" % [card.target_name(), card.rarity_name()]
	_kind.add_theme_color_override("font_color", CardFrame.COLORS[card.rarity])
	_about.text = card.description
	var owner_at: int = Story.card_owner(id)
	_where.visible = not id in profile.cards()
	if _where.visible:
		_where.text = "Vença %s na história (Ato %d)" % [Story.title_of(owner_at), int(Story.locate(owner_at)["act"]) + 1]


func _on_card(id: String) -> void:
	_show_info(id)
	if not id in profile.cards():
		return
	if id in profile.deck:
		_drop(id)
	elif id == _incoming:
		_incoming = ""
		_refresh()
	elif Deck.fits(profile.deck, id):
		profile.deck.append(id)
		_deck_changed()
	elif CardLibrary.is_legendary(id) and not Deck.legendaries(profile.deck).is_empty():
		_swap(Deck.legendaries(profile.deck)[0], id) # só cabe uma: entra no lugar da outra
	else:
		_incoming = id
		_refresh()


func _on_slot(id: String) -> void:
	_show_info(id)
	if _incoming != "":
		_swap(id, _incoming)
	else:
		_drop(id)


func _drop(id: String) -> void:
	profile.deck.erase(id)
	_incoming = ""
	_deck_changed()


func _swap(old: String, fresh: String) -> void:
	profile.deck[profile.deck.find(old)] = fresh
	_incoming = ""
	_deck_changed()


func _deck_changed() -> void:
	if audio != null:
		audio.play("card_draw", 0.7)
	profile.save()
	_refresh()
	changed.emit()
