class_name AimController
extends Node
## Camada de input da tacada: transforma mouse/touch/teclado em intenção de tacada.
## Nenhuma lógica de jogo lê input direto, só os sinais daqui.
##
## Padrão SEM linha guia. Na sua vez a câmera fica atrás do taco:
##  - Arrastar para os LADOS gira o taco (Shift = mais fino).
##  - Arrastar para BAIXO puxa o taco (força); soltar dá a tacada.
##    A direção é decidida nos primeiros pixels do arraste.
##  - A barra da direita também dá força: puxe para baixo e solte.
##  - Arrastar para CIMA olha mais para cima ou para baixo (roda do mouse e setas
##    para cima/baixo também).
##  - Setas giram a mira fino. Botão direito/Esc cancela a força.

signal aim_changed(angle: float)
signal power_changed(power: float)
signal shot_requested(angle: float, power: float)
## Olhar para cima (+) ou para baixo (-), em radianos.
signal look_moved(amount: float)

const C = preload("res://simulation/constants.gd")
## Radianos por pixel ao arrastar para os lados.
const ROTATE_SENSITIVITY: float = 0.0025
## Pixels arrastando para baixo para chegar a 100% de força.
const FULL_POWER_PIXELS: float = 320.0
const DECIDE_PIXELS: float = 10.0
## Radianos por pixel ao arrastar para cima/baixo olhando.
const LOOK_SENSITIVITY: float = 0.003

var enabled: bool = false:
	set(v):
		enabled = v
		if not v:
			_cancel()
var angle: float = 0.0
var sensitivity: float = 1.0 # ajuste do jogador (Configurações)
var power: float = 0.0

enum Drag { NONE, UNDECIDED, ROTATE, POWER, LOOK }
var _drag: int = Drag.NONE
var _drag_total: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_drag = Drag.UNDECIDED
				_drag_total = Vector2.ZERO
			else:
				if _drag == Drag.POWER:
					release_power()
				_drag = Drag.NONE
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_cancel()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			look_moved.emit(0.05)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			look_moved.emit(-0.05)
	elif event is InputEventMouseMotion and _drag != Drag.NONE:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		_drag_total += rel
		if _drag == Drag.UNDECIDED and _drag_total.length() >= DECIDE_PIXELS:
			if _drag_total.y > absf(_drag_total.x):
				_drag = Drag.POWER
			elif -_drag_total.y > absf(_drag_total.x) * 1.5:
				_drag = Drag.LOOK # começou para cima: olha (depois sobe e desce à vontade)
			else:
				_drag = Drag.ROTATE
		if _drag == Drag.ROTATE:
			var k: float = 0.25 if Input.is_key_pressed(KEY_SHIFT) else 1.0
			_set_angle(angle + rel.x * ROTATE_SENSITIVITY * sensitivity * k)
		elif _drag == Drag.LOOK:
			look_moved.emit(-rel.y * LOOK_SENSITIVITY)
		elif _drag == Drag.POWER:
			_set_power(clampf(_drag_total.y / FULL_POWER_PIXELS, 0.0, 1.0))
	elif event is InputEventKey and event.pressed:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			_cancel()


func _process(delta: float) -> void:
	if not enabled or _drag == Drag.POWER:
		return
	var turn: float = Input.get_axis("ui_left", "ui_right")
	if turn != 0.0:
		var speed: float = 0.08 if Input.is_key_pressed(KEY_SHIFT) else 0.5
		_set_angle(angle + turn * speed * delta)
	var look: float = Input.get_axis("ui_down", "ui_up")
	if look != 0.0:
		look_moved.emit(look * 0.8 * delta)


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


func _set_angle(a: float) -> void:
	angle = wrapf(a, -PI, PI)
	aim_changed.emit(angle)


func _set_power(v: float) -> void:
	power = v
	power_changed.emit(power)


func _cancel() -> void:
	_drag = Drag.NONE
	_set_power(0.0)
