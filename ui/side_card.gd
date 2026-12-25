class_name SideCard
extends PanelContainer
## Um lado do placar. Sozinho: rosto na moldura, nome, bolas que faltam, cartas e giz, e a barra de
## poder. Em dupla: os dois jogadores lado a lado, cada um com o seu rosto e o seu poder, e as
## bolas, que são da dupla, embaixo. Quem está na vez fica com a moldura e o nome acesos.
## O lado de lá é espelhado, com o rosto na ponta de fora.

const FACE_ALONE: int = 70
const FACE_PAIR: int = 48
const TEXT_ALONE: float = 232.0
const TEXT_PAIR: float = 97.0
const QUIET: float = 0.4 ## de quanto em quanto tempo se refaz o rosto de quem não está na vez

var _side: int
var _seats: HBoxContainer
var _below: HBoxContainer # em dupla, a fila das bolas
var _balls: BallRow
var _extras: PanelContainer
var _cards: Label
var _chalk: Label
var _faces: Array[Portrait] = []
var _frames: Array[Panel] = []
var _names: Array[Label] = []
var _strips: Array[PowerStrip] = []
var _note: PanelContainer # o grupo por extenso, enquanto o aviso da vez está escondido
var _note_label: Label
var _looks: Array[Dictionary] = [{}, {}]
var _place: int = 0 # quem deste lado joga agora, ou jogou por último
var _active: bool = false


func _init(side: int) -> void:
	_side = side
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_seats = _row(12)
	box.add_child(_seats)
	_below = _row(8)
	box.add_child(_below)
	_balls = BallRow.new(20.0)
	_build_extras()
	_build_note()
	set_players([{}], [""])


func _row(gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


## Cartas na mão e giz: num quadrinho apagado, para as bolas aparecerem primeiro.
func _build_extras() -> void:
	_extras = PanelContainer.new()
	_extras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_extras.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := UiKit.flat(Color(0, 0, 0, 0.28), 8)
	sb.content_margin_left = 6
	sb.content_margin_right = 7
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	_extras.add_theme_stylebox_override("panel", sb)
	var row := _row(3)
	_extras.add_child(row)
	var icon := TextureRect.new()
	icon.texture = preload("res://assets/ui/cards.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.custom_minimum_size = Vector2(18, 18)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	_cards = UiKit.label("0", UiKit.SMALL, UiKit.SOFT)
	row.add_child(_cards)
	var cube := ChalkIcon.new(15)
	cube.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cube)
	_chalk = UiKit.label("0", UiKit.SMALL, UiKit.SOFT)
	row.add_child(_chalk)


## Etiqueta com o grupo ("Listradas"), ao lado do nome ou, em dupla, das bolas.
func _build_note() -> void:
	_note = PanelContainer.new()
	_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_note.visible = false
	var sb := UiKit.flat(UiKit.ORANGE.darkened(0.35), 8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	_note.add_theme_stylebox_override("panel", sb)
	_note_label = UiKit.label("", UiKit.SMALL)
	_note.add_child(_note_label)


## Vazio esconde a etiqueta.
func set_note(text: String) -> void:
	_note_label.text = text
	_note.visible = text != ""


## `looks` e `names`: um ou os dois da dupla.
func set_players(looks: Array, names: Array) -> void:
	if names.size() != _names.size():
		_build_seats(names.size())
	_place = 0
	for i: int in names.size():
		_names[i].text = names[i]
		set_look(i, looks[i])
	_paint()


func _build_seats(count: int) -> void:
	for lone: Control in [_balls, _extras, _note]:
		if lone.get_parent() != null:
			lone.get_parent().remove_child(lone)
	UiKit.clear(_seats)
	_faces.clear()
	_frames.clear()
	_names.clear()
	_strips.clear()
	_looks = [{}, {}]
	var pair: bool = count > 1
	for i: int in count:
		var seat := _row(8 if pair else 11)
		var face := _build_face(FACE_PAIR if pair else FACE_ALONE)
		var texts := VBoxContainer.new()
		texts.custom_minimum_size.x = TEXT_PAIR if pair else TEXT_ALONE
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.add_theme_constant_override("separation", 2 if pair else 1)
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var n := UiKit.label("", UiKit.BODY if pair else UiKit.H3)
		n.add_theme_font_override("font", UiKit.font(700))
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _side == 1 else HORIZONTAL_ALIGNMENT_LEFT
		_names.append(n)
		if pair:
			texts.add_child(n)
		else:
			var title := _row(6)
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			title.add_child(n)
			title.add_child(_note)
			if _side == 1:
				_mirror(title)
			texts.add_child(title)
		if not pair:
			var line := _row(6)
			line.add_child(_balls)
			line.add_child(_gap())
			line.add_child(_extras)
			if _side == 1:
				_mirror(line)
			texts.add_child(line)
		var strip := PowerStrip.new(24.0 if pair else 26.0)
		texts.add_child(strip)
		_strips.append(strip)
		seat.add_child(face)
		seat.add_child(texts)
		if _side == 1:
			_mirror(seat)
		_seats.add_child(seat)
	_below.visible = pair
	if pair:
		_below.add_child(_balls)
		_below.add_child(_note)
		if _side == 1:
			_mirror(_below)
		_below.alignment = BoxContainer.ALIGNMENT_END if _side == 1 else BoxContainer.ALIGNMENT_BEGIN
	_balls.right = _side == 1


func _gap() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _mirror(row: HBoxContainer) -> void:
	for i: int in row.get_child_count():
		row.move_child(row.get_child(-1), i)


## O rosto num quadro da cor do lado. A borda fica por cima, para arredondar os cantos.
func _build_face(side_px: int) -> Control:
	var back := Panel.new()
	back.custom_minimum_size = Vector2(side_px, side_px)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", UiKit.flat(UiKit.ORANGE.darkened(0.5) if _side == 0 else UiKit.BLUE.darkened(0.35), 12))
	var face := Portrait.new((side_px - 6) * 2) # desenhado no dobro, para não serrilhar em tela grande
	face.scale = Vector2(0.5, 0.5)
	face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	face.position = Vector2(3, 3)
	back.add_child(face)
	_faces.append(face)
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(frame)
	_frames.append(frame)
	return back


func set_look(place: int, look: Dictionary) -> void:
	if _looks[place] != look:
		_looks[place] = look
		_faces[place].set_look(look)


## `place` (0 ou 1): quem deste lado está jogando; -1 = a vez é do outro lado.
func set_active(place: int) -> void:
	_active = place >= 0
	if _active:
		_place = place
	_paint()


func _paint() -> void:
	var sb := UiKit.flat(Color(UiKit.CHOSEN, 0.96) if _active else UiKit.PANEL, 14)
	sb.set_content_margin_all(7)
	sb.border_color = UiKit.ORANGE if _active else UiKit.EDGE
	sb.set_border_width_all(3 if _active else 2)
	add_theme_stylebox_override("panel", sb)
	for i: int in _names.size():
		var on: bool = _active and i == _place
		var edge := UiKit.flat(Color.WHITE, 12)
		edge.draw_center = false
		edge.border_color = UiKit.YELLOW if on else Color(1, 1, 1, 0.35)
		edge.set_border_width_all(4 if on else 3)
		_frames[i].add_theme_stylebox_override("panel", edge)
		_names[i].add_theme_color_override("font_color", UiKit.YELLOW if on else UiKit.TEXT)
		_faces[i].step = Portrait.FACE_STEP if on else QUIET


## Bolas do grupo, as que faltam e, com `cards` >= 0, cartas e giz.
func set_info(ids: Array[int], left: Array[int], total: int, cards: int, chalk: int) -> void:
	_balls.set_balls(ids, left, total)
	_extras.visible = cards >= 0
	_cards.text = str(cards)
	_chalk.text = str(chalk)


## O poder de cada um deste lado: [{"id", "charge"}] ("" = sem poder nesta partida).
func set_powers(powers: Array[Dictionary]) -> void:
	for i: int in mini(powers.size(), _strips.size()):
		_strips[i].set_power(powers[i]["id"], powers[i]["charge"])


func face_texture() -> Texture2D:
	return _faces[_place].face_texture()


func face_spot(place: int) -> Vector2:
	return _faces[mini(place, _faces.size() - 1)].get_global_rect().get_center()
