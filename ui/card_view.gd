class_name CardView
extends Button
## Uma carta na tela. `width` define o tamanho de tudo. Com `with_text`, mostra a
## descrição (prêmios, coleção); sem, só ícone e nome (na mão, durante a partida).

const HELP := UiKit.BLUE
const ATTACK := Color("c9303f") # vermelho do guia, mais fechado para o texto branco
const TABLE := UiKit.PURPLE
const RARITY: Array[Color] = [Color("d3d2e0"), Color("8fb4ff"), UiKit.WARNING, Color("f472b6")]

var card: CardData
var _width: float
var _with_text: bool
var _locked: bool = false
var _legend: LegendaryFrame # só na carta lendária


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


## Ilustração (fundo transparente) de uma carta ou amuleto, em assets/cards/<id>.png ou
## assets/amulets/<id>.png. null se ainda não existe: aí vale o ícone do CardIcon.
static func art_for(id: String) -> Texture2D:
	for folder: String in ["cards", "amulets"]:
		var path: String = "res://assets/%s/%s.png" % [folder, id]
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


## O desenho inteiro da carta ou do amuleto, para pôr em qualquer lugar: ilustração ou, sem ela, o ícone.
static func art_view(id: String, side: float) -> Control:
	var picture: Texture2D = art_for(id)
	if picture == null:
		return CardIcon.new(id, side)
	var r := TextureRect.new()
	r.texture = picture
	r.custom_minimum_size = Vector2(side, side)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Quebra o nome em 2 linhas de tamanho parecido ("Giz Extra" -> "Giz" / "Extra").
static func two_lines(title: String) -> String:
	var words: PackedStringArray = title.split(" ", false)
	var best: String = title
	var best_len: int = title.length() + 1
	for i: int in range(1, words.size()):
		var top: String = " ".join(words.slice(0, i))
		var bottom: String = " ".join(words.slice(i))
		var longest: int = maxi(top.length(), bottom.length())
		if longest < best_len:
			best_len = longest
			best = top + "\n" + bottom
	return best


static func type_color(c: CardData) -> Color:
	if c.is_attack():
		return ATTACK
	match c.effect.target:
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
	var legendary: bool = CardLibrary.is_legendary(card.id)
	if legendary:
		# O contorno próprio entra no lugar da caixa arredondada das outras cartas
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			add_theme_stylebox_override(state, StyleBoxEmpty.new())
		_legend = LegendaryFrame.new(base, not _locked)
		add_child(_legend)
		draw.connect(_tint_legend.bind(base))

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
	asb.bg_color = base.darkened(0.55 if art_for(card.id) == null else 0.72) # escuro para os brilhos do desenho
	asb.set_corner_radius_all(int(_width * 0.06))
	asb.set_content_margin_all(_width * 0.02)
	art.add_theme_stylebox_override("panel", asb)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(art)
	var picture: Texture2D = art_for(card.id)
	if picture != null:
		var shown := art_view(card.id, 0.0)
		if _locked:
			shown.modulate = Color(0.35, 0.32, 0.45)
		art.add_child(shown)
	else:
		var icon := CardIcon.new(card.id, _width * (0.42 if _with_text else 0.5))
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if _locked:
			icon.modulate = Color(0.35, 0.32, 0.45)
		art.add_child(icon)
	# Nome sempre no espaço de 2 linhas, para o desenho ter o mesmo tamanho em todas as cartas
	var title_size: int = int(_width * (0.105 if _with_text else 0.14))
	var title_font: Font = UiKit.font(700)
	var title := _text(two_lines(card.title), title_size, Color.WHITE)
	title.add_theme_font_override("font", title_font)
	title.custom_minimum_size.y = ceilf(title_font.get_height(title_size)) * 2.0 - 1.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	if _with_text:
		var desc := _text("Chega no nível %d" % card.unlock_level if _locked else card.description, _width * 0.078, Color(0.95, 0.93, 0.98))
		desc.custom_minimum_size.y = _width * 0.42
		desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		box.add_child(desc)
		var foot := _text("Poder" if CardLibrary.is_power(card.id) else "%s • %s" % [card.target_name(), card.rarity_name()], _width * 0.07, Color("85849a") if _locked else UiKit.TEXT)
		box.add_child(foot)
	if legendary:
		add_child(_legend.front())
	if not _locked and not CardLibrary.is_power(card.id):
		# Custo: um cubo de giz com o número
		var cost := ChalkIcon.new(_width * 0.34, str(card.cost))
		cost.position = Vector2.ONE * _width * -0.1
		add_child(cost)


## A lendária não tem caixa do tema: o corpo clareia com o mouse, o foco ou o clique.
func _tint_legend(base: Color) -> void:
	var tint: Color = base
	match get_draw_mode():
		DRAW_HOVER, DRAW_PRESSED, DRAW_HOVER_PRESSED:
			tint = base.lightened(0.18)
		DRAW_DISABLED:
			tint = base.darkened(0.5)
		_:
			if has_focus():
				tint = base.lightened(0.18)
	if tint != _legend.body:
		_legend.body = tint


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
