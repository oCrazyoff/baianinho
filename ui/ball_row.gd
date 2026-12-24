class_name BallRow
extends Control
## Bolas que faltam para um lado, desenhadas em fila no placar. A bola encaçapada
## vira um buraco vazio; quando acaba o grupo, aparece a 8.

## 4x4 casas de 48 px: 0 = lugar vazio, 1 a 15 = bolas (uma imagem só, para desenhar tudo junto).
const SHEET: Texture2D = preload("res://assets/ui/balls.svg")
const GAP: float = 2.0
const LIT: float = 7.0 ## segundos de brilho: dá tempo de o aviso da carta sair da frente
const LAST: String = "Só falta a 8!"

var _ids: Array[int] = []
var _left: Array[int] = []
var _total: int = 7
var _d: float
var _lit: Dictionary = {} # bola que voltou para a mesa -> segundos que ainda brilha
var right: bool = false ## encosta na direita, no placar do lado de lá


func _init(d: float = 18.0) -> void:
	_d = d
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(7 * (d + GAP) - GAP, d)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## `ids`: bolas do grupo (vazio = mesa aberta). `left`: as que ainda estão na mesa.
func set_balls(ids: Array[int], left: Array[int], total: int) -> void:
	if ids == _ids: # a que voltou (Volta dos Mortos) acende: sem isso, ninguém percebia
		for id: int in left:
			if not id in _left:
				_lit[id] = LIT
	else:
		_lit.clear()
	set_process(not _lit.is_empty())
	_ids = ids
	_left = left
	_total = total
	queue_redraw()


func _process(delta: float) -> void:
	for id: int in _lit.keys():
		_lit[id] = float(_lit[id]) - delta
		if _lit[id] <= 0.0 or not id in _left:
			_lit.erase(id)
	set_process(not _lit.is_empty())
	queue_redraw()


func _draw() -> void:
	if not _ids.is_empty() and _left.is_empty():
		var f: Font = UiKit.text_font(700)
		var from: float = size.x - _d - 7.0 - f.get_string_size(LAST, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x if right else 0.0
		paint_ball(self, Vector2(from + _d * 0.5, _d * 0.5), _d * 0.5, 8)
		draw_string(f, Vector2(from + _d + 7, _d * 0.78), LAST, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiKit.WARNING)
		return
	var start: float = size.x - _total * (_d + GAP) + GAP if right else 0.0
	for i: int in _total:
		var c := Vector2(start + _d * 0.5 + i * (_d + GAP), _d * 0.5)
		var id: int = _ids[i] if i < _ids.size() and _ids[i] in _left else 0
		var grow: float = 1.0
		if _lit.has(id):
			var beat: float = 0.5 + 0.5 * sin(float(_lit[id]) * 7.0)
			grow = 1.1 + 0.15 * beat
			draw_circle(c, _d * (0.62 + 0.16 * beat), Color(UiKit.SUCCESS.lightened(0.3), minf(float(_lit[id]), 0.9)), true, -1.0, true)
		paint_ball(self, c, _d * 0.5 * grow, id)


## Uma bola de sinuca vista de frente (lisa, listrada ou a 8); 0 = lugar vazio.
static func paint_ball(ci: CanvasItem, c: Vector2, r: float, id: int) -> void:
	var cell := Rect2(Vector2(id % 4, id >> 2) * 48.0, Vector2(48, 48))
	ci.draw_texture_rect_region(SHEET, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), cell)
