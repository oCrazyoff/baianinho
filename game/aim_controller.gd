class_name AimController
extends Node
## Camada de input: transforma mouse/touch/teclado em intenção de tacada.
## Nenhuma lógica de jogo lê input direto, só os sinais daqui.
##
## Como mirar (padrão, SEM linha guia):
##  - Mouse: mover o ponteiro gira o taco em volta da branca.
##  - Clicar/tocar e ARRASTAR PARA TRÁS (para longe do alvo) define a força.
##  - Soltar dá a tacada. Soltar quase sem força, ou botão direito/Esc, cancela.
##  - Teclado: setas esquerda/direita ajustam a mira fino; Shift deixa mais fino.

signal aim_changed(angle: float)
signal power_changed(power: float)
signal shot_requested(angle: float, power: float)

const C = preload("res://simulation/constants.gd")
## Distância (em metros na mesa) de arraste para chegar a 100% de força.
const FULL_POWER_DRAG: float = 0.45

var enabled: bool = false:
	set(v):
		enabled = v
		if not v:
			_cancel()
var camera: Camera3D
var cue_pos: Vector2 = Vector2.ZERO
var angle: float = 0.0
var power: float = 0.0

var _dragging: bool = false
var _drag_start: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or camera == null:
		return
	if event is InputEventMouseMotion:
		var p: Variant = _to_table(event.position)
		if p == null:
			return
		if _dragging:
			_update_power(p)
		else:
			_aim_at(p)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var p: Variant = _to_table(mb.position)
			if mb.pressed and p != null:
				_aim_at(p)
				_dragging = true
				_drag_start = p
				_set_power(0.0)
			elif not mb.pressed and _dragging:
				_dragging = false
				if power >= C.MIN_POWER:
					var final_power := power
					_set_power(0.0)
					shot_requested.emit(angle, final_power)
				else:
					_set_power(0.0)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel()
	elif event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		if k.keycode == KEY_ESCAPE:
			_cancel()


func _process(delta: float) -> void:
	if not enabled or _dragging:
		return
	var turn: float = Input.get_axis("ui_left", "ui_right")
	if turn != 0.0:
		var speed: float = 0.15 if Input.is_key_pressed(KEY_SHIFT) else 0.8
		angle = wrapf(angle + turn * speed * delta, -PI, PI)
		aim_changed.emit(angle)


func _aim_at(p: Vector2) -> void:
	if p.distance_to(cue_pos) < 0.001:
		return
	angle = (p - cue_pos).angle()
	aim_changed.emit(angle)


func _update_power(p: Vector2) -> void:
	var pull: float = -(p - _drag_start).dot(Vector2.from_angle(angle))
	_set_power(clampf(pull / FULL_POWER_DRAG, 0.0, 1.0))


func _set_power(v: float) -> void:
	power = v
	power_changed.emit(power)


func _cancel() -> void:
	_dragging = false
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
