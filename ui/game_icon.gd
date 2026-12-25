class_name GameIcon
extends Control
## Ícone pronto (Material Symbols, ver assets/ui/icons/CREDITS.md),
## pintado numa cor só e com uma sombra leve para destacar no fundo roxo.
## A moeda ("coins"), a lojinha ("shop") e a camisa no cabide ("wardrobe") já têm as próprias cores: desenhe com Color.WHITE.

const DIR: String = "res://assets/ui/icons/"
const FILES: Dictionary = {
	"crown": "crown.svg",
	"coins": "coin.png",
	"chat": "chat.svg",
	"camera": "visibility.svg",
	"down": "keyboard_arrow_down.svg",
	"up": "keyboard_arrow_up.svg",
	"trophy": "emoji_events.svg",
	"clock": "timer.svg",
	"duo": "group.svg",
	"pass": "sports_esports.svg",
	"target": "my_location.svg",
	"pause": "pause.svg",
	"lock": "lock.svg",
	"check": "check_circle.svg",
	"shop": "shop.svg",
	"wardrobe": "wardrobe.svg",
	"settings": "settings.svg",
	"exit": "logout.svg",
	"play": "play_arrow.svg",
	"sell": "delete.svg",
	"close": "close.svg",
	"tick": "check.svg",
	"info": "info.svg",
	"person": "person.svg",
	"power": "bolt.svg",
}
const GOLD := Color(1.0, 0.76, 0.22)
const WHITE := Color(0.97, 0.95, 0.92)

var kind: String = "trophy":
	set(v):
		kind = v
		queue_redraw()
var color: Color = WHITE:
	set(v):
		color = v
		queue_redraw()
## Fração do tamanho do controle ocupada pelo ícone.
var fill: float = 1.0
var shadow: bool = true


## Já têm as próprias cores: desenhe com branco.
const COLORED: Array[String] = ["coins", "shop", "wardrobe"]


## A cor para desenhar `p_kind`: a dele, ou `tint`.
static func own_color(p_kind: String, tint: Color) -> Color:
	return Color.WHITE if p_kind in COLORED else tint


static var _cache: Dictionary = {}


static func texture(p_kind: String) -> Texture2D:
	if not FILES.has(p_kind):
		return null
	if not _cache.has(p_kind):
		_cache[p_kind] = load(DIR + String(FILES[p_kind]))
	return _cache[p_kind]


func _init(p_kind: String = "trophy", p_color: Color = WHITE) -> void:
	# Carrega antes do primeiro desenho: textura carregada dentro do _draw sai como um quadrado branco
	texture(p_kind)
	kind = p_kind
	color = p_color
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _draw() -> void:
	draw_icon(self, kind, Rect2(Vector2.ZERO, size), color, fill, shadow)


## Desenha o ícone centralizado em `rect` (usado também pelos botões redondos).
static func draw_icon(ci: CanvasItem, p_kind: String, rect: Rect2, col: Color, p_fill: float = 1.0, p_shadow: bool = true) -> void:
	var tex: Texture2D = texture(p_kind)
	if tex == null:
		return
	var side: float = minf(rect.size.x, rect.size.y) * p_fill
	var r := Rect2(rect.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	if p_shadow:
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(0, side * 0.05), r.size), false, Color(0.03, 0.02, 0.08, 0.45))
	ci.draw_texture_rect(tex, r, false, col)
