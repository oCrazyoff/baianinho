class_name EnemyPicker
extends Control
## No 2 contra 2: em qual dos dois inimigos a carta cai. Botões grandes com o rosto e o
## nome; clique, toque ou teclas 1 e 2. Só mostra e emite sinais.

signal chosen(player: int)
signal cancelled

var _title: Label
var _art: Control
var _row: HBoxContainer
var _players: Array[int] = []


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiKit.VEIL, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(54, 54)
	head.add_child(_art)
	_title = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	head.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 16)
	box.add_child(_row)
	var back := UiKit.paint(UiKit.button("Cancelar", func() -> void: cancelled.emit(), Vector2(190, 54)), UiKit.GRAY)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(back)


## `options`: [{"player": int, "name": String, "look": Dictionary, "note": String, "why": String}].
## Com `why`, a carta não pode cair nele agora (e o botão diz por quê).
func open(card: CardData, options: Array[Dictionary]) -> void:
	UiKit.clear(_art)
	var picture: Control = CardView.art_view(card.id, 54)
	_art.add_child(picture)
	picture.size = Vector2(54, 54)
	_title.text = "%s em quem?" % card.title
	UiKit.clear(_row)
	_players.clear()
	for o: Dictionary in options:
		var ok: bool = o["why"] == ""
		_players.append(int(o["player"]) if ok else -1)
		var b := UiKit.paint(UiKit.button("", _choose.bind(_players.size() - 1), Vector2(230, 210)), UiKit.BLUE)
		b.disabled = not ok
		_row.add_child(b)
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(col)
		var face := Portrait.new(110)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(face)
		face.set_look(o["look"])
		for line: Array in [[o["name"], UiKit.H3, UiKit.TEXT], [o["note"] if ok else o["why"], UiKit.SMALL, UiKit.TEXT if ok else UiKit.SOFT]]:
			var l := UiKit.label(line[0], line[1], line[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
	visible = true


func close() -> void:
	visible = false


func _choose(i: int) -> void:
	if visible and i < _players.size() and _players[i] >= 0:
		chosen.emit(_players[i])


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var key: int = (event as InputEventKey).keycode
	if key in [KEY_1, KEY_2]:
		get_viewport().set_input_as_handled()
		_choose(key - KEY_1)
