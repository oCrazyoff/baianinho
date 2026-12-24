class_name MainMenu
extends Control
## Menu principal, por cima do salão com os personagens. Cada coisa no seu canto (pedido do dono):
## perfil em cima à esquerda; moedas, configurações e sair em cima à direita; Meu deck, Personalizar
## e Loja numa coluna à esquerda; a logo e o Jogar, bem grande, à direita. O meio fica para o personagem.
## Os grupos ficam presos às bordas, então a tela larga do celular só abre mais o meio.

signal play_requested
signal deck_requested
signal customize_requested
signal shop_requested
signal settings_requested
signal profile_requested
signal quit_requested

const EDGE: float = 28.0 ## distância das bordas
const TILE := Vector2(164, 148)
const GAP: int = 16
const ENTER_TIME: float = 0.45

static var layout: String = "A" # PROTÓTIPO

var _profile_button: Button
var _name_label: Label
var _level_label: Label
var _xp_bar: ProgressBar
var _coins_label: Label
var _deck_badge: PanelContainer
var _shop_badge: PanelContainer
var _deck_fan: _Fan
var _enters: Array[Array] = [] # [controle, de onde entra]


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_build_profile()
	_build_corner()
	match layout:
		"A": _layout_a()
		"B": _layout_b()
		"C": _layout_c()
	_build_version()
	visibility_changed.connect(_enter)
	_enter()


func refresh(profile: PlayerProfile) -> void:
	_name_label.text = profile.name
	_level_label.text = "Nv. %d " % profile.level
	_xp_bar.max_value = profile.xp_to_next()
	_xp_bar.value = profile.xp
	_coins_label.text = str(profile.coins)
	var cards: int = profile.new_cards().size()
	UiKit.set_badge(_deck_badge, str(cards) if cards > 0 else "")
	var items: int = profile.new_items().size()
	UiKit.set_badge(_shop_badge, "%d novidade%s" % [items, "" if items == 1 else "s"] if items > 0 else "")
	_deck_fan.show_cards(profile.deck)


# --- layouts (PROTÓTIPO) --------------------------------------------------------

func _tiles(size_: Vector2) -> Array[Button]:
	var deck := _tile("Meu deck", UiKit.BLUE, size_, deck_requested)
	_deck_fan = _Fan.new(size_.y * 0.33)
	_deck_fan.position = Vector2(size_.x * 0.5, size_.y * 0.37)
	deck.add_child(_deck_fan)
	_deck_badge = _corner_badge(deck)
	var custom := _tile("Personalizar", UiKit.BLUE, size_, customize_requested, "wardrobe")
	var shop := _tile("Loja", UiKit.PURPLE, size_, shop_requested, "shop")
	_shop_badge = _corner_badge(shop)
	return [deck, custom, shop]


func _logo(size_: Vector2, preset: Control.LayoutPreset, at: Vector2) -> void:
	_place(_Logo.new(size_), preset, at, size_, Vector2(0, -40))


func _layout_a() -> void:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", GAP)
	for b: Button in _tiles(TILE):
		col.add_child(b)
	var tall: float = TILE.y * 3 + GAP * 2
	_place(col, Control.PRESET_CENTER_LEFT, Vector2(EDGE, 40 - tall * 0.5), Vector2(TILE.x, tall), Vector2(-60, 0))
	_logo(Vector2(372, 264), Control.PRESET_TOP_RIGHT, Vector2(-EDGE - 372, 104))
	_place(_play_button(Vector2(372, 116)), Control.PRESET_BOTTOM_RIGHT, Vector2(-EDGE - 372, -EDGE - 116), Vector2(372, 116), Vector2(60, 0))


func _layout_b() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	var t := _tiles(Vector2(176, 132))
	row.add_child(t[0])
	row.add_child(t[1])
	row.add_child(_play_button(Vector2(380, 132)))
	row.add_child(t[2])
	row.add_child(_tile("Configurações", UiKit.GRAY, Vector2(176, 132), settings_requested, "settings"))
	var wide: float = 176 * 4 + 380 + GAP * 4
	_place(row, Control.PRESET_CENTER_BOTTOM, Vector2(-wide * 0.5, -EDGE - 132), Vector2(wide, 132), Vector2(0, 60))
	_logo(Vector2(300, 212), Control.PRESET_CENTER_TOP, Vector2(-150, 8))


func _layout_c() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", GAP)
	box.add_child(_play_button(Vector2(480, 150)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	box.add_child(row)
	for b: Button in _tiles(Vector2(149, 148)):
		row.add_child(b)
	_place(box, Control.PRESET_BOTTOM_RIGHT, Vector2(-EDGE - 480, -EDGE - 314), Vector2(480, 314), Vector2(60, 0))
	_logo(Vector2(372, 264), Control.PRESET_TOP_RIGHT, Vector2(-EDGE - 426, 92))


# --- peças ------------------------------------------------------------------------

func _place(c: Control, preset: Control.LayoutPreset, at: Vector2, area: Vector2, from: Vector2) -> void:
	add_child(c)
	c.set_anchors_preset(preset)
	c.offset_left = at.x
	c.offset_top = at.y
	c.offset_right = at.x + area.x
	c.offset_bottom = at.y + area.y
	_enters.append([c, from])


## Card do jogador: coroa, nome, nível e barra de XP. Abre o perfil.
func _build_profile() -> void:
	_profile_button = Button.new()
	for style: String in ["normal", "hover", "pressed"]:
		var sb := UiKit.button_box(UiKit.PANEL if style == "normal" else UiKit.PANEL_LIGHT, style == "pressed")
		sb.set_corner_radius_all(16)
		_profile_button.add_theme_stylebox_override(style, sb)
	_profile_button.pressed.connect(profile_requested.emit)
	UiKit.tip(_profile_button, "Ver o seu perfil e as suas estatísticas")
	_place(_profile_button, Control.PRESET_TOP_LEFT, Vector2(EDGE, 24), Vector2.ZERO, Vector2(0, -40))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.position = Vector2(14, 10)
	row.minimum_size_changed.connect(func() -> void: # o botão acompanha o tamanho do nome
		_profile_button.custom_minimum_size = row.get_combined_minimum_size() + Vector2(28, 24)
		_profile_button.size = Vector2.ZERO)
	_profile_button.add_child(row)
	var crown := GameIcon.new("crown", GameIcon.GOLD)
	crown.custom_minimum_size = Vector2(52, 52)
	row.add_child(crown)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	row.add_child(info)
	_name_label = UiKit.label("Jogador", 22)
	info.add_child(_name_label)
	var lv_row := HBoxContainer.new()
	lv_row.add_theme_constant_override("separation", 8)
	info.add_child(lv_row)
	_level_label = UiKit.label("Nv. 1", 16, UiKit.SOFT)
	lv_row.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(150, 12)
	_xp_bar.show_percentage = false
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.add_theme_stylebox_override("background", _bar_box(Color("12121c")))
	_xp_bar.add_theme_stylebox_override("fill", _bar_box(UiKit.BLUE.lightened(0.15)))
	lv_row.add_child(_xp_bar)
	row.add_child(UiKit.label("›", 34, UiKit.SOFT)) # dá para tocar
	for part: Control in [row, info, lv_row, _xp_bar]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Canto de cima à direita: moedas, configurações e sair.
func _build_corner() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	_place(row, Control.PRESET_TOP_RIGHT, Vector2(-EDGE - 400, 24), Vector2(400, 64), Vector2(0, -40))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coins := UiKit.panel(UiKit.PANEL, 16, 10)
	coins.custom_minimum_size.x = 130
	row.add_child(coins)
	var inner := HBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	coins.add_child(inner)
	var coin := GameIcon.new("coins", Color.WHITE)
	coin.custom_minimum_size = Vector2(36, 36)
	inner.add_child(coin)
	_coins_label = UiKit.label("0", 22)
	_coins_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inner.add_child(_coins_label)
	if layout != "B":
		row.add_child(_corner_button("settings", "Configurações", settings_requested))
	if OS.get_name() != "Web":
		row.add_child(_corner_button("exit", "Sair do jogo", quit_requested))


func _corner_button(icon: String, hint: String, on_press: Signal) -> IconButton:
	var b := IconButton.new(icon, 64)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(on_press.emit)
	UiKit.tip(b, hint)
	return b


## Botão grande com o desenho em cima e o nome embaixo.
func _tile(title: String, color: Color, area: Vector2, on_press: Signal, icon: String = "") -> Button:
	var b := UiKit.paint(UiKit.button(title, on_press.emit, area), color)
	b.add_theme_font_size_override("font_size", 20)
	for style: String in ["normal", "hover", "pressed"]:
		var sb := b.get_theme_stylebox(style) as StyleBoxFlat
		sb.set_corner_radius_all(18)
		sb.content_margin_left = 6
		sb.content_margin_right = 6
		sb.content_margin_top = area.y * 0.66 # o nome fica na parte de baixo
	if icon != "":
		var ic := GameIcon.new(icon, GameIcon.WHITE)
		ic.size = Vector2.ONE * area.y * 0.48
		ic.position = Vector2((area.x - ic.size.x) * 0.5, area.y * 0.12)
		b.add_child(ic)
	return b


func _play_button(area: Vector2) -> Button:
	var b := UiKit.primary(UiKit.button("Jogar", play_requested.emit, area))
	b.add_theme_font_override("font", UiKit.font(900))
	b.add_theme_font_size_override("font_size", 46)
	b.add_theme_constant_override("outline_size", 10)
	for style: String in ["normal", "hover", "pressed"]:
		var sb := b.get_theme_stylebox(style) as StyleBoxFlat
		sb.set_corner_radius_all(22)
		sb.content_margin_left = 72 # lugar da seta, para os dois ficarem juntos no meio
	var arrow := GameIcon.new("play", GameIcon.WHITE)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	arrow.offset_left = -126
	arrow.offset_right = -46
	arrow.offset_top = -42
	arrow.offset_bottom = 38
	b.add_child(arrow)
	b.add_child(_Shine.new())
	return b


## Selo de novidade no canto de um botão.
func _corner_badge(b: Control) -> PanelContainer:
	var badge := UiKit.badge("")
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_top = -8
	badge.offset_right = 8
	b.add_child(badge)
	return badge


## Versão, para saber em qual você está jogando.
func _build_version() -> void:
	var version := UiKit.label("v%s" % ProjectSettings.get_setting("application/config/version", ""), 14, UiKit.SOFT)
	add_child(version)
	version.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	version.grow_vertical = Control.GROW_DIRECTION_BEGIN
	version.offset_left = EDGE
	version.offset_top = -8
	version.offset_bottom = -8


func _bar_box(color: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(6)
	return sb


## Cada grupo entra pela borda mais perto. Só o desenho anda: o clique já vale no lugar certo.
func _enter() -> void:
	if not is_visible_in_tree():
		return
	for i: int in _enters.size():
		var c: Control = _enters[i][0]
		c.offset_transform_enabled = true
		c.offset_transform_visual_only = true
		c.offset_transform_position = _enters[i][1]
		c.modulate.a = 0.0
		var tw := c.create_tween().set_parallel()
		tw.tween_property(c, "offset_transform_position", Vector2.ZERO, ENTER_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK).set_delay(i * 0.05)
		tw.tween_property(c, "modulate:a", 1.0, ENTER_TIME * 0.6).set_delay(i * 0.05)


## Três cartas do deck em leque, com o formato e a cor da raridade de cada uma.
class _Fan extends Control:
	var _wide: float
	var _shown: Array[String] = []

	func _init(wide: float) -> void:
		_wide = wide
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_cards(deck: Array[String]) -> void:
		# As mais raras primeiro; a melhor fica no meio, na frente
		var best: Array[String] = deck.duplicate()
		best.sort_custom(func(a: String, b: String) -> bool:
			return CardLibrary.get_card(a).rarity > CardLibrary.get_card(b).rarity)
		best = best.slice(0, 3)
		if best == _shown:
			return
		_shown = best
		UiKit.clear(self)
		for i: int in range(best.size() - 1, -1, -1):
			var side: float = [0.0, -1.0, 1.0][i]
			var card := _mini(best[i])
			card.position = Vector2(side * _wide * 0.72 - card.size.x * 0.5, absf(side) * _wide * 0.1 - card.size.y * 0.5)
			card.pivot_offset = card.size * 0.5
			card.rotation = side * 0.2
			add_child(card)

	func _mini(id: String) -> Control:
		var data: CardData = CardLibrary.get_card(id)
		var c := Control.new()
		c.size = Vector2(_wide, _wide * 1.3)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var frame := CardFrame.create(data.rarity, CardView.type_color(data))
		c.add_child(frame)
		var art := CardView.art_view(id, _wide * 0.86)
		art.position = Vector2(_wide * 0.07, _wide * 0.22)
		c.add_child(art)
		c.add_child(frame.front())
		return c


## Reflexo que passa pelo Jogar de vez em quando, para chamar o olho.
class _Shine extends Control:
	const EVERY: float = 4.0
	const TIME: float = 0.7
	var _time: float = 0.0

	func _init() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _process(delta: float) -> void:
		var was: bool = _time < TIME
		_time = fmod(_time + delta, EVERY)
		if was or _time < TIME:
			queue_redraw()

	func _draw() -> void:
		if _time >= TIME:
			return
		var w: float = 46.0
		var lean: float = size.y * 0.45
		var x: float = lerpf(-w - lean, size.x + w, _time / TIME)
		var top: float = 4.0
		var low: float = size.y - 8.0
		var glow := Color(1, 1, 1, 0.32)
		var none := Color(1, 1, 1, 0.0)
		for half: Array in [[x, x + w * 0.5, none, glow], [x + w * 0.5, x + w, glow, none]]:
			draw_polygon(PackedVector2Array([Vector2(half[0] + lean, top), Vector2(half[1] + lean, top), Vector2(half[1], low), Vector2(half[0], low)]),
				PackedColorArray([half[2], half[3], half[3], half[2]]))


class _Logo extends TextureRect:
	func _init(area: Vector2) -> void:
		texture = preload("res://assets/ui/logo.png")
		custom_minimum_size = area
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		mouse_filter = Control.MOUSE_FILTER_IGNORE
