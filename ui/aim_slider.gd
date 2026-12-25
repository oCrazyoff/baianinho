class_name AimSlider
extends Control
## Gira o taco para os lados sem arrastar no meio da tela (pedido do dono). O puxador sai do
## centro: perto dele o ajuste é bem fino, longe gira mais, e segurar na ponta continua
## girando. Ao soltar, volta para o centro e a mira fica onde está. As setas das pontas dão
## um toquinho, ou giram enquanto apertadas. Só emite `turned`: quem mira é o AimController.

signal turned(delta: float)

const SIZE := Vector2(400, 54)
const ARROW: float = 54.0
const KNOB: float = 19.0
const FINE: float = 0.10 # radianos até a ponta: a parte reta, que manda perto do centro
const WIDE: float = 0.75 # e a parte que cresce ao se afastar
const EDGE: float = 0.97
const EDGE_SPEED: float = 0.9 # radianos por segundo com o puxador na ponta
const TAP: float = 0.0025 # um toque na seta (uns 0,14 graus)
const HOLD_AFTER: float = 0.3
const HOLD_SPEED: float = 0.06
const HOLD_MAX: float = 0.5
const TICK_ANGLE: float = 0.03

var _x: float = 0.0 # puxador, de -1 a 1
var _grab: float = 0.0
var _dragging: bool = false
var _arrow: int = 0 # seta apertada: -1, 0 ou 1
var _held: float = 0.0
var _roll: float = 0.0 # anda os risquinhos, para ver que está girando


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_release()


## Alguém está com o dedo ou o mouse nela.
func is_busy() -> bool:
	return _dragging or _arrow != 0


## Quanto a mira gira com o puxador em `x`.
static func offset(x: float) -> float:
	return FINE * x + WIDE * x * x * x


func _reach() -> float:
	return size.x * 0.5 - ARROW - KNOB - 4.0


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var at: float = (event as InputEventMouseButton).position.x
		_release()
		if event.is_pressed():
			if at < ARROW or at > size.x - ARROW:
				_arrow = -1 if at < ARROW else 1
				_turn(TAP * _arrow)
			else:
				_dragging = true # pega de qualquer ponto, sem a mira pular
				_x = 0.0
				_grab = at
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var to: float = clampf(((event as InputEventMouseMotion).position.x - _grab) / _reach(), -1.0, 1.0)
		var step: float = offset(to) - offset(_x)
		_x = to
		_turn(step)
		accept_event()


func _process(delta: float) -> void:
	if _dragging and absf(_x) > EDGE:
		_turn(signf(_x) * EDGE_SPEED * delta)
	elif _arrow != 0:
		_held += delta
		if _held > HOLD_AFTER:
			_turn(_arrow * minf(HOLD_SPEED + (_held - HOLD_AFTER) * 0.2, HOLD_MAX) * delta)
	elif not _dragging and _x != 0.0:
		_x = move_toward(_x * exp(-delta * 18.0), 0.0, 0.002)
		queue_redraw()


func _turn(delta: float) -> void:
	_roll += delta
	queue_redraw()
	turned.emit(delta)


func _release() -> void:
	_dragging = false
	_arrow = 0
	_held = 0.0
	queue_redraw()


func _draw() -> void:
	var mid := size * 0.5
	var frame := UiKit.flat(UiKit.PANEL_DARK, 14)
	frame.border_color = UiKit.EDGE
	frame.set_border_width_all(2)
	draw_style_box(frame, Rect2(Vector2.ZERO, size))
	for side: int in [-1, 1]:
		var c := Vector2(mid.x + side * (size.x - ARROW) * 0.5, mid.y)
		if _arrow == side:
			draw_style_box(UiKit.flat(UiKit.BLUE, 14), Rect2(c - Vector2.ONE * (ARROW * 0.5 - 4.0), Vector2.ONE * (ARROW - 8.0)))
		var tip := c + Vector2(side * 9.0, 0)
		draw_polyline(PackedVector2Array([tip + Vector2(-side * 14.0, -12), tip, tip + Vector2(-side * 14.0, 12)]), UiKit.TEXT, 5.0, true)
	var half: float = mid.x - ARROW
	var track := Rect2(ARROW, mid.y - 15.0, half * 2.0, 30.0)
	draw_style_box(UiKit.flat(UiKit.FIELD, 15), track)
	var gap: float = 18.0
	var shift: float = fposmod(_roll / TICK_ANGLE * gap, gap)
	var x: float = -half + 10.0 + shift
	while x < half - 10.0:
		var fade: float = 1.0 - absf(x) / half
		draw_line(Vector2(mid.x + x, mid.y - 7.0), Vector2(mid.x + x, mid.y + 7.0), Color(UiKit.MUTED, 0.75 * fade), 2.0)
		x += gap
	var knob := Vector2(mid.x + _x * _reach(), mid.y)
	draw_circle(knob + Vector2(0, 1), KNOB + 2.0, Color(0, 0, 0, 0.35))
	draw_circle(knob, KNOB, UiKit.ORANGE if _dragging else UiKit.TEXT)
