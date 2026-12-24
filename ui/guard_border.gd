class_name GuardBorder
extends Control
## Moldura em volta da tela inteira enquanto você está protegido (pedido do dono): azul de giz com o Escudo, prata e
## lilás com o Espelho. Só na sua tela: o outro lado não pode saber (`CardSystem.is_secret`). Fica parada numa malha só,
## e o que pulsa é a transparência do nó; um brilho corre pela borda.

const DEPTH: float = 58.0 ## até onde a luz entra na tela
const EDGE: float = 7.0
const LOOKS: Dictionary = { # borda, luz, brilho que corre
	"chalk_shield": [Color("4aa3ff"), Color("1f6fff"), Color("d6ecff")],
	"mirror": [Color("d9c2ff"), Color("9a4dff"), Color("ffffff")],
}

var _id: String = ""
var _shown: float = 0.0 # 0 = sem moldura, 1 = inteira
var _flash: float = 0.0
var _time: float = 0.0
var _glint: _Glint


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_glint = _Glint.new()
	add_child(_glint)
	resized.connect(queue_redraw)


## "" = a proteção acabou: a moldura acende uma última vez e some.
func set_guard(id: String) -> void:
	if id == _id:
		return
	_id = id
	_flash = 1.0
	if id != "":
		visible = true
		_glint.tint = look()[2]
		queue_redraw()


func look() -> Array:
	return LOOKS.get(_id, LOOKS["chalk_shield"])


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_flash = move_toward(_flash, 0.0, delta * 1.6)
	_shown = move_toward(_shown, 1.0 if _id != "" else 0.0, delta * (3.0 if _id != "" else 1.3))
	if _shown <= 0.0:
		visible = false
		return
	modulate.a = _shown * minf(0.72 + 0.14 * sin(_time * 2.4) + 0.4 * _flash, 1.0)
	_glint.place(size, _time)


func _draw() -> void:
	var c: Array = look()
	var brush := PolyBrush.new()
	var outer := PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
	var ring := func(from: float, to: float, a: Color, b: Color) -> void:
		for i: int in 4:
			var p: Vector2 = outer[i]
			var q: Vector2 = outer[(i + 1) % 4]
			var pi_: Vector2 = (size * 0.5 - p).sign()
			var qi: Vector2 = (size * 0.5 - q).sign()
			brush.poly(PackedVector2Array([p + pi_ * from, q + qi * from, q + qi * to, p + pi_ * to]), PackedColorArray([a, a, b, b]))
	ring.call(EDGE, DEPTH * 0.4, Color(c[1], 0.62), Color(c[1], 0.24))
	ring.call(DEPTH * 0.4, DEPTH, Color(c[1], 0.24), Color(c[1], 0.0))
	ring.call(0.0, EDGE, c[0], c[0])
	# Cantos lapidados, como a moldura de um espelho ou a quina de um cubo de giz
	const CORNER: float = 74.0
	for i: int in 4:
		var p: Vector2 = outer[i]
		var s: Vector2 = (size * 0.5 - p).sign()
		brush.flat(PackedVector2Array([p, p + Vector2(CORNER, 0.0) * s, p + Vector2(CORNER * 0.62, 15.0) * s, p + Vector2(15.0, 15.0) * s]), c[0])
		brush.flat(PackedVector2Array([p, p + Vector2(0.0, CORNER) * s, p + Vector2(15.0, CORNER * 0.62) * s, p + Vector2(15.0, 15.0) * s]), (c[0] as Color).darkened(0.14))
		brush.flat(PackedVector2Array([p + Vector2(4.0, 4.0) * s, p + Vector2(30.0, 4.0) * s, p + Vector2(13.0, 13.0) * s, p + Vector2(4.0, 30.0) * s]), Color(c[2], 0.85))
	brush.paint(self)


## O brilho que dá a volta na tela.
class _Glint extends Control:
	const LENGTH: float = 210.0
	const LAP: float = 5.5

	var tint: Color = Color.WHITE
	var _a: Vector2
	var _b: Vector2

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func place(area: Vector2, time: float) -> void:
		var whole: float = (area.x + area.y) * 2.0
		_a = _at(area, fmod(time / LAP, 1.0) * whole)
		_b = _at(area, fmod(time / LAP + LENGTH / whole, 1.0) * whole)
		queue_redraw()

	static func _at(area: Vector2, d: float) -> Vector2:
		if d < area.x:
			return Vector2(d, 0.0)
		if d < area.x + area.y:
			return Vector2(area.x, d - area.x)
		if d < area.x * 2.0 + area.y:
			return Vector2(area.x * 2.0 + area.y - d, area.y)
		return Vector2(0.0, (area.x + area.y) * 2.0 - d)

	func _draw() -> void:
		if _a.x != _b.x and _a.y != _b.y:
			return # virando a quina
		var mid: Vector2 = (_a + _b) * 0.5
		var clear := Color(tint, 0.0)
		draw_polyline_colors(PackedVector2Array([_a, mid, _b]), PackedColorArray([clear, tint, clear]), GuardBorder.EDGE * 2.0)
