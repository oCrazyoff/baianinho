class_name SyncOverlay
extends ColorRect
## Carregando por cima da partida enquanto esta tela está atrasada em relação à sala
## (internet caiu, o jogo ficou parado, o outro lado não responde). Segura os cliques, para
## ninguém jogar numa mesa velha. Se demorar, oferece sair.

signal leave_requested

const LEAVE_AFTER: float = 8.0

var _label: Label
var _leave: Button
var _spinner: Control
var _time: float = 0.0


func _init() -> void:
	color = Color(UiKit.PANEL_DARK, 0.62)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel(UiKit.PANEL, 18, 26)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_spinner = Control.new()
	_spinner.custom_minimum_size = Vector2(72, 72)
	_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_spinner.draw.connect(_draw_spinner)
	box.add_child(_spinner)
	_label = UiKit.label("", UiKit.H2)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_label)
	_leave = UiKit.paint(UiKit.button("Sair da partida", func() -> void: leave_requested.emit(), Vector2(260, 54)), UiKit.GRAY)
	_leave.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_leave)


## Mostra `text`, ou some se for "".
func set_text(text: String) -> void:
	if text == "":
		visible = false
		return
	if not visible:
		visible = true
		_time = 0.0
		_leave.visible = false
	_label.text = text


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_leave.visible = _time > LEAVE_AFTER
	_spinner.queue_redraw()


func _draw_spinner() -> void:
	var c: Vector2 = _spinner.size * 0.5
	_spinner.draw_arc(c, 28.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12), 8.0, true)
	_spinner.draw_arc(c, 28.0, _time * 5.0, _time * 5.0 + PI * 0.6, 24, UiKit.ORANGE, 8.0, true)
