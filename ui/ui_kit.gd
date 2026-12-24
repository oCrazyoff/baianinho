class_name UiKit
extends RefCounted
## Peças de interface do guia de design (docs/concept/design_guide.pdf): cores,
## fontes Montserrat e Inter, painéis escuros com fio laranja e botões arredondados que
## crescem um pouco com o mouse em cima. Usadas por todas as telas.

# Cores do guia
const ORANGE := Color("ffa500") # primária: ação principal e títulos
const BLUE := Color("495dd4") # secundária
const PURPLE := Color("8b5cf6") # destaque: loja, raridade e cartas da mesa toda
const BACKGROUND := Color("1e1e2e")
const SUCCESS := Color("22c55e")
const ERROR := Color("ef4444")
const WARNING := Color("facc15")
const TEXT := Color("f5f5f5")
const MUTED := Color("b9b9c8")
const GRAY := Color("4a4a5c") # "estilo" do guia, puxado para o fundo roxo

# Derivadas
const YELLOW := Color("ffb524") # títulos (laranja um pouco mais claro, para ler sobre o 3D)
const SOFT := Color("cfcfdc") # texto de apoio (o secundário do guia, mais claro sobre o 3D)
const PANEL := Color("29283df2")
const PANEL_LIGHT := Color("3b3a58f2")
const PANEL_DARK := Color("1e1e2eeb")
const OUTLINE := Color("12101c")

const RADIUS: int = 12 # botões; painéis 16 e janelas 20
const HOVER_SCALE: float = 1.04

static var _fonts: Dictionary = {}


## Montserrat: títulos (700) e botões (600).
static func font(weight: int) -> Font:
	return _variation("m%d" % weight, preload("res://assets/fonts/Montserrat.ttf"), weight)


## Inter: textos (500, 600) e números do placar (700), com dígitos da mesma largura.
static func text_font(weight: int) -> Font:
	return _variation("i%d" % weight, preload("res://assets/fonts/Inter.ttf"), weight)


static func _variation(key: String, base: Font, weight: int) -> Font:
	if not _fonts.has(key):
		var ts := TextServerManager.get_primary_interface()
		var f := FontVariation.new()
		f.base_font = base
		f.variation_opentype = {ts.name_to_tag("wght"): weight}
		f.opentype_features = {ts.name_to_tag("tnum"): 1}
		_fonts[key] = f
	return _fonts[key]


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = text_font(500)
	t.default_font_size = 20
	t.set_font("font", "Button", font(600))
	_paint_theme_button(t, PANEL_LIGHT)
	t.set_stylebox("focus", "Button", border_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("85849a"))
	t.set_color("font_outline_color", "Button", Color(0.07, 0.05, 0.12, 0.55))
	t.set_constant("outline_size", "Button", 4)
	t.set_color("font_color", "Label", TEXT)
	var edit := flat(Color("151520"), 10)
	edit.border_color = Color(1, 1, 1, 0.14)
	edit.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", edit)
	t.set_stylebox("focus", "LineEdit", border_box())
	# Dica do mouse, no estilo dos balões
	var hint := flat(Color("232235"), 10)
	hint.border_color = ORANGE
	hint.set_border_width_all(2)
	hint.content_margin_left = 11
	hint.content_margin_right = 11
	hint.content_margin_top = 6
	hint.content_margin_bottom = 7
	t.set_stylebox("panel", "TooltipPanel", hint)
	t.set_font("font", "TooltipLabel", text_font(500))
	t.set_font_size("font_size", "TooltipLabel", 15)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	var track := flat(Color("151520"), 8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var fill := flat(ORANGE, 8)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(icon, "HSlider", _dot(34))
	return t


## Bolinha branca lisa (puxador dos controles de volume, bom para o dedo).
static func _dot(size: int) -> Texture2D:
	var g := Gradient.new()
	g.set_color(0, TEXT)
	g.set_color(1, Color(TEXT, 0.0))
	g.set_offset(0, 0.9)
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size
	tex.height = size
	return tex


static func _paint_theme_button(t: Theme, color: Color) -> void:
	t.set_stylebox("normal", "Button", button_box(color))
	t.set_stylebox("hover", "Button", button_box(color.lightened(0.12)))
	t.set_stylebox("pressed", "Button", button_box(ORANGE.darkened(0.08), true))
	t.set_stylebox("hover_pressed", "Button", button_box(ORANGE, true))
	t.set_stylebox("disabled", "Button", button_box(Color("302f45d9")))


static func flat(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Botão do guia: cantos arredondados e uma "quina" escura embaixo.
static func button_box(color: Color, down: bool = false) -> StyleBoxFlat:
	var sb := flat(color, RADIUS)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.border_color = Color(color.darkened(0.38), color.a)
	sb.border_width_bottom = 2 if down else 5
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.03, 0.02, 0.07, 0.35)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func border_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(1, 1, 1, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(RADIUS)
	return sb


## Texto de uma linha. Grande = título em Montserrat; pequeno = Inter SemiBold, que se lê bem sobre o 3D.
static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(700) if size >= 21 else text_font(600))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 6 if size >= 21 else 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Painel escuro do guia, com um fio laranja discreto em volta.
static func panel(color: Color = PANEL, radius: int = 16, margin: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := flat(color, radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	sb.border_color = Color(ORANGE, 0.28) if margin >= 14 else Color(1, 1, 1, 0.1)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Título de janela, como "Sala de Jogo" no guia: faixa escura com letra laranja.
static func title_chip(text: String, wide: bool = false) -> Control:
	var p := panel(PANEL_DARK, 12, 10)
	var l := label(text, 26, YELLOW)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_BEGIN
	return p


static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(cb)
	return b


## Pinta o botão com uma cor do guia (azul, roxo, cinza, vermelho...).
static func paint(b: Button, color: Color) -> Button:
	b.add_theme_stylebox_override("normal", button_box(color))
	b.add_theme_stylebox_override("hover", button_box(color.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", button_box(color.darkened(0.12), true))
	return b


static func primary(b: Button) -> Button:
	paint(b, ORANGE)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color("8a4300"))
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_font_override("font", font(700))
	b.add_theme_font_size_override("font_size", 28)
	return b


## Leve aumento com o mouse em cima e um "aperto" ao clicar (chamado pelo Hud
## para todo botão que entra na tela).
static func animate(b: BaseButton) -> void:
	var grow := func(to: float) -> void:
		if not b.is_inside_tree() or b.disabled:
			return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.tween_property(b, "scale", Vector2.ONE * to, 0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	b.mouse_entered.connect(grow.bind(HOVER_SCALE))
	b.mouse_exited.connect(grow.bind(1.0))
	b.button_down.connect(grow.bind(0.96))
	b.button_up.connect(func() -> void: grow.call(HOVER_SCALE if b.is_hovered() else 1.0))


## Moldura das barras verticais da partida (Força, Ângulo): nome em cima e valor embaixo.
static func draw_meter_frame(ci: CanvasItem, area: Vector2, title: String, value: String) -> void:
	var sb := flat(PANEL_DARK, 16)
	sb.border_color = Color(1, 1, 1, 0.1)
	sb.set_border_width_all(2)
	ci.draw_style_box(sb, Rect2(-9, -36, area.x + 18, area.y + 72))
	for line: Array in [[font(700), title, -13.0, 15, YELLOW], [text_font(700), value, area.y + 25.0, 17, TEXT]]:
		var f: Font = line[0]
		var w: float = f.get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[3]).x
		ci.draw_string(f, Vector2((area.x - w) * 0.5, line[2]), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[3], line[4])


## Fundo escuro que cobre a tela inteira.
static func overlay(alpha: float = 0.55) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(Color("0c0a16"), alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	return dim


## Janela no meio da tela sobre fundo escuro. Devolve {"dim", "box"}.
static func window(alpha: float = 0.55, separation: int = 14) -> Dictionary:
	var dim := overlay(alpha)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var p := panel(PANEL, 20, 24)
	center.add_child(p)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	p.add_child(box)
	return {"dim": dim, "box": box}


## Dica ao passar o mouse. No celular não há mouse: ela ficaria aberta por cima da tela.
static func tip(c: Control, text: String) -> void:
	c.tooltip_text = _wrapped(text) if has_mouse() else ""


static func has_mouse() -> bool:
	return not (OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios"))


## A dica da Godot não quebra linha sozinha: uma frase comprida viraria uma faixa atravessando a tela.
static func _wrapped(text: String, line: int = 34) -> String:
	var out: String = ""
	var used: int = 0
	for word: String in text.split(" ", false):
		if used > 0 and used + 1 + word.length() > line:
			out += "\n"
			used = 0
		elif used > 0:
			out += " "
			used += 1
		out += word
		used += word.length()
	return out


## Selo de novidade ("3", "NOVO"), para pôr no canto de um botão. Vazio, some.
static func badge(content: String) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := flat(ERROR, 11)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(content, 14, Color.WHITE)
	l.add_theme_constant_override("outline_size", 0)
	p.add_child(l)
	p.visible = content != ""
	return p


static func set_badge(p: Control, content: String) -> void:
	(p.get_child(0) as Label).text = content
	p.visible = content != ""


## Texto que quebra linha dentro de `width`.
static func text(content: String, size: int, width: float, color: Color = TEXT) -> Label:
	var l := label(content, size, color)
	l.add_theme_font_override("font", text_font(500))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = width
	return l


static func clear(node: Node) -> void:
	for c: Node in node.get_children():
		node.remove_child(c)
		c.queue_free()


## O tamanho da partida, por extenso: quantas bolas cada um tem antes da 8.
static func match_size(balls: int) -> String:
	return "%s: %d lisas, %d listradas e a bola 8" % ["Partida completa" if balls >= 7 else "Partida curta", balls, balls]
