class_name ChalkIcon
extends Control
## Cubo de giz de sinuca: topo gasto pelo taco e lados azuis. São imagens prontas
## (assets/ui/chalk*.svg), porque polígonos soltos pesam no celular e na Web.
## É a "energia" das cartas: aparece na bandeja de giz e no custo de cada carta.

const FULL: Texture2D = preload("res://assets/ui/chalk.svg")
const EMPTY: Texture2D = preload("res://assets/ui/chalk_empty.svg")
const GLOW: Texture2D = preload("res://assets/ui/chalk_glow.svg")

var _number: String = ""


func _init(side: float = 28.0, number: String = "") -> void:
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	_number = number
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), true, _number)


## Desenha um giz em `rect`. Apagado (`on` = false) vira só o lugar vazio dele.
## `glow` de 0 a 1 clareia, para mostrar o giz que uma carta vai gastar.
static func paint(ci: CanvasItem, rect: Rect2, on: bool = true, number: String = "", glow: float = 0.0) -> void:
	var s: float = minf(rect.size.x, rect.size.y)
	var c: Vector2 = rect.get_center()
	var box := Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s))
	ci.draw_texture_rect(FULL if on else EMPTY, box, false)
	if not on:
		return
	if glow > 0.0:
		ci.draw_texture_rect(GLOW, box, false, Color(1, 1, 1, glow * 0.75))
	if number != "":
		var font: Font = UiKit.text_font(800)
		var fs: int = int(s * 0.62)
		var text_w: float = font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var at: Vector2 = c + Vector2(-text_w * 0.5, fs * 0.42)
		ci.draw_string_outline(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(s * 0.2), UiKit.OUTLINE)
		ci.draw_string(font, at, number, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
