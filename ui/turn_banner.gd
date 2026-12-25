class_name TurnBanner
extends Control
## Faixa que atravessa o meio da tela quando muda quem joga: rosto, "SUA VEZ!" ou
## "VEZ DE FULANO" e um apoio embaixo. Some sozinha e não segura o clique: dá para mirar
## com ela na tela.

signal finished

const HEIGHT: float = 116.0
const HOLD_MINE: float = 1.1
const HOLD_OTHER: float = 0.85

var _band: Panel
var _row: HBoxContainer
var _face: TextureRect
var _title: Label
var _note: Label
var _tween: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	visible = false


func _ready() -> void:
	_band = Panel.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_band.offset_top = -HEIGHT * 0.5 - 20.0
	_band.offset_bottom = HEIGHT * 0.5 - 20.0
	add_child(_band)
	_row = HBoxContainer.new()
	_row.set_anchors_preset(Control.PRESET_FULL_RECT)
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 20)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_child(_row)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.custom_minimum_size = Vector2(92, 92)
	_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(_face)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_child(texts)
	_title = UiKit.label("", UiKit.DISPLAY)
	_title.add_theme_font_override("font", UiKit.font(800))
	texts.add_child(_title)
	_note = UiKit.label("", UiKit.H3)
	texts.add_child(_note)


## `color`: cor do lado de quem joga. `mine` deixa a faixa cheia, mais forte e mais demorada.
func open(title: String, note: String, face: Texture2D, color: Color, mine: bool) -> void:
	_title.text = title
	_title.add_theme_font_size_override("font_size", UiKit.DISPLAY if title.length() <= 20 else UiKit.H1)
	_note.text = note
	_note.visible = note != ""
	_note.add_theme_color_override("font_color", UiKit.TEXT if mine else UiKit.SOFT)
	_face.texture = face
	var sb := UiKit.flat(UiKit.CHOSEN if mine else UiKit.PANEL_DARK, 0)
	sb.border_color = UiKit.YELLOW if mine else color
	sb.border_width_top = 4
	sb.border_width_bottom = 4
	_band.add_theme_stylebox_override("panel", sb)
	if _tween:
		_tween.kill()
	visible = true
	modulate.a = 0.0
	_band.pivot_offset = Vector2(size.x * 0.5, HEIGHT * 0.5)
	_band.scale = Vector2(1.0, 0.2)
	_row.offset_left = -260.0
	_row.offset_right = -260.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.1)
	_tween.parallel().tween_property(_band, "scale:y", 1.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_tween.parallel().tween_property(_row, "offset_left", 0.0, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.parallel().tween_property(_row, "offset_right", 0.0, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_tween.tween_interval(HOLD_MINE if mine else HOLD_OTHER)
	_tween.tween_property(self, "modulate:a", 0.0, 0.2)
	_tween.tween_callback(close)


func close() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	if visible:
		visible = false
		finished.emit()
