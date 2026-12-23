class_name PartnerHand
extends PanelContainer
## No 2 contra 2: as cartas e o giz do seu parceiro, para combinar as jogadas. Passar o
## mouse ou tocar numa carta mostra o que ela faz.

const CARD: float = 46.0

var _title: Label
var _chalk: Label
var _chalk_icon: ChalkIcon
var _row: HBoxContainer
var _about: Label
var _ids: Array[String] = []
var _picked: int = -1


func _init() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 24
	offset_top = -188
	offset_bottom = -188
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	var sb := UiKit.flat(UiKit.PANEL_DARK, 14)
	sb.set_content_margin_all(8)
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_about = UiKit.text("", 14, 236)
	_about.visible = false
	box.add_child(_about)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(head)
	_title = UiKit.label("", 15, UiKit.YELLOW)
	_title.add_theme_font_override("font", UiKit.font(700))
	head.add_child(_title)
	var icon := ChalkIcon.new(18)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	_chalk_icon = icon
	_chalk = UiKit.label("0", 15)
	head.add_child(_chalk)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 5)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_row)


## `ids` vazio e `who` vazio = esconde (1 contra 1 ou sem cartas).
func set_partner(who: String, ids: Array[String], chalk: int) -> void:
	visible = who != ""
	if not visible:
		return
	_title.text = "Cartas de %s" % who
	_chalk.text = str(chalk)
	_show_cards(ids)


## No mapa da história: as cartas que você leva para o próximo confronto.
func set_own(ids: Array[String]) -> void:
	visible = true
	_title.text = "Suas cartas para a próxima partida"
	_chalk.visible = false
	_chalk_icon.visible = false
	_show_cards(ids)


func _show_cards(ids: Array[String]) -> void:
	if ids == _ids and _row.get_child_count() > 0:
		return
	_ids = ids.duplicate()
	_pick(-1)
	UiKit.clear(_row)
	if ids.is_empty():
		_row.add_child(UiKit.label("Sem cartas", 14, UiKit.SOFT))
	for i: int in ids.size():
		_row.add_child(_mini(i))


func _mini(i: int) -> Control:
	var card: CardData = CardLibrary.get_card(_ids[i])
	var p := PanelContainer.new()
	var sb := UiKit.flat(CardView.type_color(card), 8)
	sb.set_content_margin_all(3)
	p.add_theme_stylebox_override("panel", sb)
	if CardLibrary.is_legendary(card.id):
		var empty := StyleBoxEmpty.new()
		empty.set_content_margin_all(3)
		p.add_theme_stylebox_override("panel", empty)
		p.add_child(LegendaryFrame.new(CardView.type_color(card), true, 3.0))
	p.add_child(CardView.art_view(card.id, CARD - 6.0))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.mouse_entered.connect(_pick.bind(i))
	p.mouse_exited.connect(_pick.bind(-1))
	p.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_pick(i))
	return p


func _pick(i: int) -> void:
	_picked = i
	_about.visible = i >= 0
	if i >= 0:
		var card: CardData = CardLibrary.get_card(_ids[i])
		_about.text = "%s: %s" % [card.title, card.description]
	reset_size()
