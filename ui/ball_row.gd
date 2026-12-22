class_name BallRow
extends Control
## Bolas que faltam para um lado, desenhadas em fila no placar. A bola encaçapada
## vira um buraco vazio; quando acaba o grupo, aparece a 8.

const D: float = 18.0
const GAP: float = 2.0

var _ids: Array[int] = []
var _left: Array[int] = []
var _total: int = 7


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(7 * (D + GAP), D)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## `ids`: bolas do grupo (vazio = mesa aberta). `left`: as que ainda estão na mesa.
func set_balls(ids: Array[int], left: Array[int], total: int) -> void:
	_ids = ids
	_left = left
	_total = total
	queue_redraw()


func _draw() -> void:
	if not _ids.is_empty() and _left.is_empty():
		paint_ball(self, Vector2(D * 0.5, D * 0.5), D * 0.5, 8)
		draw_string(UiKit.text_font(700), Vector2(D + 7, D * 0.78), "Só falta a 8!", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.WARNING)
		return
	for i: int in _total:
		var c := Vector2(D * 0.5 + i * (D + GAP), D * 0.5)
		if i < _ids.size() and _ids[i] in _left:
			paint_ball(self, c, D * 0.5, _ids[i])
		else:
			draw_circle(c, D * 0.5 - 2.0, Color(0, 0, 0, 0.35), true, -1.0, true)
			draw_arc(c, D * 0.5 - 2.0, 0, TAU, 24, Color(1, 1, 1, 0.16), 1.5, true)


## Uma bola de sinuca vista de frente (lisa, listrada ou a 8).
static func paint_ball(ci: CanvasItem, c: Vector2, r: float, id: int) -> void:
	var color: Color = TableView.BALL_COLORS[id if id <= 8 else id - 8]
	if id == 8:
		color = Color("26252f")
	ci.draw_circle(c, r, UiKit.OUTLINE, true, -1.0, true)
	r -= 1.5
	if id > 8:
		ci.draw_circle(c, r, Color("f3f0e6"), true, -1.0, true)
		# Faixa colorida: um pedaço de círculo entre duas alturas
		var band := PackedVector2Array()
		var a0: float = asin(0.55)
		for i: int in 9:
			band.append(c + Vector2.from_angle(lerpf(-a0, a0, i / 8.0)) * r)
		for i: int in 9:
			band.append(c + Vector2.from_angle(lerpf(PI - a0, PI + a0, i / 8.0)) * r)
		ci.draw_colored_polygon(band, color)
	else:
		ci.draw_circle(c, r, color, true, -1.0, true)
	ci.draw_circle(c, r * 0.36, Color("f3f0e6"), true, -1.0, true)
	ci.draw_circle(c + Vector2(-0.38, -0.45) * r, r * 0.2, Color(1, 1, 1, 0.75), true, -1.0, true)
