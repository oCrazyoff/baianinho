class_name SpinPicker
extends Control
## Escolhe onde o taco bate na branca (efeito). Toque/arraste dentro da bola.
## Em cima = "siga", embaixo = "puxe", lados = efeito lateral. Clique duplo
## ou botão direito volta para o meio. No dedo, a pequena só abre a grande (SpinWindow).

signal spin_changed(spin: Vector2)
## Tocou com o dedo na bola pequena.
signal open_requested

var spin: Vector2 = Vector2.ZERO:
	set(v):
		spin = v.limit_length(1.0)
		queue_redraw()
var interactive: bool = true
var big: bool = false # a do meio da tela: tem mira, marcas e um ponto maior

var _dragging: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	if big:
		return
	custom_minimum_size = Vector2(116, 116)
	UiKit.tip(self, "Efeito: em cima segue, embaixo volta, nos lados muda a tabela")


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not big and mb.device == InputEvent.DEVICE_ID_EMULATION:
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				open_requested.emit()
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed or (mb.double_click and not big):
			_dragging = false
			choose(Vector2.ZERO)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				_set_from(mb.position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_set_from((event as InputEventMouseMotion).position)
		accept_event()


func _set_from(p: Vector2) -> void:
	var r: float = _radius()
	var v: Vector2 = (p - size * 0.5) / (r * 0.8)
	# Tela: y cresce para baixo; efeito: + em cima
	choose(Vector2(v.x, -v.y))


## A tela fechou com o dedo ainda na bola.
func release() -> void:
	_dragging = false


func choose(v: Vector2) -> void:
	spin = v
	spin_changed.emit(spin)


func _radius() -> float:
	return minf(size.x, size.y) * 0.5 - 4.0


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = _radius()
	draw_circle(c, r + 4.0, UiKit.PANEL_DARK, true, -1.0, true)
	# Bola branca com sombreado de esfera: borda mais escura e luz vindo de cima à esquerda
	draw_circle(c, r, Color(0.72, 0.71, 0.7), true, -1.0, true)
	var light: Vector2 = Vector2(-0.3, -0.35) * r
	var steps: int = 10
	for i: int in steps:
		var t: float = float(i + 1) / steps
		var rr: float = r * (1.0 - t * 0.85)
		var shade: float = lerpf(0.78, 0.99, t)
		draw_circle(c + light * t, rr, Color(shade, shade * 0.995, shade * 0.98), true, -1.0, true)
	draw_circle(c + light * 1.15, r * 0.12, Color(1, 1, 1, 0.9), true, -1.0, true)
	var line := Color(0.3, 0.3, 0.4, 0.35)
	draw_line(c - Vector2(r * 0.8, 0), c + Vector2(r * 0.8, 0), line, 2.0)
	draw_line(c - Vector2(0, r * 0.8), c + Vector2(0, r * 0.8), line, 2.0)
	var dot: Vector2 = c + Vector2(spin.x, -spin.y) * r * 0.8
	var d: float = 24.0 if big else 9.0
	if big: # até onde o taco alcança
		draw_arc(c, r * 0.8, 0.0, TAU, 64, line, 2.0, true)
		draw_arc(c, r * 0.4, 0.0, TAU, 48, line, 2.0, true)
	draw_circle(dot, d, Color(0.9, 0.15, 0.15), true, -1.0, true)
	draw_arc(dot, d, 0.0, TAU, 32, Color(0.4, 0.0, 0.0), 4.0 if big else 2.0, true)
