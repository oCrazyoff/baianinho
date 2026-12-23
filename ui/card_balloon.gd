class_name CardBalloon
extends Control
## Balão de diálogo em cima da carta levantada: nome, custo, tipo, o que ela faz e se
## dá para jogar agora. Quem manda na posição e no aparecer/sumir é a HandView.

const TAIL: float = 14.0
const WIDTH: float = 316.0
const BACK := Color("232235")

var _panel: PanelContainer
var _title: Label
var _cost: Label
var _tag: Label
var _tag_box: StyleBoxFlat
var _rarity: Label
var _desc: Label
var _foot: Label
var _tip: float = 0.0 # para onde a ponta aponta
var _fresh: bool = true # acabou de aparecer: vai direto para o lugar
var _shake: float = 0.0
var _key: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false


func _ready() -> void:
	_panel = UiKit.panel(BACK, 16, 14)
	var sb := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = UiKit.ORANGE
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(box)
	var head := _row()
	box.add_child(head)
	_title = UiKit.label("", 22, UiKit.YELLOW)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_cost = UiKit.label("", 20)
	_cost.add_theme_font_override("font", UiKit.text_font(700))
	head.add_child(_cost)
	head.add_child(ChalkIcon.new(26))
	var tags := _row()
	box.add_child(tags)
	_tag = UiKit.label("", 13)
	var tag_panel := _chip(_tag)
	_tag_box = tag_panel.get_theme_stylebox("panel") as StyleBoxFlat
	tags.add_child(tag_panel)
	_rarity = UiKit.label("", 13)
	tags.add_child(_chip(_rarity))
	_desc = UiKit.text("", 17, WIDTH - 28.0)
	box.add_child(_desc)
	_foot = UiKit.label("", 14)
	box.add_child(_foot)


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


func _chip(content: Label) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.flat(UiKit.GRAY, 8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(content)
	return p


## `reason`: por que não dá para jogar ("" = dá). `two_steps`: toque e teclado pedem confirmar.
func show_card(card: CardData, reason: String, two_steps: bool) -> void:
	var key: String = "%s|%s|%s" % [card.id, reason, two_steps]
	if key == _key:
		return
	_key = key
	_title.text = card.title
	_cost.text = str(card.cost)
	_tag.text = card.target_name()
	_tag_box.bg_color = CardView.type_color(card)
	_rarity.text = card.rarity_name()
	_rarity.add_theme_color_override("font_color", CardFrame.COLORS[card.rarity])
	_desc.text = card.description
	if reason != "":
		_foot.text = reason
		_foot.add_theme_color_override("font_color", UiKit.WARNING)
	else:
		_foot.text = "Escolha de novo para jogar" if two_steps else "Clique para jogar"
		_foot.add_theme_color_override("font_color", UiKit.SUCCESS.lightened(0.35))
	_panel.reset_size()


## `tip`: ponto da tela para onde o balão aponta (o topo da carta).
func follow(tip: Vector2, screen_w: float, k: float) -> void:
	_panel.reset_size()
	var x: float = clampf(tip.x - _panel.size.x * 0.5, 12.0, screen_w - _panel.size.x - 12.0)
	if _fresh:
		_fresh = false
		_panel.position.x = x
		_tip = tip.x
	_panel.position.x = lerpf(_panel.position.x, x, k)
	_panel.position.y = tip.y - TAIL - _panel.size.y
	_tip = lerpf(_tip, tip.x, k)
	queue_redraw()


func fade(on: bool, delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if on else 0.0, delta * 9.0)
	visible = modulate.a > 0.0
	if not visible:
		_fresh = true
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	position.x = sin(_shake * 26.0) * 9.0 * _shake


## "Não dá": balança o balão.
func shake() -> void:
	_shake = 1.0


func _draw() -> void:
	# A ponta do balão, por baixo da borda do painel
	var y: float = _panel.position.y + _panel.size.y - 3.0
	var tip := Vector2(_tip, y + TAIL)
	draw_colored_polygon(PackedVector2Array([Vector2(_tip - 15, y), Vector2(_tip + 15, y), tip + Vector2(0, 2)]), UiKit.ORANGE)
