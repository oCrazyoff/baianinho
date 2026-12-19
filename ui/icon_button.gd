class_name IconButton
extends Button
## Botão redondo com ícone desenhado por código (sem arquivos de imagem).

var icon_kind: String = "crosshair"
var diameter: float = 64.0


func _init(p_kind: String = "crosshair", p_diameter: float = 64.0) -> void:
	icon_kind = p_kind
	diameter = p_diameter
	custom_minimum_size = Vector2(diameter, diameter)
	focus_mode = Control.FOCUS_NONE


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.11, 0.24, 0.88)
	sb.set_corner_radius_all(int(diameter))
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(2)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.18, 0.38, 0.95)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.95, 0.55, 0.12)
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_stylebox_override("hover_pressed", pressed)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.5
	var col := Color(0.97, 0.95, 0.92)
	var w: float = maxf(2.0, r * 0.08)
	match icon_kind:
		"crosshair":
			draw_arc(c, r * 0.45, 0, TAU, 32, col, w, true)
			draw_circle(c, r * 0.07, col)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * r * 0.3, c + d * r * 0.62, col, w, true)
		"cue":
			draw_line(c + Vector2(-r * 0.45, r * 0.45), c + Vector2(r * 0.35, -r * 0.35), col, w * 1.6, true)
			draw_circle(c + Vector2(r * 0.42, -r * 0.42), r * 0.1, col)
			draw_rect(Rect2(c + Vector2(-r * 0.55, r * 0.05), Vector2(r * 0.4, r * 0.28)), col, false, w * 0.8)
		"chat":
			var rect := Rect2(c - Vector2(r * 0.5, r * 0.38), Vector2(r, r * 0.62))
			draw_rect(rect, col, true)
			draw_colored_polygon(PackedVector2Array([rect.position + Vector2(r * 0.2, rect.size.y - 1), rect.position + Vector2(r * 0.45, rect.size.y - 1), rect.position + Vector2(r * 0.15, rect.size.y + r * 0.25)]), col)
			for i: int in 3:
				draw_circle(rect.get_center() + Vector2((i - 1) * r * 0.25, 0), r * 0.06, Color(0.13, 0.11, 0.24))
		"pause":
			draw_rect(Rect2(c + Vector2(-r * 0.28, -r * 0.32), Vector2(r * 0.18, r * 0.64)), col)
			draw_rect(Rect2(c + Vector2(r * 0.1, -r * 0.32), Vector2(r * 0.18, r * 0.64)), col)
		"eye":
			draw_arc(c, r * 0.4, PI * 0.15, PI * 0.85, 16, col, w, true)
			draw_arc(c, r * 0.4, PI * 1.15, PI * 1.85, 16, col, w, true)
			draw_circle(c, r * 0.16, col)
