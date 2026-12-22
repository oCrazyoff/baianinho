class_name PowerBar
extends Control
## Barra de força vertical (lado direito, como na arte de referência).
## Arraste para BAIXO para puxar o taco; solte para tacar. Funciona com mouse e toque.

signal power_drag(power: float)
signal power_release(power: float)

var power: float = 0.0:
	set(v):
		power = clampf(v, 0.0, 1.0)
		queue_redraw()
var interactive: bool = true

var _dragging: bool = false
var _start_y: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(56, 360)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if not interactive:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_start_y = event.position.y
			power = 0.0
			power_drag.emit(power)
		elif _dragging:
			_dragging = false
			power_release.emit(power)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		power = (event.position.y - _start_y) / (size.y * 0.85)
		power_drag.emit(power)
		accept_event()


func cancel() -> void:
	_dragging = false
	power = 0.0


func _draw() -> void:
	# Moldura com o nome em cima e a força em % embaixo
	draw_style_box(_rounded(UiKit.PANEL_DARK, 16), Rect2(-9, -36, size.x + 18, size.y + 72))
	_text(UiKit.font(700), "Força", -13.0, 15, UiKit.YELLOW)
	_text(UiKit.text_font(700), "%d%%" % roundi(power * 100.0), size.y + 25.0, 17, UiKit.TEXT)
	var w: float = 30.0
	var x: float = (size.x - w) * 0.5
	var track := Rect2(x, 0, w, size.y)
	draw_style_box(_rounded(Color("151520"), 15), track)
	# Preenchimento em degradê (amarelo -> laranja -> vermelho), de cima para baixo
	var fill_h: float = (size.y - 8) * power
	var steps: int = 24
	for i: int in steps:
		var t0: float = float(i) / steps
		if t0 * (size.y - 8) >= fill_h:
			break
		var seg_h: float = minf((size.y - 8) / steps, fill_h - t0 * (size.y - 8))
		var col: Color = UiKit.WARNING.lerp(UiKit.ORANGE, t0 * 1.4) if t0 < 0.7 else UiKit.ORANGE.lerp(UiKit.ERROR, (t0 - 0.7) / 0.3)
		draw_rect(Rect2(x + 4, 4 + t0 * (size.y - 8), w - 8, seg_h + 0.5), col)
	for i: int in range(1, 4):
		var mark: float = size.y * i / 4.0
		draw_line(Vector2(x + 6, mark), Vector2(x + w - 6, mark), Color(1, 1, 1, 0.22), 2.0)
	# Bolinha branca como "puxador"
	var handle_y: float = clampf(4 + fill_h, 18, size.y - 18)
	draw_circle(Vector2(size.x * 0.5, handle_y), 22, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(size.x * 0.5, handle_y - 1), 20, Color(0.97, 0.96, 0.92))
	draw_circle(Vector2(size.x * 0.5 - 6, handle_y - 8), 5, Color(1, 1, 1))


func _text(font: Font, content: String, y: float, font_size: int, color: Color) -> void:
	var w: float = font.get_string_size(content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2((size.x - w) * 0.5, y), content, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _rounded(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_color = Color(1, 1, 1, 0.1)
	sb.set_border_width_all(2)
	return sb
