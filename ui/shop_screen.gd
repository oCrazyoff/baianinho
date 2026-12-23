class_name ShopScreen
extends ColorRect
## A loja: tacos, roupas e acessórios e mesas dos adversários já vencidos na história.
## Só enfeites, comprados com as moedas do jogo (ShopCatalog).
## À esquerda, o item girando em 3D e o botão de comprar ou usar; à direita, os cartões.

signal closed
## Comprou, vestiu ou tirou alguma coisa.
signal changed
signal story_requested

const TABS: Array[Array] = [["Tacos", ShopCatalog.CUE], ["Roupas e acessórios", ShopCatalog.PART], ["Mesas", ShopCatalog.TABLE]]
const CARD := Vector2(166, 178)
const LOCKED := Color(0.5, 0.49, 0.6) # foto de item trancado
const PREVIEW := Vector2(400, 322)

var profile: PlayerProfile
var audio: GameAudio
## Dá para ir à história daqui? (não, com uma sala online aberta)
var story_allowed: bool = true

var _tab: int = 0
var _item: Dictionary = {}
var _cards: Dictionary = {} # id -> Button
var _tab_buttons: Array[Button] = []
var _tab_badges: Array[Control] = []
var _grid: GridContainer
var _scroll: ScrollContainer
var _preview: ShopPreview
var _thumbs: ShopThumbs
var _name: Label
var _about: Label
var _state: CoinText
var _action: Button
var _coin_icon: GameIcon
var _coins: Label
var _shown_coins: float = 0.0
var _coin_tween: Tween
var _ask: Control


func _init() -> void:
	color = Color(Color("0c0a16"), 0.86)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	_thumbs = ShopThumbs.new()
	add_child(_thumbs)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiKit.panel(UiKit.PANEL, 20, 20)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(_build_header())
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	box.add_child(body)
	body.add_child(_build_item_side())
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size = Vector2(CARD.x * 4 + 10 * 3 + 32, 548)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	var margin := MarginContainer.new() # folga para o cartão crescer sem ser cortado
	for side: String in ["left", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_theme_constant_override("margin_right", 14)
	_scroll.add_child(margin)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 16)
	margin.add_child(list)
	list.add_child(_grid)
	if Story.OPEN_ACTS < Story.ACTS.size():
		var more := UiKit.label("Mais itens chegam junto com o próximo ato da história", 17, UiKit.SOFT)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(more)


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiKit.title_chip("Loja"))
	for i: int in TABS.size():
		var b := UiKit.button(TABS[i][0], func() -> void: _open_tab(i), Vector2(130, 48))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_tab_buttons.append(b)
		var badge := UiKit.badge("")
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
		badge.offset_top = -9
		b.add_child(badge)
		_tab_badges.append(badge)
	var space := Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(space)
	var purse := UiKit.panel(UiKit.PANEL_DARK, 12, 8)
	purse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(purse)
	var pr := HBoxContainer.new()
	pr.add_theme_constant_override("separation", 8)
	purse.add_child(pr)
	_coin_icon = GameIcon.new("coins", Color.WHITE)
	_coin_icon.custom_minimum_size = Vector2(32, 32)
	pr.add_child(_coin_icon)
	_coins = UiKit.label("0", 22)
	_coins.custom_minimum_size.x = 64
	_coins.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pr.add_child(_coins)
	var back := UiKit.paint(UiKit.button("Voltar", close, Vector2(120, 48)), UiKit.GRAY)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(back)
	return row


func _build_item_side() -> Control:
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = PREVIEW.x
	side.add_theme_constant_override("separation", 8)
	var frame := UiKit.panel(UiKit.PANEL_DARK, 14, 4)
	side.add_child(frame)
	_preview = ShopPreview.new(PREVIEW)
	frame.add_child(_preview)
	_name = UiKit.label("", 26, UiKit.YELLOW)
	side.add_child(_name)
	_about = UiKit.text("", 17, PREVIEW.x, UiKit.SOFT)
	side.add_child(_about)
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(space)
	_state = CoinText.new("", 17, UiKit.TEXT, PREVIEW.x)
	side.add_child(_state)
	_action = UiKit.primary(UiKit.button("", _on_action, Vector2(PREVIEW.x, 62)))
	_action.add_theme_font_size_override("font_size", 24)
	side.add_child(_action)
	return side


func open(tab: int = -1) -> void:
	visible = true
	_set_coins(profile.coins)
	# Abre na primeira seção com novidade
	var fresh: Array[String] = profile.new_items()
	if tab < 0:
		tab = 0
		for i: int in range(TABS.size() - 1, -1, -1):
			if fresh.any(func(id: String) -> bool: return ShopCatalog.find(id)["type"] == TABS[i][1]):
				tab = i
	_open_tab(tab)
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.15)


func close() -> void:
	if _ask != null:
		_close_ask()
		return
	_thumbs.cancel()
	visible = false
	closed.emit()


func _open_tab(i: int) -> void:
	_tab = i
	_thumbs.cancel()
	UiKit.clear(_grid)
	_cards.clear()
	_scroll.scroll_vertical = 0
	var fresh: Array[String] = profile.new_items()
	var items: Array[Dictionary] = ShopCatalog.on_display(TABS[i][1])
	var seen: bool = false
	for it: Dictionary in items:
		_add_card(it, it["id"] in fresh)
		if it["id"] in fresh: # visto: na próxima visita já não é novidade
			profile.seen_items.append(it["id"])
			seen = true
	if seen:
		profile.save()
		changed.emit()
	_refresh_tabs()
	# Começa pelo que está em uso, senão pelo primeiro que dá para comprar
	var pick: Dictionary = items[0]
	for it: Dictionary in items:
		if _open_to_buy(it) and not _open_to_buy(pick):
			pick = it
	for it: Dictionary in items:
		if profile.is_wearing(it):
			pick = it
	_select(pick)


func _open_to_buy(it: Dictionary) -> bool:
	return ShopCatalog.is_open(it, profile.story_step) and not profile.owns(it["id"])


func _refresh_tabs() -> void:
	var fresh: Array[String] = profile.new_items()
	for i: int in TABS.size():
		UiKit.paint(_tab_buttons[i], UiKit.PURPLE if i == _tab else UiKit.GRAY)
		var n: int = fresh.filter(func(id: String) -> bool: return ShopCatalog.find(id)["type"] == TABS[i][1]).size()
		UiKit.set_badge(_tab_badges[i], str(n) if n > 0 else "")


# --- cartões ---------------------------------------------------------------------

func _add_card(it: Dictionary, fresh: bool) -> void:
	var b := UiKit.button("", func() -> void: _select(it), CARD)
	b.mouse_filter = Control.MOUSE_FILTER_PASS # arrastar em cima dele também rola a lista
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	box.offset_bottom = -10
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	b.add_child(box)
	var photo := TextureRect.new()
	photo.custom_minimum_size = Vector2(0, 104)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(photo)
	_thumbs.fill(it, photo)
	var lock := GameIcon.new("lock", UiKit.TEXT)
	lock.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lock.offset_left = -21
	lock.offset_right = 21
	lock.offset_top = -21
	lock.offset_bottom = 21
	photo.add_child(lock)
	var title := UiKit.label(it["name"], 15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.size_flags_vertical = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 22
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var icon := GameIcon.new("coins", Color.WHITE)
	icon.custom_minimum_size = Vector2(22, 22)
	row.add_child(icon)
	var note := UiKit.label("", 15)
	row.add_child(note)
	if fresh:
		var badge := UiKit.badge("NOVO")
		badge.position = Vector2(8, 8)
		b.add_child(badge)
	b.set_meta("item", it)
	b.set_meta("parts", [photo, lock, icon, note])
	_grid.add_child(b)
	_cards[it["id"]] = b
	_refresh_card(b)


func _refresh_card(b: Button) -> void:
	var it: Dictionary = b.get_meta("item")
	var parts: Array = b.get_meta("parts")
	var icon: GameIcon = parts[2]
	var note: Label = parts[3]
	var locked: bool = not profile.owns(it["id"]) and not ShopCatalog.is_open(it, profile.story_step)
	(parts[0] as TextureRect).modulate = LOCKED if locked else Color.WHITE
	# O cadeado é filho da foto escura: volta à cor cheia dele
	(parts[1] as GameIcon).modulate = Color(1.0 / LOCKED.r, 1.0 / LOCKED.g, 1.0 / LOCKED.b)
	(parts[1] as GameIcon).visible = locked
	icon.visible = not locked
	# Nome comprido termina em "...", sem empurrar o cartão
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL if locked else Control.SIZE_SHRINK_CENTER
	note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS if locked else TextServer.OVERRUN_NO_TRIMMING
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if locked:
		note.text = "Vença %s" % Story.short_name(it["owner"])
	elif not profile.owns(it["id"]):
		icon.kind = "coins"
		icon.color = Color.WHITE
		note.text = str(it["price"])
	else:
		icon.kind = "check"
		icon.color = UiKit.SUCCESS
		note.text = "Em uso" if profile.is_wearing(it) else "É seu"
	note.add_theme_color_override("font_color", UiKit.SOFT if locked else UiKit.TEXT)
	var chosen: bool = it["id"] == _item.get("id", "")
	for state: String in ["normal", "hover", "pressed"]:
		var sb: StyleBoxFlat = UiKit.button_box(UiKit.PANEL_LIGHT if state != "hover" else UiKit.PANEL_LIGHT.lightened(0.1))
		if chosen:
			sb.set_border_width_all(3)
			sb.border_color = UiKit.ORANGE
		b.add_theme_stylebox_override(state, sb)


func _select(it: Dictionary) -> void:
	_item = it
	_preview.show_item(it, profile.look())
	_refresh_item()


# --- o item escolhido ------------------------------------------------------------

func _refresh_item() -> void:
	for b: Button in _cards.values():
		_refresh_card(b)
	_name.text = _item["name"]
	_about.text = _item["about"]
	var who: String = Story.short_name(_item["owner"])
	var price: int = _item["price"]
	if profile.owns(_item["id"]):
		var on: bool = profile.is_wearing(_item)
		_state.write(_table_note() if _item["type"] == ShopCatalog.TABLE else "Este item é seu")
		_set_action("Tirar" if on else "Usar", UiKit.GRAY if on else UiKit.ORANGE)
	elif not ShopCatalog.is_open(_item, profile.story_step):
		_state.write("Vença %s na história para poder comprar por %d moedas" % [who, price])
		if story_allowed:
			_set_action("Ir para a história", UiKit.BLUE)
		else:
			_set_action("Ainda trancado", UiKit.GRAY, false)
	elif profile.coins < price:
		_state.write("Faltam %d moedas. Você ganha moedas em toda partida" % (price - profile.coins))
		_set_action("Comprar por %d" % price, UiKit.GRAY, false)
	else:
		_state.write("De %s. Só enfeite: não muda a partida" % who)
		_set_action("Comprar por %d" % price, UiKit.ORANGE)


func _table_note() -> String:
	return "Vale nas suas partidas. No online, vale a mesa de quem criou a sala"


func _set_action(text: String, color_of: Color, enabled: bool = true) -> void:
	_action.text = text
	_action.disabled = not enabled
	UiKit.paint(_action, color_of)
	_action.add_theme_color_override("font_outline_color", Color("8a4300") if color_of == UiKit.ORANGE else UiKit.OUTLINE)


func _on_action() -> void:
	if profile.owns(_item["id"]):
		profile.wear(_item, not profile.is_wearing(_item))
		_saved()
		_pop(_cards[_item["id"]])
	elif ShopCatalog.is_open(_item, profile.story_step):
		_ask_buy()
	else:
		close()
		story_requested.emit()


func _saved() -> void:
	profile.save()
	_refresh_item()
	changed.emit()


# --- compra ----------------------------------------------------------------------

func _ask_buy() -> void:
	var price: int = _item["price"]
	var w := UiKit.window(0.7, 14)
	_ask = w["dim"]
	_ask.visible = true
	add_child(_ask)
	var box: VBoxContainer = w["box"]
	var photo := TextureRect.new()
	photo.custom_minimum_size = Vector2(300, 190)
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	box.add_child(photo)
	_thumbs.fill(_item, photo)
	box.add_child(CoinText.new("Comprar %s por %d moedas?" % [_item["name"], price], 24, UiKit.TEXT, 540))
	box.add_child(CoinText.new("Você fica com %d moedas" % (profile.coins - price), 17, UiKit.SOFT, 460))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	row.add_child(UiKit.paint(UiKit.button("Agora não", _close_ask, Vector2(200, 58)), UiKit.GRAY))
	var yes := UiKit.primary(UiKit.button("Comprar", _buy, Vector2(200, 58)))
	yes.add_theme_font_size_override("font_size", 24)
	row.add_child(yes)


func _close_ask() -> void:
	if _ask != null:
		_ask.queue_free()
		_ask = null


func _buy() -> void:
	_close_ask()
	if not profile.buy_item(_item["id"]):
		return
	if audio:
		audio.play("chips", 0.9)
	_spend_animation()
	_saved()
	_preview.cheer()


## As moedas voam do saldo até o cartão, que pula quando elas chegam.
func _spend_animation() -> void:
	if _coin_tween:
		_coin_tween.kill()
	_coin_tween = create_tween()
	_coin_tween.tween_method(_set_coins, _shown_coins, float(profile.coins), 0.7)
	var card: Button = _cards[_item["id"]]
	var from: Vector2 = _coin_icon.get_global_rect().get_center()
	var to: Vector2 = card.get_global_rect().get_center()
	for i: int in 7:
		var coin := GameIcon.new("coins", Color.WHITE)
		coin.size = Vector2(34, 34)
		coin.pivot_offset = coin.size * 0.5
		coin.modulate.a = 0.0
		add_child(coin)
		var middle: Vector2 = from.lerp(to, 0.45) + Vector2(randf_range(-60, 60), randf_range(-110, -30))
		var fly := func(t: float) -> void:
			var p: Vector2 = from.lerp(middle, t).lerp(middle.lerp(to, t), t)
			coin.global_position = p - coin.size * 0.5
			coin.modulate.a = minf(t * 8.0, 1.0)
			coin.scale = Vector2.ONE * lerpf(1.0, 0.6, t)
		var tw := coin.create_tween()
		tw.tween_interval(i * 0.05)
		tw.tween_method(fly, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(coin.queue_free)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(card):
			_pop(card))


func _set_coins(v: float) -> void:
	_shown_coins = v
	_coins.text = str(roundi(v))


func _pop(c: Control) -> void:
	c.pivot_offset = c.size * 0.5
	var tw := c.create_tween()
	tw.tween_property(c, "scale", Vector2.ONE * 1.1, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
