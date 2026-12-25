class_name PowerPicker
extends Control
## Janela para escolher o seu poder. Os que faltam conquistar aparecem trancados.

signal changed

const TILE := Vector2(368, 184)

var profile: PlayerProfile
var online: bool = false ## escolhendo o do online, que pode ser outro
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
	box.add_child(UiKit.header("Escolha seu poder", "power"))
	var note := UiKit.label("A barra enche mais rápido quando você erra, leva cartas ou tem mais bolas na mesa que o adversário", UiKit.BODY, UiKit.SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(note)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	box.add_child(_grid)
	var done := UiKit.primary(UiKit.button("Pronto", close, Vector2(180, 54)))
	done.size_flags_horizontal = Control.SIZE_SHRINK_END
	done.add_theme_font_size_override("font_size", UiKit.H2)
	box.add_child(done)


func open(for_online: bool = false) -> void:
	online = for_online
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
	var mine: bool = profile.has_power(id, online)
	var on: bool = profile.power_in(online) == id
	var b := UiKit.tile(UiKit.button("", _choose.bind(id), TILE), on, not mine)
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
	if not mine:
		art.add_child(padlock(96))
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(UiKit.label(card.title, UiKit.H3, UiKit.YELLOW if on else UiKit.TEXT))
	texts.add_child(UiKit.text(card.description, UiKit.SMALL, 234, UiKit.TEXT if on else UiKit.SOFT))
	if on:
		texts.add_child(UiKit.label("Escolhido", UiKit.SMALL, UiKit.YELLOW))
	elif not mine:
		texts.add_child(UiKit.text(_how_to_win(id), UiKit.SMALL, 234, UiKit.YELLOW))
	return b


## Quem vencer para liberar. O ato que ainda não abriu não conta quem é o chefe.
static func _how_to_win(id: String) -> String:
	var i: int = Story.owner_of(id)
	var act: int = int(Story.locate(i)["act"]) + 1
	if i >= Story.playable():
		return "Em breve, no Ato %d da história" % act
	return "Vença %s na história (Ato %d)" % [Story.title_of(i), act]


## Cadeado por cima do desenho.
static func padlock(side: float) -> Control:
	var c := Control.new()
	c.size = Vector2.ONE * side
	c.modulate = Color(2.8, 3.0, 2.2) # o desenho debaixo está escurecido, e a cor dele passa para cá
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var mid := Vector2.ONE * side * 0.5
		c.draw_circle(mid, side * 0.3, Color(0.07, 0.06, 0.12, 0.85))
		c.draw_arc(mid + Vector2(0, -side * 0.05), side * 0.085, PI, TAU, 16, UiKit.YELLOW, side * 0.04, true)
		c.draw_rect(Rect2(mid + Vector2(-side * 0.125, -side * 0.05), Vector2(side * 0.25, side * 0.19)), UiKit.YELLOW)
		c.draw_circle(mid + Vector2(0, side * 0.045), side * 0.03, Color(0.15, 0.1, 0.05)))
	return c


func _choose(id: String) -> void:
	profile.set_power(id, online)
	profile.save()
	_refresh()
	changed.emit()
