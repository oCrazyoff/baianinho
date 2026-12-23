class_name IconButton
extends Button
## Botão quadrado de cantos arredondados (guia de design) com um ícone de pacote pronto (GameIcon).

var icon_kind: String = "camera"
var diameter: float = 64.0


func _init(p_kind: String = "camera", p_diameter: float = 64.0) -> void:
	icon_kind = p_kind
	diameter = p_diameter
	custom_minimum_size = Vector2(diameter, diameter)
	focus_mode = Control.FOCUS_NONE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	GameIcon.texture(icon_kind) # carrega antes do primeiro desenho


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PANEL
	sb.set_corner_radius_all(int(diameter * 0.26))
	sb.border_color = Color(1, 1, 1, 0.12)
	sb.set_border_width_all(2)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = UiKit.PANEL_LIGHT
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = UiKit.ORANGE
	add_theme_stylebox_override("normal", sb)
	add_theme_stylebox_override("hover", hover)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_stylebox_override("hover_pressed", pressed)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _draw() -> void:
	GameIcon.draw_icon(self, icon_kind, Rect2(Vector2.ZERO, size), GameIcon.WHITE, 0.52)
