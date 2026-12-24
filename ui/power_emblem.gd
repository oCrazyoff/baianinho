class_name PowerEmblem
extends Control
## O escudo do poder: o desenho num disco escuro, com o anel que enche em volta. `lit` liga os
## raios e as faíscas de quando ele está pronto. Usado na barra de poder, na cena de quando ele é
## usado e no prêmio da história. Só polígonos, sem shader. O tamanho é o do disco; os raios
## passam para fora.

const RAYS: int = 14
const SPARKS: int = 7
const FRAME: float = 1.0 / 30.0

var level: float = 1.0 ## 0 a 1: quanto do anel está cheio
var lit: bool = false
var hush: float = 1.0 ## força dos raios, de 0 a 1

var _id: String = ""
var _side: float
var _main := Color.WHITE
var _second := Color.WHITE
var _time: float = 0.0
var _since: float = 0.0
var _art: Control


func _init(side: float, id: String = "") -> void:
	_side = side
	custom_minimum_size = Vector2(side, side)
	size = custom_minimum_size
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if id != "":
		set_power(id)


## As duas cores do poder, as mesmas do efeito no taco: a clara e a escura.
static func colors(id: String) -> Array[Color]:
	var look: Array = CuePowerFx.LOOKS.get(id, [Color("f472b6"), Color("7c3aed")])
	var a: Color = look[0]
	var b: Color = look[1]
	if a.get_luminance() < b.get_luminance():
		return [b, a]
	return [a, b]


func set_power(id: String) -> void:
	if id == _id:
		return
	_id = id
	_main = colors(id)[0]
	_second = colors(id)[1]
	if _art != null:
		_art.queue_free()
	_art = CardView.art_view(id, _side * 0.8)
	add_child(_art)
	_art.size = Vector2.ONE * _side * 0.8
	_art.position = Vector2.ONE * _side * 0.1
	queue_redraw()


## O desenho fica apagado enquanto o poder não está cheio.
func set_dimmed(v: bool) -> void:
	if _art != null:
		_art.modulate = Color(0.62, 0.6, 0.7) if v else Color.WHITE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_since += delta
	if _since >= FRAME:
		_since = fmod(_since, FRAME)
		queue_redraw()


func _draw() -> void:
	var mid := Vector2.ONE * _side * 0.5
	var r: float = _side * 0.5
	var b := PolyBrush.new()
	if lit and hush > 0.01:
		for i: int in RAYS:
			var angle: float = TAU * i / RAYS + _time * 0.5
			var reach: float = r * ((1.62 if i % 2 == 0 else 1.38) + 0.08 * sin(_time * 4.0 + i))
			var tint: Color = _main if i % 2 == 0 else _second
			b.poly(PackedVector2Array([mid, mid + Vector2.from_angle(angle - 0.12) * reach, mid + Vector2.from_angle(angle + 0.12) * reach]),
				PackedColorArray([Color(tint, hush), Color(tint, 0.0), Color(tint, 0.0)]))
	b.disc(mid, r, Color("14121f"), 48)
	b.disc(mid, r * 0.86, _second.darkened(0.72), 48)
	b.paint(self)
	var thick: float = r * 0.15
	draw_arc(mid, r - thick * 0.5, 0.0, TAU, 48, Color("2b2942"), thick, true)
	if level > 0.005:
		var from: float = -PI * 0.5
		var to: float = from + TAU * minf(level, 1.0)
		var tint: Color = _main.lightened(0.25 + 0.25 * sin(_time * 6.0)) if lit else _main
		draw_arc(mid, r - thick * 0.5, from, to, maxi(int(48 * level), 4), tint, thick, true)
	draw_arc(mid, r, 0.0, TAU, 48, Color(0, 0, 0, 0.55), 2.0, true)
	if lit and hush > 0.01:
		var sparks := PolyBrush.new()
		for i: int in SPARKS: # faíscas subindo em volta
			var life: float = fposmod(_time * 0.7 + i * 0.37, 1.0)
			var at: Vector2 = mid + Vector2.from_angle(TAU * i / SPARKS + 0.6) * r * 1.02 + Vector2(0, -r * 0.6 * life)
			sparks.disc(at, _side * 0.028 * (1.0 - life), Color(_main.lightened(0.5), hush))
		sparks.paint(self)
