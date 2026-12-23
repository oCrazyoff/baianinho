class_name CoinText
extends RichTextLabel
## Texto centralizado que desenha a moeda do jogo antes de cada "N moedas".
## Use em todo lugar que falar de ganhar ou gastar moedas.

var _size: int
var _pattern := RegEx.create_from_string("[+-]?\\d+ moedas?")


## `wrap` > 0 quebra a linha nessa largura; 0 deixa a largura do próprio texto.
func _init(p_text: String, p_size: int, color: Color = UiKit.TEXT, wrap: float = 0.0) -> void:
	_size = p_size
	fit_content = true
	scroll_active = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap > 0.0 else TextServer.AUTOWRAP_OFF
	custom_minimum_size.x = wrap
	add_theme_font_override("normal_font", UiKit.text_font(500) if wrap > 0.0 else UiKit.font(700) if p_size >= 21 else UiKit.text_font(600))
	add_theme_font_size_override("normal_font_size", p_size)
	add_theme_color_override("default_color", color)
	add_theme_color_override("font_outline_color", UiKit.OUTLINE)
	add_theme_constant_override("outline_size", 6 if p_size >= 21 else 4)
	write(p_text)


func write(p_text: String) -> void:
	clear()
	push_paragraph(HORIZONTAL_ALIGNMENT_CENTER)
	var at: int = 0
	var side: int = roundi(_size * 1.4)
	for hit: RegExMatch in _pattern.search_all(p_text):
		add_text(p_text.substr(at, hit.get_start() - at))
		add_image(GameIcon.texture("coins"), side, side, Color.WHITE, INLINE_ALIGNMENT_CENTER)
		add_text(" " + hit.get_string())
		at = hit.get_end()
	add_text(p_text.substr(at))
	pop()
