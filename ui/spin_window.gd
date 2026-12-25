class_name SpinWindow
extends Control
## A bola branca grande no meio da tela, para escolher com o dedo onde o taco bate.
## Abre ao tocar no efeito pequeno (SpinPicker); com o mouse o pequeno continua direto.

signal spin_changed(spin: Vector2)

const BALL: float = 400.0

var _dim: Control
var _ball: SpinPicker
var _note: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var w := UiKit.window(0.6)
	_dim = w["dim"]
	add_child(_dim)
	_dim.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed():
			close())
	(_dim.get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE # tocar fora também fecha
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	(w["box"] as VBoxContainer).add_child(row)
	_ball = SpinPicker.new()
	_ball.big = true
	_ball.spin_changed.connect(func(s: Vector2) -> void:
		_refresh()
		spin_changed.emit(s))
	row.add_child(_ball)
	_ball.custom_minimum_size = Vector2.ONE * BALL
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 300
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	side.add_theme_constant_override("separation", 16)
	row.add_child(side)
	side.add_child(UiKit.header("Efeito", "target"))
	var hint := UiKit.label("Toque ou arraste até onde o taco vai bater na bola", UiKit.BODY, UiKit.SOFT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side.add_child(hint)
	_note = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	_note.custom_minimum_size.y = 96
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	side.add_child(_note)
	side.add_child(UiKit.paint(UiKit.button("Voltar ao meio", func() -> void: _ball.choose(Vector2.ZERO), Vector2(0, 62)), UiKit.BLUE))
	side.add_child(UiKit.primary(UiKit.button("Pronto", close, Vector2(0, 72))))


func open(spin: Vector2) -> void:
	_ball.spin = spin
	_refresh()
	_dim.visible = true


func close() -> void:
	_dim.visible = false
	_ball.release()


func is_open() -> bool:
	return _dim.visible


func _refresh() -> void:
	_note.text = describe(_ball.spin)


## O que o efeito faz, em palavras.
static func describe(spin: Vector2) -> String:
	var parts: PackedStringArray = []
	if spin.y > 0.15:
		parts.append("A branca segue em frente depois de bater")
	elif spin.y < -0.15:
		parts.append("A branca volta depois de bater")
	if absf(spin.x) > 0.15:
		parts.append("%s da tabela para a %s" % ["Sai" if parts.is_empty() else "sai", "direita" if spin.x > 0.0 else "esquerda"])
	return "Bem no meio, sem efeito" if parts.is_empty() else " e ".join(parts)
