class_name HandView
extends Control
## A mão de cartas durante a partida, em leque embaixo no centro. Só mostra e emite
## sinais; não conhece as regras.
##
##  - Mouse: passar por cima levanta a carta, abre espaço entre as vizinhas e mostra o
##    balão com a explicação. Tirou o mouse, o balão some. Um clique joga a carta.
##  - Toque: o primeiro toque levanta a carta e mostra o balão (dá para deslizar o dedo
##    pelas cartas); outro toque nela joga. Tocar fora fecha.
##  - Teclado: 1 a 5 funcionam como o toque; C esconde ou mostra a mão; X liga e desliga a venda.
##  - "Vender" (só na sua vez): as cartas mostram quanto giz rendem, e a próxima escolhida é vendida.
##
## Também cuida do giz, do tempo para reagir e do anúncio "Fulano usou...".

signal play_requested(index: int)
signal sell_requested(index: int)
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
var _sell: Button
var _hint: PanelContainer
var _hint_label: Label
var _guard: _GuardBadge
var _react: _ReactBar
var _banner: Control
var _banner_tween: Tween
var _views: Array[CardView] = []
var _ids: Array[String] = []
var _taken: Array[String] = [] # roubadas: saem na mão do ladrão, e não voando para a mesa
var _reasons: Array[String] = []
var _sold: Array[String] = [] # vendidas: vão para o giz, e não para a mesa
var _no_sale: Array[String] = [] # por que cada uma não pode ser vendida; vazio = não é hora
var _values: Array[int] = []
var _selling: bool = false
var _hover: int = -1 # carta levantada agora
var _selected: int = -1 # escolhida por toque ou teclado
var _touch: bool = false
var _press: int = -1
var _tap_plays: bool = false
var _free_drag: bool = false # arraste que começou fora das cartas (a mira): não é com a mão
var _open: bool = true
var _shown: bool = true
var _low: float = 0.0
var roof: float = INF ## de baixo da tela até onde a carta levantada segura o mouse; acima é da barra de mira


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
	_hint_label = UiKit.label("", UiKit.BODY)
	hint_row.add_child(_hint_label)

	_react = _ReactBar.new()
	add_child(_react)
	_chalk = ChalkTray.new()
	add_child(_chalk)
	_guard = _GuardBadge.new()
	add_child(_guard)

	_handle = UiKit.paint(UiKit.button("", toggle_open, Vector2(126, 48)), UiKit.GRAY)
	_handle.focus_mode = Control.FOCUS_NONE
	_handle.add_theme_constant_override("icon_max_width", 26)
	_handle.add_theme_font_size_override("font_size", UiKit.BODY)
	UiKit.tip(_handle, "Esconder ou mostrar as cartas (C)")
	for s: String in ["normal", "hover", "pressed"]:
		var sb := _handle.get_theme_stylebox(s) as StyleBoxFlat
		sb.content_margin_left = 8
		sb.content_margin_right = 10
	add_child(_handle)
	_sell = UiKit.button("", _toggle_sell, Vector2(126, 48))
	_sell.focus_mode = Control.FOCUS_NONE
	_sell.add_theme_constant_override("icon_max_width", 24)
	_sell.add_theme_font_size_override("font_size", UiKit.BODY)
	UiKit.tip(_sell, "Trocar uma carta pelo giz que ela custa (X)")
	add_child(_sell)

	_cards_root = Control.new()
	_cards_root.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cards_root)
	_zone = _Zone.new(self)
	add_child(_zone)
	_balloon = CardBalloon.new()
	_balloon.z_index = 30
	add_child(_balloon)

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
	elif key == KEY_X and _sell.visible:
		_toggle_sell()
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
	_stamp_all()
	_layout()


## O que dá para vender agora (vazio = não é hora): por que não ("" = dá) e quanto rende cada carta.
func set_sale(reasons: Array[String], values: Array[int]) -> void:
	_no_sale = reasons.duplicate()
	_values = values.duplicate()
	if _no_sale.is_empty():
		_selling = false
	_stamp_all()
	_layout()


## A carta `id` foi vendida: quando sair da mão, cai no giz.
func sell(id: String) -> void:
	_sold.append(id)
	_selling = false


func _toggle_sell() -> void:
	_selling = not _selling and not _no_sale.is_empty()
	if _selling and not _open:
		_open = true
	_selected = -1
	_stamp_all()
	_layout()


## Por que a carta não serve para o que se está fazendo: jogar ou vender.
func _why(i: int) -> String:
	return _no_sale[i] if _selling and i < _no_sale.size() else _reasons[i]


func _stamp_all() -> void:
	for i: int in _views.size():
		if _selling:
			_stamp(_views[i], "+%d de giz" % _values[i] if i < _values.size() and _why(i) == "" else "", UiKit.BLUE)
		else:
			_stamp(_views[i], "Já protegido" if _reasons[i].begins_with(CardSystem.GUARDED) else "", UiKit.SUCCESS.darkened(0.35))


## A defesa que está protegendo você ("" = nenhuma): o selo fica em cima do giz até ela ser gasta.
func set_guard(id: String, rounds: int) -> void:
	_guard.rounds = rounds
	_guard.set_guard(id)
	_layout()


## Faixa em cima do desenho ("" = tira): "Já protegido" na outra defesa, para ninguém tentar jogar as
## duas, ou quanto a carta rende na venda.
func _stamp(v: CardView, text: String, color: Color) -> void:
	var old: Node = v.get_node_or_null("stamp")
	if (old.get_meta("text") if old != null else "") == text:
		return
	if old != null:
		v.remove_child(old)
		old.queue_free()
	if text == "":
		return
	var p := UiKit.panel(color, 8, 4)
	p.set_meta("text", text)
	p.name = "stamp"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiKit.label(text, UiKit.BODY)
	p.add_child(l)
	v.add_child(p)
	p.reset_size()
	p.position = Vector2((CARD_W - p.size.x) * 0.5, CARD_H * 0.3)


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
			view.pivot_offset = Vector2(CARD_W * 0.5, CARD_H)
			view.position = Vector2(480 + arriving * 90, -40) - view.pivot_offset # entra voando da direita
			view.scale = Vector2.ONE * 0.5
			arriving += 1
		now.append(view)
	for v: CardView in old:
		if v.card.id in _taken:
			v.queue_free()
		elif v.card.id in _sold:
			_drop_in_chalk(v)
		elif old.size() == 1:
			_fly_away(v)
		else:
			v.queue_free()
	_taken.clear()
	_sold.clear()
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


## Carta vendida: encolhe girando até o giz.
func _drop_in_chalk(v: CardView) -> void:
	v.z_index = 20
	v.modulate = Color.WHITE
	var to: Vector2 = _chalk.position + _chalk.size * 0.5 - _cards_root.position
	var tw := v.create_tween()
	tw.tween_property(v, "position:y", v.position.y - 50.0, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(v, "position", to - v.pivot_offset, 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(v, "scale", Vector2.ONE * 0.12, 0.32)
	tw.parallel().tween_property(v, "rotation", -TAU, 0.32)
	tw.tween_callback(v.queue_free)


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
	_guard.visible = _shown and _guard.id != ""
	# Em cima do giz; sem cartas ou com a mão escondida, embaixo, para a barra de mira poder descer
	_guard.position = Vector2(_chalk.position.x, _chalk.position.y - _guard.size.y - 8.0)
	if not _open:
		_guard.position.y = _chalk.position.y
	elif _views.is_empty():
		_guard.position = _chalk.position - Vector2(_guard.size.x + 8.0, 0)
	_react.position = Vector2((size.x - _react.size.x) * 0.5, size.y - CARD_H * REST - 78.0)
	_handle.visible = _shown and not _views.is_empty()
	_handle.text = "Esconder" if _open else "Mostrar cartas (%d)" % _views.size()
	_handle.icon = GameIcon.texture("down" if _open else "up")
	_handle.reset_size()
	_handle.position = Vector2(size.x * 0.5 + (half + SIDE_GAP if _open else -_handle.size.x * 0.5), size.y - _handle.size.y - 12.0)
	_sell.visible = _handle.visible and _open and not _no_sale.is_empty()
	_sell.text = "Cancelar" if _selling else "Vender"
	_sell.icon = null if _selling else GameIcon.texture("sell")
	UiKit.paint(_sell, UiKit.ORANGE if _selling else UiKit.GRAY)
	_sell.position = _handle.position - Vector2(0, _sell.size.y + 8.0)
	_hint_label.text = "Escolha a carta que vira giz" if _selling else "Mão cheia: encaçape uma bola sua, sem falta, e ganhe giz" if _views.size() >= CardSystem.MAX_HAND else "Encaçape uma bola sua, sem falta, e ganhe 1 carta e 1 giz"


## Até que altura, de baixo da tela, a mão ocupa a faixa do meio com `wide` de largura. Não muda com a
## carta levantada pelo mouse, para o que se apoia nela não pular.
func height_in(wide: float) -> float:
	if not _shown:
		return 0.0
	var top: float = 0.0
	if _open and not _views.is_empty():
		top = CARD_H * REST + 14.0
	if _hint_due():
		top = maxf(top, size.y - _hint.position.y)
	for c: Control in [_chalk, _guard, _handle, _sell]:
		if c.visible and c.position.x < (size.x + wide) * 0.5 and c.position.x + c.size.x > (size.x - wide) * 0.5:
			top = maxf(top, size.y - c.position.y)
	return top


func _hint_due() -> bool:
	return _shown and _open and not _react.visible and (_reasons.has("") or _selling) and (_selling or _views.size() < 3 or _views.size() >= CardSystem.MAX_HAND)


## Carta embaixo do ponto (coordenadas desta tela), ou -1. Usa o lugar de repouso das
## cartas, que não muda: assim a carta não foge do mouse enquanto as outras se mexem.
func hit(p: Vector2) -> int:
	if not _shown or not _open or _views.is_empty():
		return -1
	var i: int = floori((p.x - size.x * 0.5) / STEP + _views.size() * 0.5)
	if i < 0 or i >= _views.size():
		return -1
	var top: float = maxf(minf(CARD_H * RAISED + 14.0, roof), CARD_H * REST) if i == _hover else CARD_H * REST - _low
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
	var playable: bool = _reasons.has("") or _selling
	var k: float = 1.0 - exp(-delta * FOLLOW)
	_low = lerpf(_low, 0.0 if playable or _hover >= 0 else LOW, k)
	var middle: float = (_views.size() - 1) * 0.5
	for i: int in _views.size():
		var v: CardView = _views[i]
		var mid: float = i - middle
		var at := Vector2(mid * STEP, mid * mid * 1.6 - 5.0 + _low)
		var zoom: float = REST
		var tilt: float = deg_to_rad(mid * 2.0)
		var tone := Color.WHITE if _why(i) == "" else Color(0.5, 0.48, 0.58)
		if i == _hover:
			at.y = -8.0
			zoom = RAISED
			tilt = 0.0
			if _why(i) != "":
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
	_zone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover >= 0 and _why(_hover) == "" else Control.CURSOR_ARROW
	_chalk.preview = _views[_hover].card.cost if _hover >= 0 and not _selling else 0
	_hint.visible = _hover < 0 and _hint_due()
	if _hover >= 0:
		_balloon.show_card(_views[_hover].card, _why(_hover), over < 0, "+%d de giz" % _values[_hover] if _selling and _hover < _values.size() else "")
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
	if _why(i) != "":
		_balloon.shake()
		return
	if _selling:
		sell_requested.emit(i)
	else:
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


# --- anúncios --------------------------------------------------------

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
	title_box.add_child(UiKit.label(headline, UiKit.H2, UiKit.YELLOW))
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
		stack.add_child(UiKit.label("Sem carta para comprar: giz no lugar", UiKit.BODY))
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


## "Protegido", com o desenho da defesa e um brilho que pulsa. Só para quem está protegido.
class _GuardBadge extends Control:
	const SIDE: float = 42.0

	var id: String = ""
	var rounds: int = 0
	var _art: Control
	var _pop: float = 0.0 # acabou de proteger: dá um pulo
	var _time: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _ready() -> void:
		size = Vector2(CardSystem.MAX_CHALK * (ChalkTray.CUBE + 3.0) + 21.0, 66)
		pivot_offset = size * 0.5

	func set_guard(p_id: String) -> void:
		if p_id == id:
			return
		id = p_id
		if _art != null:
			_art.queue_free()
			_art = null
		if id == "":
			return
		_pop = 1.0
		_art = CardView.art_view(id, SIDE)
		add_child(_art)
		_art.size = Vector2(SIDE, SIDE)
		_art.position = Vector2(7, (size.y - SIDE) * 0.5)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_time += delta
		_pop = move_toward(_pop, 0.0, delta * 1.8)
		scale = Vector2.ONE * (1.0 + 0.25 * sin(_pop * PI))
		queue_redraw()

	func _draw() -> void:
		var glow: float = 0.5 + 0.5 * sin(_time * 3.0)
		var sb := UiKit.flat(UiKit.SUCCESS.darkened(0.68), 14)
		sb.border_color = UiKit.SUCCESS.lightened(0.15 + 0.25 * glow)
		sb.set_border_width_all(3)
		sb.shadow_color = Color(UiKit.SUCCESS, 0.25 + 0.3 * glow)
		sb.shadow_size = 8
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var w: float = size.x - 64.0
		draw_string(UiKit.font(800), Vector2(56, 23), "Protegido!", HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.BODY, Color.WHITE)
		draw_string(UiKit.font(700), Vector2(56, 40), CardLibrary.get_card(id).title if id != "" else "", HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.CAPTION, Color.WHITE)
		draw_string(UiKit.font(600), Vector2(56, 56), "Só nesta vez" if rounds <= 0 else "Por 1 rodada" if rounds == 1 else "Por %d rodadas" % rounds, HORIZONTAL_ALIGNMENT_LEFT, w, UiKit.CAPTION, UiKit.SUCCESS.lightened(0.6))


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
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x
		draw_string(font, Vector2((size.x - w) * 0.5, 23), text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, UiKit.TEXT)
		draw_style_box(UiKit.flat(Color(0, 0, 0, 0.45), 4), Rect2(16, 33, size.x - 32, 7))
		if left > 0.02:
			draw_style_box(UiKit.flat(UiKit.ORANGE, 4), Rect2(16, 33, (size.x - 32) * left, 7))
