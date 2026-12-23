class_name HandView
extends Control
## A mão de cartas durante a partida, em leque embaixo no centro. Só mostra e emite
## sinais; não conhece as regras.
##
##  - Mouse: passar por cima levanta a carta, abre espaço entre as vizinhas e mostra o
##    balão com a explicação. Tirou o mouse, o balão some. Um clique joga a carta.
##  - Toque: o primeiro toque levanta a carta e mostra o balão (dá para deslizar o dedo
##    pelas cartas); outro toque nela joga. Tocar fora fecha.
##  - Teclado: 1 a 5 funcionam como o toque; C esconde ou mostra a mão.
##
## Também cuida do giz, dos efeitos ativos, do tempo para reagir e do anúncio "Fulano usou...".

signal play_requested(index: int)
## O anúncio de cartas saiu da tela.
signal announced

const CARD_W: float = 124.0 # tamanho de verdade da carta; na mão ela aparece menor
const CARD_H: float = CARD_W * 1.3
const REST: float = 0.76
const RAISED: float = 1.14
const STEP: float = CARD_W * REST + 7.0
const PUSH: float = 30.0 # quanto as vizinhas se afastam da carta levantada
const SIDE_GAP: float = 38.0 # folga para as vizinhas não passarem por cima do giz
const LOW: float = 52.0 # quanto a mão desce quando não há nada para jogar
const FOLLOW: float = 15.0 # velocidade com que as cartas vão para o lugar

var _cards_root: Control
var _zone: _Zone
var _chalk: ChalkTray
var _balloon: CardBalloon
var _handle: Button
var _hint: PanelContainer
var _hint_label: Label
var _react: _ReactBar
var _effects: VBoxContainer
var _banner: Control
var _banner_tween: Tween
var _views: Array[CardView] = []
var _ids: Array[String] = []
var _taken: Array[String] = [] # roubadas: saem na mão do ladrão, e não voando para a mesa
var _had: Array[String] = [] # etiquetas de efeito que já estavam na tela
var _reasons: Array[String] = []
var _hover: int = -1 # carta levantada agora
var _selected: int = -1 # escolhida por toque ou teclado
var _touch: bool = false
var _press: int = -1
var _tap_plays: bool = false
var _free_drag: bool = false # arraste que começou fora das cartas (a mira): não é com a mão
var _open: bool = true
var _shown: bool = true
var _low: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_hint = UiKit.panel(UiKit.PANEL_DARK, 14, 7)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_top = -CARD_H * REST - 24.0
	_hint.offset_bottom = _hint.offset_top
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint)
	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 8)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.add_child(hint_row)
	var hint_icon := TextureRect.new()
	hint_icon.texture = preload("res://assets/ui/cards.svg")
	hint_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hint_icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	hint_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_icon.custom_minimum_size = Vector2(20, 20)
	hint_row.add_child(hint_icon)
	_hint_label = UiKit.label("", 15)
	hint_row.add_child(_hint_label)

	_react = _ReactBar.new()
	add_child(_react)
	_chalk = ChalkTray.new()
	add_child(_chalk)

	_handle = UiKit.paint(UiKit.button("", toggle_open, Vector2(126, 48)), UiKit.PANEL_LIGHT)
	_handle.focus_mode = Control.FOCUS_NONE
	_handle.add_theme_constant_override("icon_max_width", 26)
	_handle.add_theme_font_size_override("font_size", 16)
	_handle.tooltip_text = "Esconder ou mostrar as cartas (C)"
	for s: String in ["normal", "hover", "pressed"]:
		var sb := _handle.get_theme_stylebox(s) as StyleBoxFlat
		sb.content_margin_left = 8
		sb.content_margin_right = 10
	add_child(_handle)

	_cards_root = Control.new()
	_cards_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_root)
	_zone = _Zone.new(self)
	add_child(_zone)
	_balloon = CardBalloon.new()
	_balloon.z_index = 30
	add_child(_balloon)

	_effects = VBoxContainer.new()
	_effects.position = Vector2(24, 128)
	_effects.add_theme_constant_override("separation", 6)
	_effects.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_effects)
	resized.connect(_layout)
	_layout()


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _shown or get_tree().paused or not event.is_pressed() or event.is_echo():
		return
	var key: int = (event as InputEventKey).keycode
	if key >= KEY_1 and key <= KEY_5 and key - KEY_1 < _views.size():
		if not _open:
			set_open(true)
		_tap(key - KEY_1)
		get_viewport().set_input_as_handled()
	elif key == KEY_C:
		toggle_open()
		get_viewport().set_input_as_handled()


## Só observa: sabe se é toque ou mouse, onde o arraste começou e fecha o balão ao tocar fora.
func _input(event: InputEvent) -> void:
	if not (event is InputEventMouse) or not is_visible_in_tree():
		return
	_touch = event.device == InputEvent.DEVICE_ID_EMULATION
	if event is InputEventMouseMotion and not _touch and (event as InputEventMouseMotion).relative != Vector2.ZERO:
		_selected = -1
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if mb.pressed:
		_free_drag = hit((make_input_local(mb) as InputEventMouseButton).position) < 0
		if _free_drag:
			_selected = -1
	else:
		set_deferred("_free_drag", false)


# --- a mão ------------------------------------------------------------------------

## Mostra a mão. `reasons[i]` diz por que a carta não pode ser usada ("" = pode).
func set_hand(ids: Array[String], chalk: int, max_chalk: int, reasons: Array[String]) -> void:
	_reasons = reasons.duplicate()
	_chalk.set_value(chalk, max_chalk)
	if ids != _ids:
		_match_views(ids)
	_layout()


## Aproveita as cartas que continuam na mão, para elas deslizarem até o lugar novo.
func _match_views(ids: Array[String]) -> void:
	var old: Array[CardView] = _views.duplicate()
	var now: Array[CardView] = []
	var arriving: int = 0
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
			view.add_theme_stylebox_override("normal", view.get_theme_stylebox("hover"))
			view.pivot_offset = Vector2(CARD_W * 0.5, CARD_H)
			view.position = Vector2(480 + arriving * 90, -40) - view.pivot_offset # entra voando da direita
			view.scale = Vector2.ONE * 0.5
			arriving += 1
		now.append(view)
	for v: CardView in old:
		if v.card.id in _taken:
			v.queue_free()
		elif old.size() == 1:
			_fly_away(v)
		else:
			v.queue_free()
	_taken.clear()
	_views = now
	_ids = ids.duplicate()
	_selected = -1
	_hover = -1
	_press = -1


func ids() -> Array[String]:
	return _ids


## Onde está a carta que vão roubar. Ela some da mão sem voar para a mesa.
func take(id: String) -> Vector2:
	var i: int = _ids.find(id)
	if i < 0 or not _shown or not _open:
		return Vector2(size.x * 0.5, size.y - 70.0)
	_taken.append(id)
	return Vector2(size.x * 0.5 + (i - (_ids.size() - 1) * 0.5) * STEP, size.y - 70.0)


## Carta que saiu da mão: sobe, cresce e some.
func _fly_away(v: CardView) -> void:
	v.z_index = 20
	v.modulate = Color.WHITE
	var tw := v.create_tween().set_parallel()
	tw.tween_property(v, "position", Vector2(-v.pivot_offset.x, -470.0), 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(v, "scale", Vector2.ONE * 1.25, 0.42).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(v, "rotation", 0.0, 0.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.25).set_delay(0.3)
	tw.chain().tween_callback(v.queue_free)


func set_open(v: bool) -> void:
	_open = v
	_selected = -1
	_layout()


func toggle_open() -> void:
	set_open(not _open)


## Coisas em volta da mão: giz à esquerda, "Esconder" à direita.
func _layout() -> void:
	var half: float = _views.size() * STEP * 0.5
	_chalk.visible = _shown and _open
	_chalk.position = Vector2(size.x * 0.5 - half - _chalk.size.x - SIDE_GAP, size.y - _chalk.size.y - 12.0)
	_react.position = Vector2((size.x - _react.size.x) * 0.5, size.y - CARD_H * REST - 78.0)
	_handle.visible = _shown and not _views.is_empty()
	_handle.text = "Esconder" if _open else "Mostrar cartas (%d)" % _views.size()
	_handle.icon = GameIcon.texture("down" if _open else "up")
	_handle.reset_size()
	_handle.position = Vector2(size.x * 0.5 + (half + SIDE_GAP if _open else -_handle.size.x * 0.5), size.y - _handle.size.y - 12.0)
	_hint_label.text = "Mão cheia: encaçape uma bola sua, sem falta, e ganhe giz" if _views.size() >= CardSystem.MAX_HAND else "Encaçape uma bola sua, sem falta, e ganhe 1 carta e 1 giz"


## Carta embaixo do ponto (coordenadas desta tela), ou -1. Usa o lugar de repouso das
## cartas, que não muda: assim a carta não foge do mouse enquanto as outras se mexem.
func hit(p: Vector2) -> int:
	if not _shown or not _open or _views.is_empty():
		return -1
	var i: int = floori((p.x - size.x * 0.5) / STEP + _views.size() * 0.5)
	if i < 0 or i >= _views.size():
		return -1
	var top: float = CARD_H * RAISED + 14.0 if i == _hover else CARD_H * REST - _low
	return i if p.y >= size.y - top and p.y <= size.y else -1


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var over: int = -1
	if not _touch and not _free_drag:
		over = hit(get_local_mouse_position())
	_hover = over if over >= 0 else _selected
	if _hover >= _views.size() or not _shown or not _open:
		_hover = -1
	var playable: bool = _reasons.has("")
	var k: float = 1.0 - exp(-delta * FOLLOW)
	_low = lerpf(_low, 0.0 if playable or _hover >= 0 else LOW, k)
	var middle: float = (_views.size() - 1) * 0.5
	for i: int in _views.size():
		var v: CardView = _views[i]
		var mid: float = i - middle
		var at := Vector2(mid * STEP, mid * mid * 1.6 - 5.0 + _low)
		var zoom: float = REST
		var tilt: float = deg_to_rad(mid * 2.0)
		var tone := Color.WHITE if _reasons[i] == "" else Color(0.5, 0.48, 0.58)
		if i == _hover:
			at.y = -8.0
			zoom = RAISED
			tilt = 0.0
			if _reasons[i] != "":
				tone = Color(0.8, 0.78, 0.85)
		elif _hover >= 0:
			at.x += PUSH / float(i - _hover)
		if not _shown or not _open:
			at.y = CARD_H + 30.0
		v.position = v.position.lerp(at - v.pivot_offset, k)
		v.scale = v.scale.lerp(Vector2.ONE * zoom, k)
		v.rotation = lerp_angle(v.rotation, tilt, k)
		v.modulate = v.modulate.lerp(tone, k)
		v.z_index = 10 if i == _hover else i
	_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 and _reasons[_hover] == "" else Control.CURSOR_ARROW
	_chalk.preview = _views[_hover].card.cost if _hover >= 0 else 0
	_hint.visible = _shown and _open and _hover < 0 and not _react.visible and playable and (_views.size() < 3 or _views.size() >= CardSystem.MAX_HAND)
	if _hover >= 0:
		_balloon.show_card(_views[_hover].card, _reasons[_hover], over < 0)
		_balloon.follow(Vector2(size.x * 0.5 + (_hover - middle) * STEP, size.y - 20.0 - CARD_H * RAISED), size.x, k)
	_balloon.fade(_hover >= 0, delta)


## Está vendo uma carta agora? (o bot espera um pouco mais)
func is_busy() -> bool:
	return _hover >= 0


## Toque ou tecla: a primeira vez mostra, a segunda joga.
func _tap(i: int) -> void:
	if _selected == i:
		_try_play(i)
	else:
		_selected = i


func _try_play(i: int) -> void:
	if i < 0 or i >= _views.size():
		return
	if _reasons[i] != "":
		_balloon.shake()
		return
	play_requested.emit(i)


func _zone_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var i: int = hit((event as InputEventMouseButton).position)
		if event.is_pressed():
			_press = i
			_tap_plays = not _touch or _selected == i
			if _touch:
				_selected = i
		else:
			if i >= 0 and i == _press and _tap_plays:
				_try_play(i)
			_press = -1
		_zone.accept_event()
	elif event is InputEventMouseMotion and _touch and _press >= 0:
		# Dedo deslizando pelas cartas: vai mostrando uma por uma, sem jogar
		var j: int = hit((event as InputEventMouseMotion).position)
		if j >= 0 and j != _press:
			_selected = j
			_press = j
			_tap_plays = false


## Some com a mão (fim da partida), mas mantém os efeitos ativos à vista.
func set_hand_visible(v: bool) -> void:
	_shown = v
	_selected = -1
	if not v:
		set_react(-1.0)
	_layout()


## Tempo que falta para reagir à vez do inimigo, de 1 a 0 (negativo = esconde).
func set_react(left: float) -> void:
	_react.visible = left >= 0.0 and _shown and _open
	_react.left = left
	_react.queue_redraw()


# --- efeitos ativos e anúncios --------------------------------------------------------

## Onde as etiquetas dos efeitos estão na tela.
func effect_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for c: Control in _effects.get_children():
		out.append(c.get_global_rect())
	return out


## `list`: [{"id", "who", "bad"}], uma etiqueta para cada efeito ativo. `bad`: está atrapalhando
## você, e a etiqueta fica vermelha.
func set_effects(list: Array[Dictionary]) -> void:
	UiKit.clear(_effects)
	var had: Array[String] = _had.duplicate()
	_had.clear()
	for e: Dictionary in list:
		var c: CardData = CardLibrary.get_card(e["id"])
		var bad: bool = e.get("bad", false)
		var p := UiKit.panel(Color("5a1a24f0") if bad else UiKit.PANEL_DARK, 12, 6)
		var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
		sb.border_color = CardView.type_color(c)
		sb.set_border_width_all(0)
		sb.border_width_left = 6
		sb.content_margin_left = 12
		sb.content_margin_right = 14
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 10)
		p.add_child(row)
		row.add_child(CardView.art_view(c.id, 38))
		var texts := VBoxContainer.new()
		texts.alignment = BoxContainer.ALIGNMENT_CENTER
		texts.add_theme_constant_override("separation", -3)
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(texts)
		texts.add_child(UiKit.label(c.title, 16))
		texts.add_child(UiKit.label("em %s" % e["who"], 15 if bad else 13, UiKit.TEXT if bad else UiKit.MUTED))
		_effects.add_child(p)
		var key: String = "%s|%s" % [e["id"], e["who"]]
		_had.append(key)
		if not key in had: # efeito novo: a etiqueta dá um pulo
			p.scale = Vector2.ONE * 0.3
			p.pivot_offset = Vector2(0, 26)
			p.create_tween().tween_property(p, "scale", Vector2.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)


## Anúncio grande de cartas, com um título ("Fulano usou", "Você ganhou").
## `chalk` é o giz ganho no lugar das cartas que não couberam. Pode chamar de novo antes de acabar.
func announce(headline: String, card_ids: Array[String], chalk: int = 0) -> void:
	if card_ids.is_empty() and chalk <= 0:
		return
	clear_banner()
	_banner = Control.new()
	_banner.set_anchors_preset(Control.PRESET_CENTER)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	_banner.add_child(box)
	var title_box := UiKit.panel(UiKit.PANEL_DARK, 14, 8)
	title_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(UiKit.label(headline, 26, UiKit.YELLOW))
	box.add_child(title_box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	for id: String in card_ids:
		var v := CardView.new(id, 150)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.focus_mode = Control.FOCUS_NONE
		row.add_child(v)
	if chalk > 0:
		var gift := UiKit.panel(UiKit.PANEL_DARK, 14, 12)
		gift.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gift.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stack := VBoxContainer.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gift.add_child(stack)
		var cube := ChalkIcon.new(84.0, "+%d" % chalk)
		cube.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		stack.add_child(cube)
		stack.add_child(UiKit.label("Mão cheia: giz no lugar da carta", 18))
		row.add_child(gift)
	box.reset_size()
	box.position = -box.size * 0.5 + Vector2(0, -12) # entre as mensagens do topo e a mão
	_banner.scale = Vector2.ONE * 0.4
	_banner.modulate.a = 0.0
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "scale", Vector2.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_banner_tween.parallel().tween_property(_banner, "modulate:a", 1.0, 0.15)
	_banner_tween.tween_interval(1.5 + 0.5 * maxi(card_ids.size() - 1, 0))
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.3)
	_banner_tween.tween_callback(func() -> void:
		clear_banner()
		announced.emit())


func is_announcing() -> bool:
	return _banner != null


func clear_banner() -> void:
	if _banner_tween:
		_banner_tween.kill()
		_banner_tween = null
	if _banner:
		_banner.queue_free()
		_banner = null


## Área de clique das cartas. Só existe onde há carta: o resto da tela continua sendo da mira.
class _Zone extends Control:
	var _hand: HandView

	func _init(hand: HandView) -> void:
		_hand = hand
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _has_point(p: Vector2) -> bool:
		return not _hand._free_drag and _hand.hit(p) >= 0

	func _gui_input(event: InputEvent) -> void:
		_hand._zone_input(event)


## "Dá tempo de atrapalhar!" com a barra do tempo que falta.
class _ReactBar extends Control:
	var left: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(300, 48)
		visible = false

	func _draw() -> void:
		var sb := UiKit.flat(UiKit.PANEL_DARK, 14)
		sb.border_color = Color(CardView.ATTACK.lightened(0.2), 0.8)
		sb.set_border_width_all(2)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var text: String = "Dá tempo de atrapalhar!"
		var font: Font = UiKit.font(700)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_string(font, Vector2((size.x - w) * 0.5, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, UiKit.TEXT)
		draw_style_box(UiKit.flat(Color(0, 0, 0, 0.45), 4), Rect2(16, 33, size.x - 32, 7))
		if left > 0.02:
			draw_style_box(UiKit.flat(UiKit.ORANGE, 4), Rect2(16, 33, (size.x - 32) * left, 7))
