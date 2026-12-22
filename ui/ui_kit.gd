class_name UiKit
extends RefCounted
## Peças de interface no estilo da arte (painéis roxos, botão laranja, títulos
## amarelos), usadas por todas as telas.

const ORANGE := Color(0.98, 0.56, 0.12)
const YELLOW := Color(1.0, 0.74, 0.25)
const PANEL := Color(0.14, 0.12, 0.27, 0.94)
const PANEL_LIGHT := Color(0.2, 0.18, 0.36, 0.95)
const PANEL_DARK := Color(0.1, 0.08, 0.2, 0.92)
const TEXT := Color(0.97, 0.95, 0.92)
const SOFT := Color(0.82, 0.79, 0.9)


static func make_theme() -> Theme:
	var t := Theme.new()
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	t.default_font = font
	t.default_font_size = 22
	var states: Dictionary = {
		"normal": PANEL_LIGHT,
		"hover": Color(0.28, 0.25, 0.48),
		"pressed": ORANGE,
		"hover_pressed": ORANGE.lightened(0.1),
		"disabled": Color(0.16, 0.14, 0.26, 0.8),
	}
	for state_name: String in states:
		var sb := flat(states[state_name], 12)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		t.set_stylebox(state_name, "Button", sb)
	t.set_stylebox("focus", "Button", border_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(0.1, 0.06, 0.02))
	t.set_color("font_hover_pressed_color", "Button", Color(0.1, 0.06, 0.02))
	t.set_color("font_disabled_color", "Button", Color(0.6, 0.58, 0.7))
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("normal", "LineEdit", flat(Color(0.08, 0.06, 0.16), 10))
	return t


static func flat(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func border_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	return sb


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func panel(color: Color = PANEL, radius: int = 18, margin: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := flat(color, radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	sb.border_color = Color(1, 1, 1, 0.08)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Etiqueta amarela de título, como "Modos de Jogo" na arte.
static func title_chip(text: String) -> Control:
	var p := panel(Color(0.1, 0.08, 0.2, 0.95), 12, 10)
	p.add_child(label(text, 28, YELLOW))
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return p


static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	return b


static func primary(b: Button) -> Button:
	var sb := flat(ORANGE, 12)
	sb.content_margin_left = 20
	sb.shadow_color = Color(0.6, 0.25, 0.0, 0.6)
	sb.shadow_offset = Vector2(0, 4)
	sb.shadow_size = 1
	b.add_theme_stylebox_override("normal", sb)
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = ORANGE.lightened(0.12)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_font_size_override("font_size", 30)
	return b


## Fundo escuro que cobre a tela inteira.
static func overlay(alpha: float = 0.55) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.08, alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	return dim


## Texto que quebra linha dentro de `width`.
static func text(content: String, size: int, width: float, color: Color = TEXT) -> Label:
	var l := label(content, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()
