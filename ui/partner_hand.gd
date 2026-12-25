class_name PartnerHand
extends Control
## No 2 contra 2: as cartas e o giz do seu parceiro, com a cara da sua mão, só que encolhidas em
## leque. Passar o mouse ou tocar abre o leque, e a carta escolhida cresce e mostra no balão o que
## faz (dá para deslizar o dedo por elas). É só para olhar. No mapa da história, mostra o seu deck.

const CARD_W: float = 124.0 # tamanho de verdade da carta, como na HandView
const CARD_H: float = CARD_W * 1.3
const REST: float = 0.42
const RAISED: float = 0.8
const STEP_FOLDED: float = 38.0
const STEP_OPEN: float = 48.0
const PUSH: float = 14.0 # quanto as vizinhas se afastam da carta levantada
const PAD: float = 12.0
const HEAD: float = 32.0 # altura do título
const HEIGHT: float = 108.0 # cabe entre os efeitos ativos e a barra do poder
const TITLE_W: float = 186.0
const FOLLOW: float = 15.0
const BALLOON_W: float = 262.0 # estreito, para não chegar na linha da mira

var _title: Label
var _chalk: Label
var _chalk_icon: ChalkIcon
var _empty: Label
var _cards_root: Control
var _balloon: CardBalloon
var _box: StyleBoxFlat
var _views: Array[CardView] = []
var _ids: Array[String] = []
var _own: bool = false
var _note: String = ""
var _spread: float = 0.0 # 0 = encolhidas, 1 = abertas
var _hover: int = -1 # carta levantada agora
var _selected: int = -1 # escolhida pelo toque
var _touch: bool = false
var _mouse: Vector2 = Vector2.INF # na tela
var _pressing: bool = false
var _closes: bool = false # tocou na que já estava aberta


func _init() -> void:
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	offset_left = 24
	offset_top = -188
	offset_bottom = -188
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_box = UiKit.flat(UiKit.PANEL_DARK, 14)
	_box.border_color = UiKit.EDGE
	_box.set_border_width_all(2)
	var head := HBoxContainer.new()
	head.position = Vector2(PAD, 5)
	head.add_theme_constant_override("separation", 6)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(head)
	_title = UiKit.label("", UiKit.BODY, UiKit.YELLOW)
	_title.add_theme_font_override("font", UiKit.font(700))
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_title)
	_chalk_icon = ChalkIcon.new(18)
	_chalk_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_chalk_icon)
	_chalk = UiKit.label("0", UiKit.BODY)
	head.add_child(_chalk)
	_empty = UiKit.label("Sem cartas", UiKit.SMALL, UiKit.SOFT)
	_empty.position = Vector2(PAD, HEAD + 18.0)
	add_child(_empty)
	_cards_root = Control.new()
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_root)
	_balloon = CardBalloon.new()
	_balloon.width = BALLOON_W
	_balloon.z_index = 30
	add_child(_balloon)
	_fit()


## `ids` vazio e `who` vazio = esconde (1 contra 1 ou sem cartas).
func set_partner(who: String, ids: Array[String], chalk: int) -> void:
	visible = who != ""
	if not visible:
		return
	_title.text = "Cartas de %s" % who
	# Nome comprido termina em reticências
	_title.custom_minimum_size.x = minf(ceilf(UiKit.font(700).get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x) + 1.0, TITLE_W)
	_chalk.text = str(chalk)
	_note = "Carta do parceiro: só para olhar"
	_show_cards(ids)


## No mapa da história, no canto de cima à direita: o seu deck.
func set_own(ids: Array[String]) -> void:
	visible = true
	_own = true
	_title.text = "Seu deck"
	_title.custom_minimum_size.x = 80.0
	_chalk.visible = false
	_chalk_icon.visible = false
	_show_cards(ids)


## Aproveita as cartas que continuam na mão, para elas deslizarem até o lugar novo.
func _show_cards(ids: Array[String]) -> void:
	if ids == _ids:
		return
	_ids = ids.duplicate()
	var old: Array[CardView] = _views.duplicate()
	_views.clear()
	for id: String in ids:
		var view: CardView = null
		for v: CardView in old:
			if v.card.id == id:
				view = v
				break
		if view != null:
			old.erase(view)
		else:
			view = CardView.new(id, CARD_W, false)
			view.focus_mode = Control.FOCUS_NONE
			view.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_cards_root.add_child(view)
			# No parceiro a carta cresce para cima; no mapa, para baixo
			view.pivot_offset = Vector2(CARD_W * 0.5, 0.0 if _own else CARD_H)
			view.position = _place(_views.size(), ids.size()) - view.pivot_offset
			view.scale = Vector2.ONE * 0.1
		_views.append(view)
	for v: CardView in old:
		v.queue_free()
	for i: int in _views.size():
		_cards_root.move_child(_views[i], i)
	_empty.visible = ids.is_empty()
	_selected = -1
	_hover = -1


func _step() -> float:
	return lerpf(STEP_FOLDED, STEP_OPEN, _spread)


## Onde a carta descansa: o ponto em que ela gira e cresce.
func _place(i: int, count: int) -> Vector2:
	var mid: float = i - (count - 1) * 0.5
	var y: float = HEAD if _own else HEAD + CARD_H * REST
	return Vector2(PAD + CARD_W * REST * 0.5 + i * _step(), y + mid * mid * 0.8)


## O quadro acompanha o leque.
func _fit() -> void:
	var cards: float = CARD_W * REST + maxi(_views.size() - 1, 0) * _step()
	var title: float = (_title.get_parent() as Control).get_combined_minimum_size().x
	custom_minimum_size = Vector2(maxf(cards, title) + PAD * 2.0, HEIGHT)


## Carta embaixo do ponto (nas medidas do quadro), ou -1. Cada uma vale pela parte que está à vista.
func hit(p: Vector2) -> int:
	if _views.is_empty() or not Rect2(Vector2.ZERO, size).has_point(p) or p.y < HEAD - 6.0:
		return -1
	var i: int = maxi(floori((p.x - PAD) / _step()), 0)
	if i >= _views.size() and p.x > PAD + (_views.size() - 1) * _step() + CARD_W * REST + PAD:
		return -1
	return mini(i, _views.size() - 1)


## Só observa: sabe se é toque ou mouse, e fecha ao tocar fora.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or not is_visible_in_tree():
		return
	_touch = event.device == InputEvent.DEVICE_ID_EMULATION
	_mouse = (event as InputEventMouse).global_position
	if not _touch:
		_selected = -1
	elif event is InputEventMouseButton and event.is_pressed() and hit((make_input_local(event) as InputEventMouse).position) < 0:
		_selected = -1


func _gui_input(event: InputEvent) -> void:
	if not _touch or not (event is InputEventMouse):
		return
	var i: int = hit((event as InputEventMouse).position)
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_pressing = event.is_pressed()
		if _pressing:
			_closes = i == _selected
			_selected = i
		elif _closes:
			_selected = -1
	elif event is InputEventMouseMotion and _pressing and i >= 0 and i != _selected:
		_selected = i # o dedo deslizando mostra uma por uma
		_closes = false
	accept_event()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		_selected = -1
		_hover = -1
	elif _touch:
		_hover = _selected
	else:
		# Com uma janela por cima, o mouse não está no quadro
		var inside: bool = UiKit.has_mouse() and get_viewport().gui_get_hovered_control() == self
		_hover = hit(_mouse - global_position) if inside else -1
	var k: float = 1.0 - exp(-delta * FOLLOW)
	_spread = lerpf(_spread, 1.0 if _hover >= 0 else 0.0, k)
	_fit()
	for i: int in _views.size():
		var v: CardView = _views[i]
		var at: Vector2 = _place(i, _views.size())
		var zoom: float = REST
		var tilt: float = deg_to_rad((i - (_views.size() - 1) * 0.5) * 3.0)
		if i == _hover:
			zoom = RAISED
			tilt = 0.0
			at.x = maxf(at.x, CARD_W * RAISED * 0.5) # não passa da beirada da tela
		elif _hover >= 0:
			at.x += PUSH / float(i - _hover)
		v.position = v.position.lerp(at - v.pivot_offset, k)
		v.scale = v.scale.lerp(Vector2.ONE * zoom, k)
		v.rotation = lerp_angle(v.rotation, tilt, k)
		v.z_index = 1 if i == _hover else 0
	if _hover >= 0:
		_balloon.show_note(_views[_hover].card, _note)
		# Ao lado do leque aberto, para não tapar as outras cartas nem os efeitos ativos
		var half: float = CARD_W * RAISED * 0.5
		var ends: float = PAD + CARD_W * REST * 0.5
		var edge: float = minf(0.0, ends - half) if _own else maxf(size.x, ends + (_views.size() - 1) * STEP_OPEN + half)
		_balloon.beside(Vector2(edge, HEIGHT * 0.5), _own)
	_balloon.fade(_hover >= 0, delta)
	queue_redraw()


func _draw() -> void:
	draw_style_box(_box, Rect2(Vector2.ZERO, size))
