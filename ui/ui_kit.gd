class_name UiKit
extends RefCounted
## Peças de interface do guia de design (docs/concept/ui_guide.png, do dono, 25/12/2026): cores,
## Montserrat em tudo, painéis azul-noite, botões com fio claro em volta e uma quina embaixo.
## Toda tela usa estas peças: cor, tamanho de letra ou caixa nova entra aqui, nunca solta na tela.
##
## Cores dos botões: laranja (`primary`) = a ação principal da tela, uma só; azul (`BLUE`) = as
## outras ações; cinza (`GRAY`) = voltar, fechar, cancelar. Abas e opções: `tab`. Item escolhido
## numa lista: `choice` (marrom com fio laranja). Quadros com foto: `tile`.

# Cores do guia
const ORANGE := Color("ffa500") # primária
const NAVY := Color("2b2f6b") # secundária: cards
const BLUE := Color("495dd4") # destaque
const PURPLE := Color("8a5cf6") # apoio
const SUCCESS := Color("22c55e")
const ERROR := Color("ef4444")
const WARNING := Color("facc15")
const TEXT := Color("f3f4f6")
const LOCKED := Color("374151") # bloqueado

# Derivadas, medidas no desenho do guia
const YELLOW := Color("ffb524") # títulos
const SOFT := Color("c9cce0") # texto de apoio
const MUTED := Color("a3a7c2")
const GRAY := Color("3b3b62") # botão neutro
const CHOSEN := Color("693000") # fundo do que está escolhido
const ON_ORANGE := Color("8a4300") # contorno da letra branca em cima do laranja
const PANEL := Color("15162ff5")
const PANEL_LIGHT := Color("2a2b51f5")
const PANEL_DARK := Color("0f1026eb") # caixa dentro de painel, ou solta por cima do 3D
const FIELD := Color("0b0c1e") # fundo de campo, barra e trilho
const EDGE := Color("41446f") # fio dos painéis
const OUTLINE := Color("0b0b1c")
const VEIL := Color("07081a") # escurece o fundo atrás de janela
const PURPLE_SOFT := Color("d8b4fe") # texto de poder
const SUCCESS_SOFT := Color("86efac") # texto de prêmio

# Tamanhos de letra do guia
const DISPLAY: int = 48 # só a festa: vitória, ato novo, faixa da vez
const H1: int = 36
const H2: int = 24
const H3: int = 20
const BODY: int = 16
const SMALL: int = 14
const CAPTION: int = 12

const RADIUS: int = 12 # botões; caixas 14 e janelas 18
const LIP: float = 4.0 # a quina de baixo dos botões
const HOVER_SCALE: float = 1.04

static var _fonts: Dictionary = {}


## Montserrat: títulos (700), botões (600) e textos (500). Dígitos da mesma largura, para o placar não dançar.
static func font(weight: int) -> Font:
	if not _fonts.has(weight):
		var ts := TextServerManager.get_primary_interface()
		var f := FontVariation.new()
		f.base_font = preload("res://assets/fonts/Montserrat.ttf")
		f.variation_opentype = {ts.name_to_tag("wght"): weight}
		f.opentype_features = {ts.name_to_tag("tnum"): 1}
		_fonts[weight] = f
	return _fonts[weight]


## O peso que o guia dá a cada tamanho.
static func font_for(size: int) -> Font:
	return font(700 if size >= H2 else 600 if size >= H3 else 500)


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = H3
	t.set_font("font", "Button", font(600))
	_paint_theme_button(t)
	t.set_stylebox("focus", "Button", border_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)
	t.set_color("font_outline_color", "Button", Color(OUTLINE, 0.55))
	t.set_constant("outline_size", "Button", 4)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_font("font", "LineEdit", font(600))
	t.set_font_size("font_size", "LineEdit", BODY)
	var edit := flat(FIELD, 10)
	edit.border_color = EDGE
	edit.set_border_width_all(2)
	t.set_stylebox("normal", "LineEdit", edit)
	t.set_stylebox("focus", "LineEdit", border_box())
	# Dica do mouse, no estilo dos balões
	var hint := flat(PANEL, 10)
	hint.border_color = ORANGE
	hint.set_border_width_all(2)
	hint.content_margin_left = 11
	hint.content_margin_right = 11
	hint.content_margin_top = 6
	hint.content_margin_bottom = 7
	t.set_stylebox("panel", "TooltipPanel", hint)
	t.set_font("font", "TooltipLabel", font(500))
	t.set_font_size("font_size", "TooltipLabel", SMALL)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	var track := flat(FIELD, 8)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	t.set_stylebox("slider", "HSlider", track)
	var fill := flat(ORANGE, 8)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	for icon: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(icon, "HSlider", _dot(34))
	t.set_stylebox("background", "ProgressBar", bar_box(FIELD))
	t.set_stylebox("fill", "ProgressBar", bar_box(ORANGE))
	for state: String in ["scroll", "scroll_focus"]:
		t.set_stylebox(state, "VScrollBar", bar_box(FIELD))
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", bar_box(GRAY if state == "grabber" else BLUE))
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


static func _paint_theme_button(t: Theme) -> void:
	t.set_stylebox("normal", "Button", button_box(GRAY))
	t.set_stylebox("hover", "Button", button_box(GRAY.lightened(0.12)))
	# Botão que fica marcado (opções de uma lista): o "Selecionado" do guia
	t.set_stylebox("pressed", "Button", chosen_box(true))
	t.set_stylebox("hover_pressed", "Button", chosen_box(true))
	t.set_stylebox("disabled", "Button", button_box(GRAY.darkened(0.35)))


## Preenchimento de barrinha (XP, volume, rolagem).
static func bar_box(color: Color, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	return sb


static func flat(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


## Botão do guia: um fio mais claro em volta e a quina escura embaixo. A quina é a sombra da caixa,
## deslocada: acompanha os cantos e não custa um desenho a mais. `edge` troca a cor do fio.
static func button_box(color: Color, down: bool = false, edge: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var sb := flat(color, RADIUS)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.border_color = edge if edge.a > 0.0 else Color(color.lightened(0.2), 1.0)
	sb.set_border_width_all(2)
	sb.shadow_color = (edge if edge.a > 0.0 else color).darkened(0.5)
	sb.shadow_color.a = 1.0
	sb.shadow_size = 1
	sb.shadow_offset = Vector2(0, 1.0 if down else LIP)
	return sb


## O que está escolhido numa lista: marrom com fio laranja.
static func chosen_box(down: bool = false) -> StyleBoxFlat:
	var sb := button_box(CHOSEN, down, ORANGE)
	sb.set_border_width_all(3)
	return sb


static func border_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(TEXT, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(RADIUS)
	return sb


## Texto de uma linha. `size` é um dos tamanhos do guia (H1, H2, H3, BODY, SMALL, CAPTION).
static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(600) if size == BODY and color == YELLOW else font_for(size)) # subtítulo
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 6 if size >= H2 else 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Painel azul-noite do guia, com um fio em volta.
static func panel(color: Color = PANEL, radius: int = 14, margin: int = 20) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := flat(color, radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	sb.border_color = EDGE
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Título de janela: ícone e letra laranja, sem caixa. `wide` põe no meio da janela.
static func header(text: String, icon: String = "", wide: bool = true) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	if wide:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != "":
		var ic := GameIcon.new(icon, GameIcon.own_color(icon, YELLOW))
		ic.custom_minimum_size = Vector2(34, 34)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	var l := label(text, H2, YELLOW)
	l.name = "Title"
	row.add_child(l)
	return row


static func button(text: String, cb: Callable, min_size: Vector2 = Vector2(260, 54)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(cb)
	return b


## Pinta o botão com uma cor do guia (azul, cinza, vermelho...).
static func paint(b: Button, color: Color) -> Button:
	b.add_theme_stylebox_override("normal", button_box(color))
	b.add_theme_stylebox_override("hover", button_box(color.lightened(0.12)))
	b.add_theme_stylebox_override("pressed", button_box(color.darkened(0.12), true))
	return b


## A ação principal da tela: só uma por tela.
static func primary(b: Button) -> Button:
	paint(b, ORANGE)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_constant_override("outline_size", 6)
	b.add_theme_font_override("font", font(700))
	b.add_theme_font_size_override("font_size", H2)
	b.add_theme_color_override("font_outline_color", ON_ORANGE)
	if not b.has_meta("primary"):
		b.set_meta("primary", true)
		b.draw.connect(func() -> void: # apagado, o contorno marrom sujava a letra
			var around: Color = Color.TRANSPARENT if b.disabled else ON_ORANGE
			if b.get_theme_color("font_outline_color") != around:
				b.add_theme_color_override.call_deferred("font_outline_color", around))
	return b


## Aba: laranja a aberta, cinza as outras. (Opção de uma lista é um botão com `toggle_mode`: o tema já pinta.)
static func tab(b: Button, on: bool) -> Button:
	paint(b, ORANGE if on else GRAY)
	b.add_theme_font_override("font", font(700 if on else 600))
	b.add_theme_color_override("font_outline_color", ON_ORANGE if on else Color(OUTLINE, 0.55))
	b.add_theme_constant_override("outline_size", 6 if on else 4)
	return b


## Item de uma lista em que se escolhe um: o escolhido fica marrom com fio laranja.
static func choice(b: Button, on: bool) -> Button:
	if not on:
		return paint(b, GRAY)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, chosen_box(state.ends_with("pressed")))
	return b


## Quadro com foto (loja, inventário, personagens): azul, o escolhido com fio laranja e o trancado cinza.
static func tile(b: Button, on: bool, locked: bool = false) -> Button:
	var color: Color = LOCKED.darkened(0.25) if locked else NAVY.lightened(0.04)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var sb := chosen_box(state.ends_with("pressed")) if on else button_box(color.lightened(0.1) if state == "hover" else color, state.ends_with("pressed"))
		b.add_theme_stylebox_override(state, sb)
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
	var sb := flat(PANEL_DARK, 14)
	sb.border_color = EDGE
	sb.set_border_width_all(2)
	ci.draw_style_box(sb, Rect2(-9, -36, area.x + 18, area.y + 72))
	for line: Array in [[font(700), title, -13.0, SMALL, YELLOW], [font(700), value, area.y + 25.0, BODY, TEXT]]:
		var f: Font = line[0]
		var w: float = f.get_string_size(line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[3]).x
		ci.draw_string(f, Vector2((area.x - w) * 0.5, line[2]), line[1], HORIZONTAL_ALIGNMENT_LEFT, -1, line[3], line[4])


## Fundo escuro que cobre a tela inteira.
static func overlay(alpha: float = 0.55) -> ColorRect:
	var dim := ColorRect.new()
	dim.color = Color(VEIL, alpha)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	return dim


## Janela no meio da tela sobre fundo escuro. Devolve {"dim", "box"}.
static func window(alpha: float = 0.55, separation: int = 14) -> Dictionary:
	var dim := overlay(alpha)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var p := panel(PANEL, 18, 24)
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
	var l := label(content, SMALL, Color.WHITE)
	l.add_theme_constant_override("outline_size", 0)
	p.add_child(l)
	p.visible = content != ""
	return p


## O selo verde de "é este", no canto de baixo de um quadro.
static func check_mark(side: float = 26.0) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	c.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	c.offset_left = -side - 4.0
	c.offset_top = -side - 4.0
	c.offset_right = -4.0
	c.offset_bottom = -4.0
	GameIcon.texture("tick")
	c.draw.connect(func() -> void: icon_disc(c, Rect2(Vector2.ZERO, Vector2.ONE * side), "tick", SUCCESS))
	return c


## Bolinha colorida com um ícone branco dentro (avisos e o selo de escolhido).
static func icon_disc(ci: CanvasItem, area: Rect2, icon: String, color: Color) -> void:
	var r: float = area.size.x * 0.5
	ci.draw_circle(area.get_center(), r, OUTLINE, true, -1.0, true)
	ci.draw_circle(area.get_center(), r - 2.0, color, true, -1.0, true)
	GameIcon.draw_icon(ci, icon, area, Color.WHITE, 0.66, false)


static func set_badge(p: Control, content: String) -> void:
	(p.get_child(0) as Label).text = content
	p.visible = content != ""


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


## O tamanho da partida, por extenso: quantas bolas cada um tem antes da 8.
static func match_size(balls: int) -> String:
	return "%s: %d lisas, %d listradas e a bola 8" % ["Partida completa" if balls >= 7 else "Partida curta", balls, balls]
