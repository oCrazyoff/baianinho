class_name CardView
extends Button
## Uma carta na tela. `width` define o tamanho de tudo. Com `with_text`, mostra a
## descrição (prêmios, coleção); sem, só ícone e nome (na mão, durante a partida).

const HELP := Color(0.16, 0.52, 0.6)
const ATTACK := Color(0.68, 0.2, 0.4)
const TABLE := Color(0.4, 0.3, 0.78)
const RARITY: Array[Color] = [Color(0.8, 0.8, 0.88), Color(0.4, 0.75, 1.0), Color(1.0, 0.72, 0.2)]

var card: CardData
var _width: float
var _with_text: bool
var _locked: bool = false


func _init(card_id: String, width: float = 200.0, with_text: bool = true, locked: bool = false) -> void:
	card = CardLibrary.get_card(card_id)
	_width = width
	_with_text = with_text
	_locked = locked
	custom_minimum_size = Vector2(width, width * (1.55 if with_text else 1.3))
	pivot_offset = custom_minimum_size * 0.5
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	clip_contents = false


static func type_color(c: CardData) -> Color:
	match c.effect.target:
		CardEffect.Target.ENEMY:
			return ATTACK
		CardEffect.Target.EVERYONE:
			return TABLE
	return HELP


func _ready() -> void:
	var base: Color = Color(0.25, 0.23, 0.33) if _locked else type_color(card)
	var edge: Color = Color(0.45, 0.42, 0.55) if _locked else RARITY[card.rarity]
	add_theme_stylebox_override("normal", _box(base.darkened(0.25), edge))
	add_theme_stylebox_override("hover", _box(base, edge.lightened(0.3)))
	add_theme_stylebox_override("pressed", _box(base.lightened(0.1), Color.WHITE))
	add_theme_stylebox_override("disabled", _box(base.darkened(0.55), edge.darkened(0.45)))
	add_theme_stylebox_override("focus", _focus_box())

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m: float = _width * 0.07
	box.offset_left = m
	box.offset_right = -m
	box.offset_top = m
	box.offset_bottom = -m
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", int(_width * 0.03))
	add_child(box)
	# Janela do desenho
	var art := PanelContainer.new()
	var asb := StyleBoxFlat.new()
	asb.bg_color = base.darkened(0.55)
	asb.set_corner_radius_all(int(_width * 0.06))
	art.add_theme_stylebox_override("panel", asb)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(art)
	var icon := CardIcon.new(card.id, _width * (0.42 if _with_text else 0.5))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _locked:
		icon.modulate = Color(0.35, 0.32, 0.45)
	art.add_child(icon)
	var title := _text(card.title, _width * (0.105 if _with_text else 0.14), Color.WHITE)
	box.add_child(title)
	if _with_text:
		var desc := _text("Chega no nível %d" % card.unlock_level if _locked else card.description, _width * 0.078, Color(0.95, 0.93, 0.98))
		desc.custom_minimum_size.y = _width * 0.42
		desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(desc)
		var foot := _text("%s • %s" % [card.target_name(), card.rarity_name()], _width * 0.07, edge)
		box.add_child(foot)
	if not _locked:
		add_child(_CostBadge.new(card.cost, _width * 0.27))


func _text(content: String, font_size: float, color: Color) -> Label:
	var l := UiKit.label(content, int(font_size), color)
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_constant_override("line_spacing", -1)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _box(bg: Color, edge: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(maxi(2, int(_width * 0.02)))
	sb.set_corner_radius_all(int(_width * 0.09))
	sb.shadow_color = Color(0.02, 0.0, 0.06, 0.5)
	sb.shadow_size = int(_width * 0.04)
	sb.shadow_offset = Vector2(0, _width * 0.025)
	return sb


func _focus_box() -> StyleBoxFlat:
	var sb := _box(Color.TRANSPARENT, Color.WHITE)
	sb.draw_center = false
	sb.shadow_size = 0
	return sb


## Bolinha azul com o custo em giz.
class _CostBadge extends Control:
	var _cost: int

	func _init(cost: int, diameter: float) -> void:
		_cost = cost
		size = Vector2(diameter, diameter)
		position = Vector2(-diameter * 0.22, -diameter * 0.22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		draw_circle(c, size.x * 0.5, Color(0.05, 0.05, 0.12))
		draw_circle(c, size.x * 0.44, Color(0.25, 0.58, 0.98))
		var font: Font = get_theme_default_font()
		var fs: int = int(size.x * 0.66)
		var w: float = font.get_string_size(str(_cost), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, c + Vector2(-w * 0.5, fs * 0.36), str(_cost), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
