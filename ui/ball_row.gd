class_name BallRow
extends Control
## Bolas que faltam para um lado, desenhadas em fila no placar. A bola encaçapada
## vira um buraco vazio; quando acaba o grupo, aparece a 8.

## 4x4 casas de 48 px: 0 = lugar vazio, 1 a 15 = bolas (uma imagem só, para desenhar tudo junto).
const SHEET: Texture2D = preload("res://assets/ui/balls.svg")
const D: float = 18.0
const GAP: float = 2.0

var _ids: Array[int] = []
var _left: Array[int] = []
var _total: int = 7


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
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
		paint_ball(self, c, D * 0.5, _ids[i] if i < _ids.size() and _ids[i] in _left else 0)


## Uma bola de sinuca vista de frente (lisa, listrada ou a 8); 0 = lugar vazio.
static func paint_ball(ci: CanvasItem, c: Vector2, r: float, id: int) -> void:
	var cell := Rect2(Vector2(id % 4, id >> 2) * 48.0, Vector2(48, 48))
	ci.draw_texture_rect_region(SHEET, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), cell)
