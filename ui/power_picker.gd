class_name PowerPicker
extends Control
## Janela para escolher o seu poder. Os que faltam conquistar aparecem trancados.

signal changed

const TILE := Vector2(330, 172)

var profile: PlayerProfile
var _dim: Control
var _grid: GridContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var w := UiKit.window(0.75)
	_dim = w["dim"]
	add_child(_dim)
	var box: VBoxContainer = w["box"]
	box.add_child(UiKit.title_chip("Escolha seu poder", true))
	var note := UiKit.label("A barra enche mais rápido quando você erra, leva cartas ou tem mais bolas na mesa que o adversário", 16, UiKit.SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	box.add_child(_grid)
	var done := UiKit.primary(UiKit.button("Pronto", close, Vector2(180, 54)))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.add_theme_font_size_override("font_size", 24)
	box.add_child(done)


func open() -> void:
	_refresh()
	_dim.visible = true


func close() -> void:
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func _refresh() -> void:
	UiKit.clear(_grid)
	for id: String in CardLibrary.power_ids():
		_grid.add_child(_tile(id))


func _tile(id: String) -> Button:
	var card: CardData = CardLibrary.get_card(id)
	var mine: bool = profile.has_power(id)
	var on: bool = profile.power == id
	var b := UiKit.paint(UiKit.button("", _choose.bind(id), TILE), UiKit.PURPLE if on else UiKit.PANEL_LIGHT)
	b.disabled = not mine
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_right = -12
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var art: Control = CardView.art_view(id, 96)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.modulate = Color.WHITE if mine else Color(0.35, 0.32, 0.45)
	row.add_child(art)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(UiKit.label(card.title, 20, UiKit.YELLOW if on else UiKit.TEXT))
	texts.add_child(UiKit.text(card.description, 15, 196, UiKit.TEXT if on else UiKit.SOFT))
	texts.add_child(UiKit.label("Escolhido" if on else "" if mine else "Ganhe na história", 14, UiKit.YELLOW))
	return b


func _choose(id: String) -> void:
	profile.power = id
	profile.save()
	_refresh()
	changed.emit()
