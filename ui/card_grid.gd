class_name CardGrid
extends Control
## Janela com várias cartas: coleção do lobby, baralho da jornada e "tirar carta".

signal card_chosen(id: String)

var _dim: ColorRect
var _title: Label
var _note: Label
var _grid: GridContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_dim = UiKit.overlay(0.75)
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	box.add_child(head)
	_title = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	head.add_child(_title)
	_note = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_note)
	var back := UiKit.paint(UiKit.button("Voltar", close, Vector2(140, 50)), UiKit.GRAY)
	head.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1080, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 34 if side in ["top", "bottom"] else 16) # cabe a coroa da lendária
	scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 48)
	pad.add_child(_grid)


## Cartas com nível maior que `level` aparecem trancadas.
func open(title: String, note: String, ids: Array[String], level: int = 999) -> void:
	_title.text = title
	_note.text = note
	UiKit.clear(_grid)
	for id: String in ids:
		var v := CardView.new(id, 194, true, CardLibrary.get_card(id).unlock_level > level)
		v.mouse_filter = Control.MOUSE_FILTER_PASS # deixa arrastar para rolar no toque
		v.pressed.connect(func() -> void: card_chosen.emit(id))
		_grid.add_child(v)
	_dim.visible = true


func close() -> void:
	_dim.visible = false
