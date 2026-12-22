class_name NameTags
extends Control
## Nome em cima da cabeça de cada um na partida. Quem está na vez ganha a etiqueta
## laranja, maior e com uma seta. Desenhado em 2D: fica nítido e não pesa no 3D.

const TOP_LIMIT: float = 150.0 # acima disso é o placar

## [{"at": Vector2 (ponta da seta), "text", "side", "active"}]
var _tags: Array[Dictionary] = []
var _time: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_tags(tags: Array[Dictionary]) -> void:
	if tags.is_empty() and _tags.is_empty():
		return
	_tags = tags
	queue_redraw()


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
	var team: Color = UiKit.ORANGE if int(t["side"]) == 0 else UiKit.BLUE.lightened(0.2)
	var font: Font = UiKit.font(700)
	var size_px: int = 20 if active else 15
	var text: String = t["text"]
	var area := Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x + 24.0, size_px + 14.0)
	var tip: Vector2 = t["at"]
	if active:
		tip.y += sin(_time * 5.0) * 4.0
	if tip.x < -40.0 or tip.x > size.x + 40.0:
		return # fora da tela: o placar já diz de quem é a vez
	tip.x = clampf(tip.x, area.x * 0.5 + 8.0, size.x - area.x * 0.5 - 116.0) # à esquerda da barra de força
	tip.y = maxf(tip.y, TOP_LIMIT + area.y + 10.0)
	var box := Rect2(tip - Vector2(area.x * 0.5, area.y + 10.0), area)
	var style := UiKit.flat(Color("b86a00f5") if active else UiKit.PANEL_DARK, 12)
	style.border_color = UiKit.YELLOW if active else team
	style.set_border_width_all(3 if active else 2)
	draw_style_box(style, box)
	if active:
		draw_colored_polygon(PackedVector2Array([tip + Vector2(-10, -11), tip + Vector2(10, -11), tip]), UiKit.YELLOW)
	draw_string(font, box.position + Vector2(12.0, size_px + 4.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, UiKit.TEXT)
