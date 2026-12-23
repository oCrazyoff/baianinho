class_name ElevationSlider
extends Control
## Ângulo do taco (inclinação), ao lado da barra de força. Arraste para cima para
## inclinar o taco; em cima, com força, a branca pula por cima das outras bolas.
## Funciona com mouse e toque (área grande, pega em qualquer ponto da barra).

signal elevation_changed(elevation: float)

const C = preload("res://simulation/constants.gd")

## 0..1 (0 = taco deitado, 1 = C.MAX_ELEVATION).
var value: float = 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var interactive: bool = true

var _dragging: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(60, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiKit.make_theme() # fica fora da HUD: sem isto, a dica sai no estilo padrão
	UiKit.tip(self, "Arraste para cima para inclinar o taco. Com força, a branca pula.")


func elevation() -> float:
	return value * C.MAX_ELEVATION


func reset() -> void:
	_dragging = false
	value = 0.0
	elevation_changed.emit(0.0)


func _track() -> Rect2:
	return Rect2(0, 54, size.x, size.y - 54)


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_set_from(event.position.y)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from(event.position.y)
		accept_event()


func _set_from(y: float) -> void:
	var t: Rect2 = _track()
	var v: float = 1.0 - (y - t.position.y - 20.0) / (t.size.y - 40.0)
	# Encaixa no zero para voltar fácil ao taco deitado
	value = 0.0 if v < 0.04 else v
	elevation_changed.emit(elevation())


func _draw() -> void:
	UiKit.draw_meter_frame(self, size, "Ângulo", "%d°" % roundi(rad_to_deg(elevation())))
	var t: Rect2 = _track()
	var w: float = 30.0
	var x: float = (size.x - w) * 0.5
	var track := Rect2(x, t.position.y, w, t.size.y)
	draw_style_box(UiKit.flat(Color("151520"), 15), track)
	# Preenchimento azul de baixo para cima
	var inner_h: float = t.size.y - 8.0
	var fill_h: float = inner_h * value
	if fill_h > 0.5:
		draw_style_box(UiKit.flat(UiKit.BLUE, 11), Rect2(x + 4, t.end.y - 4 - fill_h, w - 8, fill_h))
	# Puxador redondo
	var hy: float = clampf(t.end.y - 4 - fill_h, t.position.y + 20, t.end.y - 20)
	draw_circle(Vector2(size.x * 0.5, hy + 1), 22, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(size.x * 0.5, hy), 20, UiKit.TEXT)
	# Ícone no topo: bola e taco inclinado no ângulo atual
	var c := Vector2(size.x * 0.5, 24)
	var ball := c + Vector2(9, 6)
	draw_circle(ball, 7, UiKit.TEXT)
	var a: float = elevation()
	var dir := Vector2(-cos(a), -sin(a))
	var tip: Vector2 = ball + dir * 9.0
	draw_line(tip, tip + dir * 26.0, UiKit.ORANGE, 4.0, true)
	draw_line(Vector2(c.x - 20, ball.y + 7), Vector2(c.x + 20, ball.y + 7), UiKit.MUTED, 2.0)
