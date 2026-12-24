class_name AimController
extends Node
## Camada de input da tacada: transforma mouse/touch/teclado em intenção de tacada.
## Nenhuma lógica de jogo lê input direto, só os sinais daqui.
##
## Padrão SEM linha guia. Na sua vez a câmera fica atrás do taco:
##  - Arrastar para os LADOS gira o taco (Shift = mais fino). Subir e descer não faz nada:
##    para olhar a mesa existe o botão do olho (pedido do dono).
##  - A barra de mira (`ui/aim_slider.gd`) gira o taco pelo `turn`, com ajuste fino.
##  - A força vem SÓ da barra da direita: puxe para baixo e solte. Arrastar na tela não
##    mexe nela (pedido do dono: a força mudava sem querer).
##  - Setas giram a mira fino. Botão direito/Esc cancela a força.

signal aim_changed(angle: float)
signal power_changed(power: float)
signal shot_requested(angle: float, power: float)

const C = preload("res://simulation/constants.gd")
## Radianos por pixel ao arrastar para os lados.
const ROTATE_SENSITIVITY: float = 0.0025

var enabled: bool = false:
	set(v):
		enabled = v
		if not v:
			_cancel()
var angle: float = 0.0
var sensitivity: float = 1.0 # ajuste do jogador (Configurações)
var power: float = 0.0

## Taco Invertido: a mira anda para o lado contrário do que a pessoa manda.
var reversed: bool = false

var _dragging: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel()
	elif event is InputEventMouseMotion and _dragging:
		var k: float = 0.25 if Input.is_key_pressed(KEY_SHIFT) else 1.0
		_turn_by((event as InputEventMouseMotion).relative.x * ROTATE_SENSITIVITY * sensitivity * k)
	elif event is InputEventKey and event.pressed:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_cancel()


func _process(delta: float) -> void:
	if not enabled:
		return
	if _dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging = false # soltou em cima de um botão ou da barra
	var turn: float = Input.get_axis("ui_left", "ui_right")
	if turn != 0.0:
		var speed: float = 0.08 if Input.is_key_pressed(KEY_SHIFT) else 0.5
		_turn_by(turn * speed * delta)


## Giro vindo da barra de mira, em radianos.
func turn(delta: float) -> void:
	if enabled:
		_turn_by(delta * sensitivity)


## Força vinda da barra lateral (0..1).
func set_external_power(p: float) -> void:
	if enabled:
		_set_power(p)


## Solta a tacada com a força atual.
func release_power() -> void:
	if not enabled:
		return
	if power >= C.MIN_POWER:
		var final_power := power
		power = 0.0
		shot_requested.emit(angle, final_power)
	else:
		_set_power(0.0)


func _turn_by(delta: float) -> void:
	_set_angle(angle + (-delta if reversed else delta))


func _set_angle(a: float) -> void:
	angle = wrapf(a, -PI, PI)
	aim_changed.emit(angle)


func _set_power(v: float) -> void:
	power = v
	power_changed.emit(power)


func _cancel() -> void:
	_dragging = false
	_set_power(0.0)
