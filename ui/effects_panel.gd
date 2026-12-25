class_name EffectsPanel
extends Control
## Os efeitos ativos, no canto de cima à esquerda: o desenho, o nome, em quem está e quantas tacadas
## faltam. Vermelho atrapalha você, verde ajuda, roxo vale para a mesa toda e cinza está em outra
## pessoa. Passar o mouse (ou tocar) abre um balão ao lado com o que ele faz.
## Se não couber tudo, os últimos viram só o desenho, e o balão continua valendo.
## Só observa o mouse e o dedo: arrastar por cima continua mirando.

const TOP: float = 138.0
const LEFT: float = 24.0
const CHIP := Vector2(236, 52)
const TILE: float = 46.0
const GAP: float = 6.0
const TILES_IN_ROW: int = 4
const DELAY: float = 0.12
const STILL: float = 14.0 ## o dedo que andou mais do que isto estava mirando

var ball: Vector2 = Vector2.INF ## onde está a branca, para o balão não ficar em cima dela
var room: float = 292.0 ## altura livre até o que vem embaixo

var _list: Array[Dictionary] = []
var _items: Array[Control] = []
var _had: Array[String] = []
var _balloon: _Balloon
var _open: String = "" # aberto pelo toque
var _over: String = ""
var _over_time: float = 0.0
var _touch: bool = false
var _pressed_at: Vector2 = Vector2.INF
var _mouse: Vector2 = Vector2.INF


static func color(kind: int) -> Color:
	return [UiKit.ERROR, UiKit.SUCCESS, UiKit.PURPLE, UiKit.MUTED][kind]


func _init() -> void:
	position = Vector2(LEFT, TOP)
	size = Vector2(CHIP.x, 0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_balloon = _Balloon.new()
	add_child(_balloon)


## Onde cada efeito está na tela.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in _items:
		out.append(Rect2(c.global_position, c.size))
	return out


## `list` vem de EffectInfo.list. `free` é a altura livre para baixo.
func set_effects(list: Array[Dictionary], free: float = room) -> void:
	if list == _list and is_equal_approx(free, room):
		return
	_list = list
	room = free
	for c: Control in _items:
		c.queue_free()
	_items.clear()
	var full: int = list.size()
	if full * (CHIP.y + GAP) - GAP > room:
		full = 0
		while full < list.size() and (full + 1) * (CHIP.y + GAP) + _tiles_height(list.size() - full - 1) <= room:
			full += 1
	var keys: Array[String] = []
	for i: int in list.size():
		var e: Dictionary = list[i]
		var item: Control = _chip(e) if i < full else _tile(e)
		var n: int = i - full
		item.position = Vector2(0, i * (CHIP.y + GAP)) if n < 0 else Vector2(n % TILES_IN_ROW * (TILE + GAP), full * (CHIP.y + GAP) + n / TILES_IN_ROW * (TILE + GAP))
		add_child(item)
		move_child(_balloon, -1)
		_items.append(item)
		var key: String = _key(i)
		keys.append(key)
		if not key in _had: # efeito novo: dá um pulo
			item.scale = Vector2.ONE * 0.3
			item.pivot_offset = Vector2(0, item.size.y * 0.5)
			item.create_tween().tween_property(item, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_had = keys
	if not _open in keys:
		_open = ""


static func _tiles_height(count: int) -> float:
	return ceilf(count / float(TILES_IN_ROW)) * (TILE + GAP)


func _key(i: int) -> String:
	return "%s|%s" % [_list[i]["id"], _list[i]["line"]]


# --- desenho ----------------------------------------------------------------------------

static func _box(kind: int, radius: int) -> StyleBoxFlat:
	var c: Color = color(kind)
	var sb := UiKit.flat(Color(UiKit.PANEL_DARK.lerp(c.darkened(0.55), 0.0 if kind == EffectInfo.Kind.OTHER else 0.42), 0.95), radius)
	sb.border_color = Color(c, 0.45 if kind == EffectInfo.Kind.OTHER else 0.95)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 4
	return sb


static func _panel(box: StyleBox, area: Vector2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", box)
	p.size = area
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func _art(id: String, side: float, at: Vector2) -> Control:
	var a: Control = CardView.art_view(id, side)
	a.size = Vector2(side, side)
	a.position = at
	return a


static func _label(content: String, font_size: int, tint: Color, area: Rect2, center: bool = false) -> Label:
	var l := UiKit.label(content, font_size, tint)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = area.position
	l.size = area.size
	return l


func _chip(e: Dictionary) -> Control:
	var kind: int = e["kind"]
	var p := _panel(_box(kind, 14), CHIP)
	p.add_child(_art(e["id"], 42, Vector2(6, 5)))
	var c: Color = color(kind)
	p.add_child(_label(CardLibrary.get_card(e["id"]).title, UiKit.SMALL, UiKit.TEXT, Rect2(54, 4, 124, 24)))
	p.add_child(_label(e["line"], UiKit.CAPTION, c.lerp(Color.WHITE, 0.45), Rect2(54, 25, 124, 21)))
	var plate := _panel(UiKit.flat(Color(0, 0, 0, 0.32), 9), Vector2(48, 40))
	plate.position = Vector2(CHIP.x - 54, 6)
	p.add_child(plate)
	var count: int = e["count"]
	if e.has("plate"):
		var big: bool = String(e["plate"][0]).is_valid_int()
		plate.add_child(_label(e["plate"][0], UiKit.H3 if big else UiKit.CAPTION, UiKit.TEXT, Rect2(0, 2 if big else 4, 48, 22 if big else 16), true))
		plate.add_child(_label(e["plate"][1], UiKit.CAPTION, UiKit.SOFT if big else UiKit.TEXT, Rect2(0, 22 if big else 20, 48, 16), true))
		return p
	plate.add_child(_label("até" if count < 0 else str(count), UiKit.CAPTION if count < 0 else UiKit.H3, UiKit.TEXT, Rect2(0, 2 if count >= 0 else 5, 48, 22 if count >= 0 else 16), true))
	plate.add_child(_label("usar" if count < 0 else "tacada" if count == 1 else "tacadas", UiKit.CAPTION, UiKit.TEXT if count < 0 else UiKit.SOFT, Rect2(0, 20 if count < 0 else 22, 48, 16), true))
	return p


func _tile(e: Dictionary) -> Control:
	var p := _panel(_box(e["kind"], 12), Vector2(TILE, TILE))
	p.add_child(_art(e["id"], TILE - 8, Vector2(4, 4)))
	return p


# --- balão ------------------------------------------------------------------------------

## Nada por cima (janela, menu) tapando o painel?
func _clear_above() -> bool:
	var over: Control = get_viewport().gui_get_hovered_control()
	return over == null or over is TablePicker or over is CuePlacer


func _at(p: Vector2) -> String:
	if _clear_above():
		for i: int in _items.size():
			if Rect2(_items[i].position, _items[i].size).grow(GAP * 0.5).has_point(p):
				return _key(i)
	return ""


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or not is_visible_in_tree():
		return
	_touch = event.device == InputEvent.DEVICE_ID_EMULATION
	_mouse = (make_input_local(event) as InputEventMouse).position
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT or not _touch:
		return
	if mb.pressed:
		_pressed_at = _mouse
	else:
		var key: String = _at(_mouse) if _mouse.distance_to(_pressed_at) < STILL else ""
		_open = "" if key == _open else key


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_open = ""
		return
	var key: String = _open
	if not _touch and UiKit.has_mouse():
		_open = ""
		key = _at(_mouse)
	_over_time = _over_time + delta if key != "" and (key == _over or _balloon.visible) else 0.0
	_over = key
	var i: int = _had.find(key) if key != "" else -1
	if i >= 0 and (_over_time > DELAY or _open != ""):
		_balloon.show_effect(_list[i], Rect2(_items[i].position, _items[i].size), get_global_transform().affine_inverse() * ball)
		_balloon.modulate.a = move_toward(_balloon.modulate.a, 1.0, delta * 9.0)
	else:
		_balloon.modulate.a = move_toward(_balloon.modulate.a, 0.0, delta * 9.0)
	_balloon.visible = _balloon.modulate.a > 0.0


## No estilo do balão das cartas e do poder, com a ponta virada para o efeito.
class _Balloon:
	extends Control

	const WIDTH: float = 300.0
	const TAIL: float = 13.0

	var _panel: PanelContainer
	var _box: StyleBoxFlat
	var _title: Label
	var _about: Label
	var _when: Label
	var _who: Label
	var _shown: Dictionary = {}
	var _tip: Vector2 = Vector2.ZERO
	var _side: bool = true # ao lado do efeito; senão, embaixo dele

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 30
		modulate.a = 0.0
		visible = false
		_panel = UiKit.panel(CardBalloon.BACK, 14, 14)
		_panel.custom_minimum_size.x = WIDTH
		_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box = _panel.get_theme_stylebox("panel") as StyleBoxFlat
		_box.shadow_color = Color(0, 0, 0, 0.4)
		_box.shadow_size = 8
		add_child(_panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(box)
		_title = UiKit.label("", UiKit.H3, UiKit.YELLOW)
		_about = UiKit.text("", UiKit.BODY, WIDTH - 28.0)
		_when = UiKit.text("", UiKit.SMALL, WIDTH - 28.0, UiKit.WARNING)
		_who = UiKit.text("", UiKit.SMALL, WIDTH - 28.0, UiKit.MUTED)
		for l: Label in [_title, _about, _when, _who]:
			box.add_child(l)

	## `item`: onde está o efeito; `cue`: onde está a branca (nas medidas do painel).
	func show_effect(e: Dictionary, item: Rect2, cue: Vector2) -> void:
		if e != _shown:
			_shown = e
			_title.text = CardLibrary.get_card(e["id"]).title
			_about.text = e["about"]
			_when.text = e["when"]
			_who.text = e["who"]
			_who.visible = e["who"] != ""
			_box.border_color = EffectsPanel.color(e["kind"])
		_panel.reset_size()
		var beside := Vector2(item.end.x + TAIL, item.get_center().y - 34.0)
		if modulate.a == 0.0: # escolhe o lado uma vez: não fica pulando com a câmera andando
			_side = not Rect2(beside, _panel.size).grow(18.0).has_point(cue)
		_panel.position = beside if _side else Vector2(item.position.x, item.end.y + TAIL)
		_tip = Vector2(item.end.x, item.get_center().y) if _side else Vector2(item.position.x + 28.0, item.end.y)
		queue_redraw()

	func _draw() -> void:
		var out := Vector2(TAIL + 3.0, 0) if _side else Vector2(0, TAIL + 3.0)
		var wide := Vector2(0, 12) if _side else Vector2(12, 0)
		draw_colored_polygon(PackedVector2Array([_tip, _tip + out + wide, _tip + out - wide]), _box.border_color)
