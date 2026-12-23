class_name CardIcon
extends Control
## Ícone de carta ou amuleto, desenhado por código (nítido em qualquer tamanho).

var kind: String = "":
	set(v):
		kind = v
		queue_redraw()
var tint: Color = Color(0.98, 0.96, 0.92)


func _init(p_kind: String = "", p_size: float = 64.0) -> void:
	kind = p_kind
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Coordenadas de -1 a 1 a partir do centro.
func _p(x: float, y: float) -> Vector2:
	return size * 0.5 + Vector2(x, y) * minf(size.x, size.y) * 0.5


func _poly(points: Array[Vector2], color: Color) -> void:
	var out := PackedVector2Array()
	for v: Vector2 in points:
		out.append(_p(v.x, v.y))
	draw_colored_polygon(out, color)


func _draw() -> void:
	var u: float = minf(size.x, size.y) * 0.5
	var w: float = maxf(2.0, u * 0.11)
	var c: Color = tint
	var gold := Color(1.0, 0.76, 0.25)
	var red := Color(0.98, 0.34, 0.36)
	var blue := Color(0.45, 0.78, 1.0)
	var dark := Color(0.09, 0.07, 0.17)
	var wood := Color(0.86, 0.6, 0.34)
	match kind:
		"long_aim":
			draw_circle(_p(-0.68, 0.62), u * 0.22, c)
			for i: int in 4:
				var a: float = 0.24 + i * 0.2
				draw_line(_p(-0.68 + a * 1.35, 0.62 - a * 1.2), _p(-0.68 + (a + 0.11) * 1.35, 0.62 - (a + 0.11) * 1.2), c, w, true)
			draw_arc(_p(0.62, -0.55), u * 0.26, 0, TAU, 28, gold, w, true)
			draw_circle(_p(0.62, -0.55), u * 0.09, gold)
		"inverted_cue":
			draw_line(_p(-0.75, 0.55), _p(0.6, -0.3), wood, w * 1.5, true)
			draw_line(_p(0.2, -0.05), _p(0.6, -0.3), Color(0.35, 0.16, 0.1), w * 2.1, true)
			draw_circle(_p(0.8, -0.42), u * 0.17, c)
			draw_arc(_p(-0.05, 0.1), u * 0.72, PI * 1.05, PI * 1.6, 18, red, w, true)
			_poly([Vector2(0.02, -0.78), Vector2(0.4, -0.66), Vector2(0.1, -0.4)], red)
		"one_eye":
			for s: float in [-1.0, 1.0]:
				if s < 0.0:
					draw_circle(_p(-0.45, 0.0), u * 0.34, c)
					draw_circle(_p(-0.4, 0.03), u * 0.17, dark)
				else:
					draw_arc(_p(0.45, -0.1), u * 0.34, PI * 0.1, PI * 0.9, 16, red, w * 1.2, true)
					for k: float in [0.3, 0.5, 0.7]:
						var d := Vector2.from_angle(PI * k)
						draw_line(_p(0.45 + d.x * 0.34, -0.1 + d.y * 0.34), _p(0.45 + d.x * 0.56, -0.1 + d.y * 0.56), red, w * 0.8, true)
		"shaky_hand":
			_poly([Vector2(-0.3, 0.7), Vector2(-0.42, 0.0), Vector2(-0.2, -0.1), Vector2(0.28, -0.1), Vector2(0.42, 0.1), Vector2(0.3, 0.7)], c)
			for i: int in 4:
				draw_line(_p(-0.26 + i * 0.18, 0.0), _p(-0.3 + i * 0.2, -0.6 + absf(i - 1.4) * 0.1), c, w * 1.4, true)
			draw_line(_p(0.36, 0.25), _p(0.62, -0.06), c, w * 1.4, true)
			for s: float in [-1.0, 1.0]:
				draw_arc(_p(s * 0.5, -0.1), u * 0.38, (PI * 0.8 if s < 0.0 else -PI * 0.2), (PI * 1.2 if s < 0.0 else PI * 0.2), 8, red, w * 0.8, true)
		"blocked_pocket":
			draw_circle(_p(0, 0), u * 0.68, wood)
			draw_circle(_p(0, 0), u * 0.52, dark)
			draw_line(_p(-0.5, -0.5), _p(0.5, 0.5), red, w * 2.0, true)
			draw_line(_p(0.5, -0.5), _p(-0.5, 0.5), red, w * 2.0, true)
		"extra_chalk", "lucky_chalk":
			_poly([Vector2(-0.55, -0.2), Vector2(0.0, -0.5), Vector2(0.55, -0.2), Vector2(0.0, 0.1)], blue.lightened(0.35))
			_poly([Vector2(-0.55, -0.2), Vector2(0.0, 0.1), Vector2(0.0, 0.7), Vector2(-0.55, 0.4)], blue)
			_poly([Vector2(0.55, -0.2), Vector2(0.0, 0.1), Vector2(0.0, 0.7), Vector2(0.55, 0.4)], blue.darkened(0.25))
			draw_circle(_p(0.0, -0.2), u * 0.13, blue.darkened(0.35))
			if kind == "lucky_chalk":
				_star(_p(0.58, -0.58), u * 0.27, gold)
		"double_shot":
			for x: float in [-0.35, 0.35]:
				_poly([Vector2(x - 0.32, -0.55), Vector2(x + 0.32, 0.0), Vector2(x - 0.32, 0.55)], gold if x > 0.0 else c)
		"ice_table":
			for i: int in 3:
				var d := Vector2.from_angle(PI / 3.0 * i + PI * 0.5) * 0.75
				draw_line(_p(-d.x, -d.y), _p(d.x, d.y), blue.lightened(0.3), w, true)
				for s: float in [-1.0, 1.0]:
					var mid: Vector2 = d * s * 0.6
					for t: float in [-0.7, 0.7]:
						var tip: Vector2 = mid + (d * s).normalized().rotated(t) * 0.25
						draw_line(_p(mid.x, mid.y), _p(tip.x, tip.y), blue.lightened(0.3), w * 0.8, true)
		"explosive_ball":
			for i: int in 8:
				var d := Vector2.from_angle(TAU * i / 8.0)
				var o := Vector2(-d.y, d.x) * 0.16
				_poly([d * 0.38 + o, d * (0.9 if i % 2 == 0 else 0.7), d * 0.38 - o], Color(1.0, 0.55, 0.15))
			draw_circle(_p(0, 0), u * 0.46, gold)
			draw_circle(_p(0, 0), u * 0.3, dark)
		"greedy_pockets", "rabbit_foot":
			draw_circle(_p(0, 0.05), u * 0.66, wood)
			draw_circle(_p(0, 0.05), u * 0.52, dark)
			if kind == "greedy_pockets":
				for i: int in 5:
					var x: float = -0.4 + i * 0.2
					var y: float = -0.45 + absf(x) * 0.35
					_poly([Vector2(x - 0.1, y), Vector2(x + 0.1, y), Vector2(x, y + 0.24)], c)
				draw_circle(_p(0.0, 0.25), u * 0.18, red)
			else:
				_star(_p(0.0, 0.05), u * 0.32, gold)
		"bribed_referee":
			draw_circle(_p(-0.12, 0.12), u * 0.42, gold)
			_poly([Vector2(-0.1, -0.3), Vector2(0.82, -0.3), Vector2(0.82, 0.0), Vector2(0.2, 0.05)], gold)
			draw_circle(_p(-0.12, 0.12), u * 0.17, dark)
			for x: float in [-0.5, -0.12, 0.26]:
				draw_line(_p(x * 0.7 - 0.1, -0.5), _p(x - 0.1, -0.82), c, w * 0.8, true)
		"card_up_sleeve", "firm_glove":
			for i: int in 3:
				draw_set_transform(_p(-0.05, 0.75), (i - 1) * 0.42)
				draw_rect(Rect2(Vector2(-0.26, -1.3) * u, Vector2(0.52, 0.8) * u), c if i != 1 else gold)
				draw_rect(Rect2(Vector2(-0.26, -1.3) * u, Vector2(0.52, 0.8) * u), dark, false, maxf(1.5, w * 0.35))
			draw_set_transform(Vector2.ZERO)
			_poly([Vector2(-0.5, 0.3), Vector2(0.42, 0.3), Vector2(0.55, 0.82), Vector2(-0.62, 0.82)], Color(0.55, 0.35, 0.95))
		"light_fingers":
			draw_rect(Rect2(_p(-0.05, -0.75), Vector2(0.62, 0.9) * u), gold)
			draw_rect(Rect2(_p(-0.05, -0.75), Vector2(0.62, 0.9) * u), dark, false, maxf(1.5, w * 0.35))
			for i: int in 3:
				draw_line(_p(-0.8, 0.62 - i * 0.2), _p(0.1 - i * 0.03, 0.22 - i * 0.24), c, w * 1.6, true)
			draw_line(_p(-0.75, 0.7), _p(0.3, 0.45), c, w * 1.6, true)
			draw_circle(_p(-0.6, 0.5), u * 0.27, c)
		"master_hand":
			draw_arc(_p(0, 0), u * 0.62, 0, TAU, 36, gold, w, true)
			draw_circle(_p(0, 0), u * 0.2, c)
			for i: int in 4:
				var d := Vector2.from_angle(TAU * i / 4.0)
				draw_line(_p(d.x * 0.42, d.y * 0.42), _p(d.x * 0.88, d.y * 0.88), c, w, true)
		"whirlpool":
			var pts := PackedVector2Array()
			for i: int in 60:
				pts.append(_p(0, 0) + Vector2.from_angle(i * 0.28) * u * (0.08 + i * 0.013))
			draw_polyline(pts, blue, w * 1.3, true)
			draw_circle(_p(0, 0), u * 0.14, c)
		"samurai_cut":
			_poly([Vector2(-0.35, 0.2), Vector2(0.72, -0.82), Vector2(0.8, -0.6), Vector2(-0.2, 0.36)], c)
			draw_line(_p(-0.5, 0.05), _p(-0.05, 0.5), gold, w * 1.3, true)
			draw_line(_p(-0.3, 0.3), _p(-0.75, 0.75), red, w * 1.8, true)
		"curse":
			draw_circle(_p(0, -0.12), u * 0.55, c)
			draw_rect(Rect2(_p(-0.3, 0.25), Vector2(0.6, 0.4) * u), c)
			for x: float in [-0.23, 0.23]:
				draw_circle(_p(x, -0.1), u * 0.17, Color(0.6, 0.3, 0.95))
			for x: float in [-0.12, 0.12]:
				draw_line(_p(x, 0.42), _p(x, 0.65), dark, w * 0.7, true)
		"heist":
			_poly([Vector2(-0.25, -0.35), Vector2(0.25, -0.35), Vector2(0.65, 0.3), Vector2(0.5, 0.72), Vector2(-0.5, 0.72), Vector2(-0.65, 0.3)], wood)
			_poly([Vector2(-0.32, -0.72), Vector2(0.32, -0.72), Vector2(0.18, -0.38), Vector2(-0.18, -0.38)], wood)
			draw_line(_p(-0.25, -0.38), _p(0.25, -0.38), red, w * 1.2, true)
			_star(_p(0, 0.25), u * 0.27, gold)
		"hellfire":
			_poly([Vector2(0.05, -0.88), Vector2(0.55, -0.05), Vector2(0.55, 0.4), Vector2(0.25, 0.78), Vector2(-0.25, 0.78), Vector2(-0.55, 0.4), Vector2(-0.5, -0.1), Vector2(-0.22, -0.3)], red)
			_poly([Vector2(0.05, -0.2), Vector2(0.3, 0.3), Vector2(0.18, 0.68), Vector2(-0.18, 0.68), Vector2(-0.3, 0.3)], gold)
		"glasses":
			for x: float in [-0.42, 0.42]:
				draw_circle(_p(x, 0.05), u * 0.32, Color(blue.r, blue.g, blue.b, 0.5))
				draw_arc(_p(x, 0.05), u * 0.32, 0, TAU, 28, c, w, true)
			draw_line(_p(-0.1, 0.0), _p(0.1, 0.0), c, w, true)
			draw_line(_p(-0.74, 0.0), _p(-0.92, -0.25), c, w, true)
			draw_line(_p(0.74, 0.0), _p(0.92, -0.25), c, w, true)
		"thermos":
			_poly([Vector2(-0.45, -0.15), Vector2(0.4, -0.15), Vector2(0.3, 0.68), Vector2(-0.35, 0.68)], c)
			draw_arc(_p(0.42, 0.2), u * 0.22, -PI * 0.5, PI * 0.5, 14, c, w, true)
			for x: float in [-0.25, 0.0, 0.25]:
				draw_arc(_p(x, -0.5), u * 0.16, PI * 0.6, PI * 1.4, 8, gold, w * 0.8, true)
		"medal":
			_poly([Vector2(-0.4, -0.8), Vector2(0.4, -0.8), Vector2(0.12, 0.0), Vector2(-0.12, 0.0)], red)
			draw_circle(_p(0, 0.3), u * 0.42, gold)
			_star(_p(0, 0.3), u * 0.26, Color(0.85, 0.5, 0.1))
		"heart":
			for x: float in [-0.32, 0.32]:
				draw_circle(_p(x, -0.2), u * 0.36, tint)
			_poly([Vector2(-0.64, -0.05), Vector2(0.64, -0.05), Vector2(0.0, 0.75)], tint)
		"chips":
			draw_circle(_p(0, 0), u * 0.8, Color(0.9, 0.3, 0.45))
			for i: int in 6:
				draw_arc(_p(0, 0), u * 0.68, TAU * i / 6.0, TAU * i / 6.0 + 0.45, 6, c, u * 0.24)
			draw_circle(_p(0, 0), u * 0.45, c)
			draw_circle(_p(0, 0), u * 0.34, Color(0.9, 0.3, 0.45))


func _star(center: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in 10:
		pts.append(center + Vector2.from_angle(-PI * 0.5 + PI * i / 5.0) * (r if i % 2 == 0 else r * 0.45))
	draw_colored_polygon(pts, color)
