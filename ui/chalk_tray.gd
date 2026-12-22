class_name ChalkTray
extends Control
## Bandeja de giz: um cubo para cada giz que você tem. Com uma carta levantada, pisca o
## giz que ela vai gastar.

const CUBE: float = 27.0

## Custo da carta que está sendo olhada (0 = nenhuma).
var preview: int = 0:
	set(v):
		if v != preview:
			preview = v
			queue_redraw()

var _value: int = 0
var _max: int = 5
var _time: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(CardSystem.MAX_CHALK * (CUBE + 3.0) + 21.0, 66)
	custom_minimum_size = size


func set_value(value: int, max_value: int) -> void:
	_value = value
	_max = max_value
	queue_redraw()


func _process(delta: float) -> void:
	# Só redesenha enquanto pisca
	if preview > 0 and is_visible_in_tree():
		_time += delta
		queue_redraw()


func _draw() -> void:
	var sb := UiKit.flat(UiKit.PANEL_DARK, 14)
	sb.border_color = Color(1, 1, 1, 0.1)
	sb.set_border_width_all(2)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var short: bool = preview > _value
	draw_string(UiKit.font(700), Vector2(12, 21), "Giz", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.YELLOW)
	var count: String = "%d de %d" % [_value, _max]
	var font: Font = UiKit.text_font(700)
	var w: float = font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, Vector2(size.x - 12 - w, 21), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiKit.ERROR.lightened(0.25) if short else UiKit.TEXT)
	var pulse: float = 0.5 + 0.5 * sin(_time * 7.0)
	for i: int in _max:
		var spends: bool = not short and i < _value and i >= _value - preview
		var lift: float = 3.0 * pulse if spends else 0.0
		ChalkIcon.paint(self, Rect2(12 + i * (CUBE + 3.0), 31 - lift, CUBE, CUBE), i < _value, "", pulse if spends else 0.0)
