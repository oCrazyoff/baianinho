class_name CuePlacer
extends Control
## Depois de uma falta: arrastar a branca para qualquer lugar livre da mesa vista de cima
## (ou tocar onde ela deve ficar). "Pronto" ou Enter confirma; as setas ajustam fino.
## Só mostra e emite sinais: quem mexe na bola é o main.gd.

signal moved(screen_pos: Vector2)
signal nudged(direction: Vector2)
signal confirmed

var _dragging: bool = false
var _at: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _grab := Vector2.ZERO # de onde a pessoa pegou a bola até o centro dela
var _target := Vector2.INF # último ponto do arraste, mandado uma vez por quadro

const GRAB_RADIUS: float = 60.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var done := UiKit.primary(UiKit.button("Pronto", func() -> void: confirmed.emit(), Vector2(200, 60)))
	done.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	done.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	done.grow_vertical = Control.GROW_DIRECTION_BEGIN
	done.offset_right = -24
	done.offset_bottom = -98
	done.offset_left = done.offset_right
	done.offset_top = done.offset_bottom
	add_child(done)


func open() -> void:
	visible = true
	_dragging = false


func close() -> void:
	visible = false
	_target = Vector2.INF
	_dragging = false


## Onde a branca está na tela agora.
func set_ball(at: Vector2) -> void:
	_at = at


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	if _target.is_finite():
		moved.emit(_target)
		_target = Vector2.INF
	queue_redraw()
	var dir: Vector2 = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir != Vector2.ZERO:
		nudged.emit(dir * delta * (0.06 if Input.is_key_pressed(KEY_SHIFT) else 0.35))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.is_pressed()
		if _dragging:
			# Pegou perto da bola: ela vem junto, sem pular para o dedo
			var at: Vector2 = (event as InputEventMouseButton).position
			_grab = _at - at if at.distance_to(_at) < GRAB_RADIUS else Vector2.ZERO
			_target = at + _grab
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_target = (event as InputEventMouseMotion).position + _grab
		accept_event()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		confirmed.emit()


func _draw() -> void:
	var r: float = 27.0 + (0.0 if _dragging else sin(_time * 4.0) * 2.5)
	draw_arc(_at, r, 0, TAU, 40, UiKit.OUTLINE, 7.0, true)
	draw_arc(_at, r, 0, TAU, 40, UiKit.YELLOW, 4.0, true)
	for i: int in 4: # setinhas: dá para arrastar para todo lado
		var d := Vector2.from_angle(i * PI * 0.5)
		var side: Vector2 = d.orthogonal() * 7.0
		var tip: Vector2 = _at + d * (r + 15.0)
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 9.0 + side, tip - d * 9.0 - side]), UiKit.YELLOW)
