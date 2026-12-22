class_name HandView
extends Control
## A mão de cartas durante a partida: cartas embaixo no centro, giz ao lado,
## painel com a explicação da carta escolhida, efeitos ativos e o anúncio
## "Fulano usou...". Um toque escolhe a carta, outro (ou o botão Usar) joga.
## Só mostra e emite sinais; não conhece as regras.

signal play_requested(index: int)

const CARD_W: float = 98.0
const PEEK: float = 4.0 # quanto a carta fica escondida embaixo da tela

var _cards_root: Control
var _chalk: _ChalkMeter
var _info: PanelContainer
var _info_title: Label
var _info_tag: Label
var _info_desc: Label
var _use: Button
var _hint: Label
var _effects: VBoxContainer
var _banner: Control
var _banner_tween: Tween
var _views: Array[CardView] = []
var _ids: Array[String] = []
var _reasons: Array[String] = []
var _selected: int = -1
var _open: bool = true


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_cards_root = Control.new()
	_cards_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_root)

	_chalk = _ChalkMeter.new()
	_chalk.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(_chalk)

	_info = UiKit.panel(UiKit.PANEL_DARK, 16, 14)
	_info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_info.offset_bottom = -178
	_info.offset_top = -178
	add_child(_info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_info.add_child(row)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	_info_title = UiKit.label("", 24, UiKit.YELLOW)
	texts.add_child(_info_title)
	_info_tag = UiKit.label("", 15, UiKit.SOFT)
	texts.add_child(_info_tag)
	_info_desc = UiKit.text("", 19, 380)
	texts.add_child(_info_desc)
	_use = UiKit.primary(UiKit.button("Usar", _play_selected, Vector2(120, 60)))
	_use.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_use.add_theme_font_size_override("font_size", 24)
	_use.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_use)
	_info.visible = false

	# Regra sempre à vista: como se ganha carta
	_hint = UiKit.label("", 16, UiKit.YELLOW)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -168
	_hint.offset_bottom = -146
	add_child(_hint)

	_effects = VBoxContainer.new()
	_effects.position = Vector2(24, 104)
	_effects.add_theme_constant_override("separation", 6)
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_effects)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var key: int = (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_5 and key - KEY_1 < _views.size():
		_on_card_pressed(key - KEY_1)
		get_viewport().set_input_as_handled()


## Mostra a mão. `reasons[i]` diz por que a carta não pode ser usada ("" = pode).
func set_hand(ids: Array[String], chalk: int, max_chalk: int, reasons: Array[String]) -> void:
	_reasons = reasons.duplicate()
	_chalk.set_value(chalk, max_chalk)
	_hint.text = "Mão cheia: use uma carta para poder ganhar outra" if ids.size() >= CardSystem.MAX_HAND else "Encaçape uma bola sua, sem falta, e ganhe 1 carta"
	if ids != _ids or _views.size() != ids.size():
		var old: int = _ids.size()
		_ids = ids.duplicate()
		UiKit.clear(_cards_root)
		_views.clear()
		for i: int in ids.size():
			var v := CardView.new(ids[i], CARD_W, false)
			v.focus_mode = Control.FOCUS_NONE
			v.pressed.connect(_on_card_pressed.bind(i))
			_cards_root.add_child(v)
			_views.append(v)
			if i >= old:
				v.position = Vector2(400, 40) # carta nova entra voando da direita
			else:
				v.position = _slot(i)
	_select(-1)


func set_open(v: bool) -> void:
	_open = v
	_select(-1)


func toggle_open() -> void:
	set_open(not _open)


func _slot(i: int) -> Vector2:
	var step: float = CARD_W + 10.0
	var h: float = CARD_W * 1.3
	var x: float = (i - _views.size() * 0.5) * step + 5.0
	var y: float = -h + PEEK
	if i == _selected:
		y = -h - 26.0
	elif not _open:
		y = 10.0
	return Vector2(x, y)


func _select(i: int) -> void:
	_selected = i if i >= 0 and i < _views.size() else -1
	for k: int in _views.size():
		var usable: bool = _reasons[k] == ""
		_views[k].modulate = Color.WHITE if usable or k == _selected else Color(0.55, 0.52, 0.62)
		_views[k].z_index = 1 if k == _selected else 0
		var tw := _views[k].create_tween()
		tw.tween_property(_views[k], "position", _slot(k), 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_chalk.offset_left = -_views.size() * 0.5 * (CARD_W + 10.0) - 92.0
	_chalk.offset_top = -104.0
	_chalk.visible = _open
	_info.visible = _selected >= 0
	_hint.visible = _open and _selected < 0
	if _selected >= 0:
		var c: CardData = _views[_selected].card
		_info_title.text = c.title
		_info_tag.text = "%s • custa %d de giz" % [c.target_name(), c.cost]
		_info_desc.text = c.description
		_use.disabled = _reasons[_selected] != ""
		_use.text = "Usar" if _reasons[_selected] == "" else "Não dá"
		if _reasons[_selected] != "":
			_info_tag.text = _reasons[_selected]


func _on_card_pressed(i: int) -> void:
	if i == _selected and _reasons[i] == "":
		_play_selected()
	else:
		_select(-1 if i == _selected else i)


func _play_selected() -> void:
	if _selected >= 0 and _reasons[_selected] == "":
		play_requested.emit(_selected)


## Some com a mão (não é a sua vez), mas mantém os efeitos ativos à vista.
func set_hand_visible(v: bool) -> void:
	_cards_root.visible = v
	_chalk.visible = v and _open
	_hint.visible = v and _open and _selected < 0
	if not v:
		_info.visible = false


## `list`: [{"id", "who", "bad"}], uma etiqueta para cada efeito ativo.
func set_effects(list: Array[Dictionary]) -> void:
	UiKit.clear(_effects)
	for e: Dictionary in list:
		var c: CardData = CardLibrary.get_card(e["id"])
		var p := UiKit.panel(Color(CardView.type_color(c).darkened(0.45), 0.92), 12, 6)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		p.add_child(row)
		row.add_child(CardIcon.new(c.id, 32))
		row.add_child(UiKit.label("%s: %s" % [c.title, e["who"]], 16))
		_effects.add_child(p)


## Anúncio grande de cartas, com um título ("Fulano usou", "Você ganhou").
## Pode chamar de novo antes de acabar.
func announce(headline: String, card_ids: Array[String]) -> void:
	if card_ids.is_empty():
		return
	clear_banner()
	_banner = Control.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_banner.add_child(box)
	var title := UiKit.label(headline, 28, UiKit.YELLOW)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for id: String in card_ids:
		var v := CardView.new(id, 170)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.focus_mode = Control.FOCUS_NONE
		row.add_child(v)
	box.reset_size()
	box.position = -box.size * 0.5 + Vector2(0, 85) # abaixo das mensagens do topo
	_banner.scale = Vector2.ONE * 0.4
	_banner.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_banner_tween.parallel().tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(1.5 + 0.5 * (card_ids.size() - 1))
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.3)
	_banner_tween.tween_callback(clear_banner)


func clear_banner() -> void:
	if _banner_tween:
		_banner_tween.kill()
		_banner_tween = null
	if _banner:
		_banner.queue_free()
		_banner = null


## Giz disponível: número grande e pontinhos.
class _ChalkMeter extends Control:
	var _value: int = 0
	var _max: int = 5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(80, 96)

	func set_value(v: int, m: int) -> void:
		_value = v
		_max = m
		queue_redraw()

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var c := Vector2(40, 34)
		draw_circle(c, 33, Color(0.05, 0.05, 0.12, 0.95))
		draw_circle(c, 29, Color(0.25, 0.58, 0.98))
		var w: float = font.get_string_size(str(_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		draw_string(font, c + Vector2(-w * 0.5, 14), str(_value), HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Color.WHITE)
		for i: int in _max:
			var p := Vector2(40 + (i - (_max - 1) * 0.5) * 14.0, 76)
			draw_circle(p, 5.5, Color(0.05, 0.05, 0.12))
			draw_circle(p, 4.0, Color(0.45, 0.75, 1.0) if i < _value else Color(0.3, 0.28, 0.42))
		var tw: float = font.get_string_size("Giz", HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string_outline(font, Vector2(40 - tw * 0.5, 98), "Giz", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 5, Color(0.05, 0.03, 0.1))
		draw_string(font, Vector2(40 - tw * 0.5, 98), "Giz", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
