class_name TablePicker
extends Control
## Base das escolhas feitas em cima da mesa vista de cima (caçapa, bolas): a faixa com a carta
## e o que fazer, em cima, e o "Cancelar" embaixo. Só mostra e emite sinais.

signal cancelled

var _title: Label
var _sub: Label
var _art: Control


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var top := UiKit.panel(UiKit.PANEL, 14, 12)
	top.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top.offset_top = 14
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	top.add_child(row)
	_art = Control.new()
	_art.custom_minimum_size = Vector2(54, 54)
	row.add_child(_art)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	_title = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	texts.add_child(_title)
	_sub = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	texts.add_child(_sub)
	var back := UiKit.paint(UiKit.button("Cancelar", func() -> void: cancelled.emit(), Vector2(190, 54)), UiKit.GRAY)
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.grow_horizontal = Control.GROW_DIRECTION_BOTH
	back.grow_vertical = Control.GROW_DIRECTION_BEGIN
	back.offset_top = -14
	back.offset_bottom = -14
	add_child(back)


func _open(card_id: String, title: String, sub: String) -> void:
	UiKit.clear(_art)
	var picture: Control = CardView.art_view(card_id, 54)
	_art.add_child(picture)
	picture.size = Vector2(54, 54)
	_title.text = title
	_sub.text = sub
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25).set_delay(0.15)


func close() -> void:
	visible = false
