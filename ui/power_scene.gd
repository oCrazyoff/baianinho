class_name PowerScene
extends Control
## O poder é a jogada máxima de cada um (pedido do dono): duas cenas curtas, uma quando o seu fica
## pronto e outra quando alguém usa, para todo mundo na mesa ver. Uma faixa inclinada com as cores
## do poder, o escudo dele e o nome bem grande. Fica na parte de cima, longe da branca e da barra
## de mira, não segura o clique e some sozinha.

signal finished
## Abriu na tela pela primeira vez (não quando volta de uma interrupção): hora do som. `used` = alguém usou; false = o seu ficou pronto.
signal started(used: bool)
## O poder saiu da faixa: hora de ele cair na mesa (ou em quem levou).
signal released(play: Dictionary)
## O escudo chegou no botão do poder.
signal landed

const ENTER: float = 0.24
const HOLD_USED: float = 1.55
const HOLD_READY: float = 1.35
const LEAVE: float = 0.34
const MIN_SEEN: float = 0.9 # interrompida antes disso, a cena volta depois
const LINES: int = 26
const HALF_USED: float = 128.0 # meia altura da faixa
const HALF_READY: float = 100.0
const LEAN: float = 26.0 # inclinação

var _now: Dictionary = {} # {"id", "used", "top", "title", "note", "face", "play", "to"}
var _time: float = 0.0
var _hold: float = 0.0
var _released: bool = false
var _emblem: PowerEmblem
var _face: TextureRect
var _texts: VBoxContainer
var _top: Label
var _title: Label
var _note: Label


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	visible = false


func _ready() -> void:
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size = Vector2(216, 216)
	add_child(_face)
	_texts = VBoxContainer.new()
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_texts.add_theme_constant_override("separation", -4)
	add_child(_texts)
	_top = UiKit.label("", UiKit.H2)
	_title = UiKit.label("", UiKit.DISPLAY)
	_title.add_theme_font_override("font", UiKit.font(800))
	_title.add_theme_constant_override("outline_size", 14)
	_note = UiKit.text("", UiKit.H3, 560)
	for l: Label in [_top, _title, _note]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_texts.add_child(l)


## O seu poder encheu. No fim, o escudo voa até `to`, o botão dele.
func open_ready(id: String, to: Vector2) -> void:
	var how: String = "Na sua vez, toque no botão do poder" if DisplayServer.is_touchscreen_available() else "Na sua vez, clique no botão do poder ou aperte Q"
	_open({"id": id, "used": false, "top": "SEU PODER ESTÁ PRONTO!", "title": CardLibrary.get_card(id).title, "note": how, "face": null, "play": {}, "to": to})


## Alguém usou um poder. `top` diz quem e em quem; `note`, o que aconteceu.
func open_used(play: Dictionary, top: String, note: String, face: Texture2D) -> void:
	_open({"id": play["id"], "used": true, "top": top, "title": CardLibrary.get_card(play["id"]).title, "note": note, "face": face, "play": play, "to": Vector2.INF})


func _open(what: Dictionary, again: bool = false) -> void:
	_now = what
	_time = 0.0
	_hold = HOLD_USED if what["used"] else HOLD_READY
	_released = false
	var look: Array[Color] = PowerEmblem.colors(what["id"])
	if _emblem != null:
		_emblem.queue_free()
	_emblem = PowerEmblem.new(210.0 if what["used"] else 170.0, what["id"])
	_emblem.lit = true
	add_child(_emblem)
	_top.text = String(what["top"]).to_upper()
	_top.add_theme_color_override("font_color", UiKit.YELLOW)
	_title.text = String(what["title"]).to_upper()
	_title.add_theme_color_override("font_color", look[0].lerp(Color.WHITE, 0.75))
	_title.add_theme_color_override("font_outline_color", look[1].darkened(0.75))
	_note.text = what["note"]
	_face.texture = what["face"]
	_face.visible = what["face"] != null
	_texts.reset_size()
	visible = true
	_place()
	if not again:
		started.emit(what["used"])


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _time >= ENTER + _hold:
		_release()
	if _time >= ENTER + _hold + LEAVE:
		if not _now["used"]:
			landed.emit()
		_close()
		finished.emit()
		return
	_place()


func _release() -> void:
	if _released:
		return
	_released = true
	if _now["used"]:
		released.emit(_now["play"])


## Quanto a faixa está aberta, de 0 a 1.
func _opened() -> float:
	var enter: float = clampf(_time / ENTER, 0.0, 1.0)
	var leave: float = clampf((_time - ENTER - _hold) / (LEAVE * 0.7), 0.0, 1.0)
	return ease(enter, 0.35) * (1.0 - leave * leave)


func _middle() -> float:
	return size.y * (0.36 if _now["used"] else 0.33)


func _place() -> void:
	var open: float = _opened()
	var y: float = _middle()
	var enter: float = ease(clampf(_time / ENTER, 0.0, 1.0), 0.3)
	var drift: float = _time * 9.0 # nunca fica parada
	var half: float = _emblem.size.x * 0.5
	# O grupo (escudo + textos + rosto) fica no meio da tela
	var wide: float = half * 2.0 + 44.0 + _texts.size.x + (24.0 + _face.size.x if _face.visible else 0.0)
	var left: float = maxf((size.x - wide) * 0.5, 20.0)
	var home := Vector2(left + half - (1.0 - enter) * 500.0 + drift, y)
	var leave: float = clampf((_time - ENTER - _hold) / LEAVE, 0.0, 1.0)
	var punch: float = 1.0 + 0.5 * maxf(0.0, 1.0 - absf(_time - ENTER) / 0.12)
	if not _now["used"] and leave > 0.0:
		var k: float = leave * leave
		_emblem.position = home.lerp(_now["to"], k) - Vector2(half, half)
		_emblem.scale = Vector2.ONE * lerpf(1.0, PowerMeter.EMBLEM / _emblem.size.x, k)
	else:
		_emblem.position = home - Vector2(half, half)
		_emblem.scale = Vector2.ONE * punch * (1.0 + leave * 0.6)
		_emblem.modulate.a = 1.0 - leave
	_texts.position = Vector2(left + half * 2.0 + 44.0 + (1.0 - enter) * 700.0 - drift, y - _texts.size.y * 0.5)
	_texts.modulate.a = open
	# Rosto apoiado na borda de baixo da faixa
	_face.position.x = _texts.position.x + _texts.size.x + 24.0
	var edge: float = y + HALF_USED + LEAN * (1.0 - 2.0 * (_face.position.x + _face.size.x * 0.5) / size.x)
	_face.position.y = edge - _face.size.y + 3.0
	_face.modulate.a = open
	queue_redraw()


func _draw() -> void:
	if _now.is_empty():
		return
	var open: float = _opened()
	var look: Array[Color] = PowerEmblem.colors(_now["id"])
	var y: float = _middle()
	var half: float = (HALF_USED if _now["used"] else HALF_READY) * open
	if _now["used"]:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.0, 0.05, 0.45 * open))
	var lean: float = LEAN
	var w: float = size.x
	var dark: Color = look[1].darkened(0.7)
	var warm: Color = look[1].darkened(0.3)
	draw_polygon(PackedVector2Array([Vector2(0, y - half + lean), Vector2(w, y - half - lean), Vector2(w, y + half - lean), Vector2(0, y + half + lean)]),
		PackedColorArray([Color(warm, 0.96), Color(dark, 0.96), Color(dark, 0.96), Color(warm, 0.96)]))
	# Riscos de velocidade atravessando a faixa
	for i: int in LINES:
		var k: float = fposmod(i * 0.618, 1.0)
		var long: float = 120.0 + 260.0 * fposmod(i * 0.377, 1.0)
		var x: float = fposmod(k * 2000.0 - _time * (900.0 + 900.0 * fposmod(i * 0.731, 1.0)), w + long * 2.0) - long
		var line_y: float = y + (fposmod(i * 0.283, 1.0) * 2.0 - 1.0) * (half - 12.0) + lean * (1.0 - 2.0 * x / w)
		var slope := Vector2(long, -lean * 2.0 * long / w)
		draw_polyline_colors(PackedVector2Array([Vector2(x, line_y), Vector2(x, line_y) + slope]), PackedColorArray([Color(look[0], 0.38 * open), Color(look[0], 0.0)]), 3.0)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(0, y + half * side + lean), Vector2(w, y + half * side - lean), look[0], 6.0 * open, true)
	# Clarão da batida, quando o escudo chega
	var flash: float = maxf(0.0, 1.0 - absf(_time - ENTER) / 0.13)
	if flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(look[0].lightened(0.5), 0.28 * flash))


## Outra coisa precisa da tela. Devolve a cena, se ainda não deu tempo de ler, para mostrar depois.
func interrupt() -> Dictionary:
	if not visible:
		return {}
	var unread: Dictionary = _now if _time < MIN_SEEN else {}
	if unread.is_empty():
		_release()
	_close()
	return unread


## Mostra de novo o que `interrupt` devolveu.
func reopen(what: Dictionary) -> void:
	_open(what, true)


## Você já vai tacar: sai da frente.
func hurry() -> void:
	if visible:
		_time = maxf(_time, ENTER + _hold)


func _close() -> void:
	visible = false
