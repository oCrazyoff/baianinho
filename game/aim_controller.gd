class_name AimController
extends Node
## Camada de input: transforma mouse/touch/teclado em intenção de tacada.
## Nenhuma lógica de jogo lê input direto, só os sinais daqui.
##
## Padrão SEM linha guia. Duas câmeras:
##  - "aim" (atrás do personagem): arrastar para os lados gira o taco.
##  - "top" (de cima): o ponteiro aponta o taco; clicar e arrastar PARA TRÁS dá força.
## Nas duas, a barra de força da direita também funciona: arraste para baixo e solte.
## Setas giram a mira fino (Shift = mais fino). Botão direito/Esc cancela.

signal aim_changed(angle: float)
signal power_changed(power: float)
signal shot_requested(angle: float, power: float)

const C = preload("res://simulation/constants.gd")
## Distância (em metros na mesa) de arraste para chegar a 100% de força na visão de cima.
const FULL_POWER_DRAG: float = 0.45
## Radianos por pixel ao arrastar para os lados na visão do taco.
const ROTATE_SENSITIVITY: float = 0.0035

var enabled: bool = false:
	set(v):
		enabled = v
		if not v:
			_cancel()
var camera: Camera3D
var view_mode: String = "aim"
var cue_pos: Vector2 = Vector2.ZERO
var angle: float = 0.0
var power: float = 0.0

var _dragging: bool = false
var _rotating: bool = false
var _drag_start: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or camera == null:
		return
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if view_mode == "aim":
			if _rotating:
				var k: float = 0.25 if Input.is_key_pressed(KEY_SHIFT) else 1.0
				_set_angle(angle + mm.relative.x * ROTATE_SENSITIVITY * k)
			return
		var p: Variant = _to_table(mm.position)
		if p == null:
			return
		if _dragging:
			_update_power(p)
		else:
			_aim_at(p)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if view_mode == "aim":
				_rotating = mb.pressed
				return
			var p: Variant = _to_table(mb.position)
			if mb.pressed and p != null:
				_aim_at(p)
				_dragging = true
				_drag_start = p
				_set_power(0.0)
			elif not mb.pressed and _dragging:
				_dragging = false
				release_power()
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel()
	elif event is InputEventKey and event.pressed:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_cancel()


func _process(delta: float) -> void:
	if not enabled or _dragging:
		return
	var turn: float = Input.get_axis("ui_left", "ui_right")
	if turn != 0.0:
		var speed: float = 0.15 if Input.is_key_pressed(KEY_SHIFT) else 0.8
		_set_angle(angle + turn * speed * delta)


## Força vinda da barra lateral (0..1).
func set_external_power(p: float) -> void:
	if enabled:
		_set_power(p)


## Solta a tacada com a força atual (barra lateral ou arraste).
func release_power() -> void:
	if not enabled:
		return
	if power >= C.MIN_POWER:
		var final_power := power
		_set_power(0.0)
		shot_requested.emit(angle, final_power)
	else:
		_set_power(0.0)


func _set_angle(a: float) -> void:
	angle = wrapf(a, -PI, PI)
	aim_changed.emit(angle)


func _aim_at(p: Vector2) -> void:
	if p.distance_to(cue_pos) < 0.001:
		return
	_set_angle((p - cue_pos).angle())


func _update_power(p: Vector2) -> void:
	var pull: float = -(p - _drag_start).dot(Vector2.from_angle(angle))
	_set_power(clampf(pull / FULL_POWER_DRAG, 0.0, 1.0))


func _set_power(v: float) -> void:
	power = v
	power_changed.emit(power)


func _cancel() -> void:
	_dragging = false
	_rotating = false
	_set_power(0.0)


## Projeta um ponto da tela no plano da mesa (altura do centro das bolas).
func _to_table(screen_pos: Vector2) -> Variant:
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var normal: Vector3 = camera.project_ray_normal(screen_pos)
	var hit: Variant = Plane(Vector3.UP, C.BALL_RADIUS).intersects_ray(origin, normal)
	if hit == null:
		return null
	var h: Vector3 = hit
	return Vector2(h.x, h.z)
