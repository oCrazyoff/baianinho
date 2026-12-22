class_name ChalkIcon
extends Control
## Cubo de giz de sinuca desenhado por código: topo gasto pelo taco e lados azuis.
## É a "energia" das cartas: aparece na bandeja de giz e no custo de cada carta.

const TOP := Color("b4d9ff")
const LEFT := Color("5c9df2")
const RIGHT := Color("3a6ccb")
const DIP := Color("3f78d6")

var _number: String = ""


func _init(side: float = 28.0, number: String = "") -> void:
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	_number = number
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), true, _number)


## Desenha um giz em `rect`. Apagado (`on` = false) vira só o lugar vazio dele.
## `glow` de 0 a 1 clareia, para mostrar o giz que uma carta vai gastar.
static func paint(ci: CanvasItem, rect: Rect2, on: bool = true, number: String = "", glow: float = 0.0) -> void:
	var s: float = minf(rect.size.x, rect.size.y)
	var c: Vector2 = rect.get_center()
	var a := c + Vector2(0, -0.44) * s
	var b := c + Vector2(0.4, -0.23) * s
	var d := c + Vector2(-0.4, -0.23) * s
	var m := c + Vector2(0, -0.02) * s
	var drop := Vector2(0, 0.44) * s
	var hull := PackedVector2Array([a, b, b + drop, m + drop, d + drop, d])
	# Contorno grosso e arredondado
	var line := hull.duplicate()
	line.append(a)
	var edge := UiKit.OUTLINE if on else Color(0, 0, 0, 0.35)
	ci.draw_polyline(line, edge, s * 0.16, true)
	for p: Vector2 in hull:
		ci.draw_circle(p, s * 0.08, edge, true, -1.0, true)
	if not on:
		ci.draw_colored_polygon(hull, Color("3a3950"))
		ci.draw_polyline(PackedVector2Array([d, m, b]), Color(0, 0, 0, 0.25), s * 0.05, true)
		ci.draw_line(m, m + drop, Color(0, 0, 0, 0.25), s * 0.05, true)
		return
	var w: float = glow * 0.75
	ci.draw_colored_polygon(PackedVector2Array([d, m, m + drop, d + drop]), LEFT.lerp(Color.WHITE, w))
	ci.draw_colored_polygon(PackedVector2Array([m, b, b + drop, m + drop]), RIGHT.lerp(Color.WHITE, w))
	ci.draw_colored_polygon(PackedVector2Array([a, b, m, d]), TOP.lerp(Color.WHITE, w))
	# Buraquinho que o taco gasta no topo
	var dip := PackedVector2Array()
	var center: Vector2 = c + Vector2(0, -0.23) * s
	for i: int in 18:
		dip.append(center + Vector2(cos(TAU * i / 18.0) * 0.21, sin(TAU * i / 18.0) * 0.105) * s)
	ci.draw_colored_polygon(dip, DIP.lerp(Color.WHITE, w))
	# Quinas claras
	ci.draw_polyline(PackedVector2Array([d, m, b]), Color(1, 1, 1, 0.45), maxf(1.0, s * 0.035), true)
	if number != "":
		var font: Font = UiKit.text_font(800)
		var fs: int = int(s * 0.62)
		var text_w: float = font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at: Vector2 = c + Vector2(-text_w * 0.5, fs * 0.42)
		ci.draw_string_outline(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(s * 0.2), UiKit.OUTLINE)
		ci.draw_string(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
