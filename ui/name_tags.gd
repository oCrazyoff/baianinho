class_name NameTags
extends Control
## Nome de cada um na partida, com uma seta apontando para a cabeça dele. Quem está na vez
## ganha a etiqueta laranja e maior. A etiqueta fica em cima da cabeça; se ali não couber
## (placar, borda da tela, painéis), vai para o lado ou para baixo e a seta vira junto.
## Desenhado em 2D: fica nítido e não pesa no 3D.

const TOP_LIMIT: float = 128.0 # acima disso é o placar
const BOTTOM_LIMIT: float = 135.0 # cartas e botões
const RIGHT_LIMIT: float = 116.0 # barra de força
const ARROW: float = 13.0

## [{"id", "head": Vector2 (meio da cabeça), "radius": tamanho dela na tela, "text", "side", "active"}]
var _tags: Array[Dictionary] = []
var _placed: Dictionary = {} # id -> {"box": Rect2, "way": Vector2}: onde a etiqueta está agora
var _time: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `blocked`: painéis que a etiqueta não pode tapar.
func set_tags(tags: Array[Dictionary], blocked: Array[Rect2] = []) -> void:
	if tags.is_empty() and _tags.is_empty():
		return
	_tags = tags
	var seen: Dictionary = {}
	var k: float = 1.0 - exp(-get_process_delta_time() * 14.0)
	for t: Dictionary in _tags:
		var id: int = t["id"]
		var old: Dictionary = _placed.get(id, {})
		var spot: Dictionary = _find_spot(t, blocked, old.get("way", Vector2.ZERO))
		if not old.is_empty():
			var box: Rect2 = spot["box"]
			var was: Vector2 = (old["box"] as Rect2).get_center()
			box.position += (was - box.get_center()) * (1.0 - k) # desliza até o lugar novo
			spot["box"] = box
		seen[id] = spot
	_placed = seen
	queue_redraw()


func _font_size(t: Dictionary) -> int:
	return 20 if t["active"] else 15


func _find_spot(t: Dictionary, blocked: Array[Rect2], last: Vector2) -> Dictionary:
	var px: int = _font_size(t)
	var area := Vector2(UiKit.font(700).get_string_size(t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 24.0, px + 14.0)
	var head: Vector2 = t["head"]
	var free := Rect2(8.0, TOP_LIMIT, size.x - RIGHT_LIMIT - 8.0, size.y - TOP_LIMIT - BOTTOM_LIMIT)
	var out: Vector2 = Vector2.LEFT if head.x < size.x * 0.5 else Vector2.RIGHT
	var ways: Array[Vector2] = [Vector2.UP, out, -out, Vector2.DOWN]
	if last != Vector2.ZERO:
		ways.push_front(last) # continua do mesmo lado enquanto couber, para não ficar pulando
	for way: Vector2 in ways:
		var gap: float = float(t["radius"]) + ARROW + 3.0
		var box := Rect2(head + way * (gap + absf(way.x) * area.x * 0.5 + absf(way.y) * area.y * 0.5) - area * 0.5, area)
		if free.encloses(box) and not blocked.any(func(r: Rect2) -> bool: return r.intersects(box)):
			return {"box": box, "way": way}
	# Não coube inteiro em lado nenhum: o ponto livre da tela mais perto da cabeça
	var at: Vector2 = (head + Vector2(0.0, float(t["radius"]) * 0.8 + area.y)).clamp(free.position + area * 0.5, free.end - area * 0.5)
	return {"box": Rect2(at - area * 0.5, area), "way": Vector2.ZERO}


## Seta que sai da borda da etiqueta na direção da cabeça: [ponta, base, base]. Vazia se a
## etiqueta está em cima do meio da cabeça.
static func arrow(box: Rect2, head: Vector2, length: float) -> PackedVector2Array:
	var c: Vector2 = box.get_center()
	var d: Vector2 = head - c
	var half: Vector2 = box.size * 0.5
	if absf(d.x) <= half.x and absf(d.y) <= half.y:
		return PackedVector2Array()
	var dir: Vector2 = d.normalized()
	var reach: float = minf(half.x / maxf(absf(dir.x), 0.0001), half.y / maxf(absf(dir.y), 0.0001))
	var edge: Vector2 = c + dir * reach
	var side: Vector2 = dir.orthogonal() * length * 0.8
	return PackedVector2Array([edge + dir * length, edge - dir * 3.0 + side, edge - dir * 3.0 - side])


func _process(delta: float) -> void:
	_time += delta


func _draw() -> void:
	for t: Dictionary in _tags:
		if not t["active"]:
			_paint(t)
	for t: Dictionary in _tags: # quem está na vez fica por cima
		if t["active"]:
			_paint(t)


func _paint(t: Dictionary) -> void:
	var active: bool = t["active"]
	var a: float = float(t.get("alpha", 1.0)) # fica transparente junto com o boneco que tapa a mesa
	var team: Color = UiKit.ORANGE if int(t["side"]) == 0 else UiKit.BLUE.lightened(0.2)
	var box: Rect2 = _placed[t["id"]]["box"]
	var head: Vector2 = t["head"]
	if active: # balança na direção de quem está na vez
		box.position += (head - box.get_center()).limit_length(1.0) * sin(_time * 5.0) * 4.0
	var tri: PackedVector2Array = arrow(box, head, ARROW if active else ARROW * 0.65)
	if not tri.is_empty():
		draw_colored_polygon(tri, (UiKit.YELLOW if active else team) * Color(1, 1, 1, a))
	var style := UiKit.flat(Color("b86a00f5") if active else UiKit.PANEL_DARK, 12)
	style.border_color = UiKit.YELLOW if active else team
	style.set_border_width_all(3 if active else 2)
	style.bg_color.a *= a
	style.border_color.a *= a
	draw_style_box(style, box)
	var px: int = _font_size(t)
	draw_string(UiKit.font(700), box.position + Vector2(12.0, px + 4.0), t["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiKit.TEXT * Color(1, 1, 1, a))
