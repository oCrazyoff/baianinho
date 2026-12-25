class_name StoryMap
extends Control
## Mapa da história: os atos a que você já chegou lado a lado, cada um com o seu desenho
## (`assets/story/act_<n>.png`, 16:9, n a partir de 1) na altura da tela. O ato seguinte só entra
## no mapa quando você zera o anterior (`_acts`), e o "Em breve", quando zera todos. Os adversários ficam em pé nos lugares de `spots`, e você anda até o próximo a
## cada vitória. Arraste (ou a roda do mouse) para andar. Lê tudo de `Story`.

signal play_requested(index: int)
signal lobby_requested
signal power_requested
signal _news_closed
signal settled # chegou: já andou até o lugar novo e comemorou, se era o fim de um ato

const SOON_W: float = 720.0
const BODY: float = 150.0
const PAD := Vector2(50.0, 31.0) # tamanho do círculo do desenho, com a tela em 720 de altura
const WALK: float = 0.9
const MAX_NEWS: int = 5

var profile: PlayerProfile
var audio: GameAudio
var _scroll: ScrollContainer
var _land: _Land
var _points: Array[_Point] = []
var _bodies: Array[Portrait] = [] # os adversários, na ordem dos confrontos
var _seconds: Dictionary = {} # confronto em dupla -> o segundo adversário
var _me: Portrait
var _ally: Portrait # o parceiro, ao seu lado antes de um confronto em dupla
var _soon: Control
var _soon_name: Label
var _soon_place: Label
var _picked: int = 0 # confronto escolhido; Story.playable() = "Em breve"
var _faces: HBoxContainer
var _title: Label
var _about: Label
var _prize: Label
var _play: Button
var _progress: Label
var _power: Button
var deck_screen: DeckScreen
var _cards: PartnerHand # o seu deck
var _deck_badge: PanelContainer
var _news: Control # as cartas que você acabou de liberar
var _news_note: Label
var _news_row: HBoxContainer
var _news_more: Label
var _party: Control # comemoração do fim do ato
var _party_text: Label
var _party_note: Label
var _party_art: CenterContainer
var _party_power: Label # o nome do poder ganho, bem grande
var _party_use: Button # já sai com ele escolhido
var _top: Control
var _info: Control
var _shown_step: int = -1 # até onde você já andou na tela
var _busy: bool = false # andando ou comemorando
var _walk: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_land = _Land.new()
	_land.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_land)
	for i: int in Story.playable():
		var p := _Point.new(i)
		p.pressed.connect(_pick.bind(i))
		_land.add_child(p)
		_points.append(p)
	# Quem está mais ao fundo é desenhado primeiro
	for i: int in range(Story.playable() - 1, -1, -1):
		if (Story.fight(i)["rivals"] as Array).size() > 1:
			_seconds[i] = Portrait.new(int(BODY), true, true)
			_land.add_child(_seconds[i])
		var b := Portrait.new(int(BODY), true, true)
		_land.add_child(b)
		_bodies.push_front(b)
	_ally = Portrait.new(int(BODY), true, true)
	_land.add_child(_ally)
	_me = Portrait.new(int(BODY), true, true)
	_land.add_child(_me)
	_soon = _build_soon()
	_land.add_child(_soon)
	resized.connect(_place)
	# O mapa tapa a tela toda: a mesa 3D atrás dele não precisa ser desenhada
	visibility_changed.connect(func() -> void: StillBackdrop.hold_3d(self, is_visible_in_tree()))
	tree_exiting.connect(func() -> void: StillBackdrop.hold_3d(self, false))

	var top := HBoxContainer.new()
	_top = top
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 24
	top.offset_right = -24
	top.offset_top = 16
	top.add_theme_constant_override("separation", 12)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top)
	top.add_child(UiKit.paint(UiKit.button("Voltar", func() -> void: lobby_requested.emit(), Vector2(130, 50)), UiKit.GRAY))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(gap)
	var chip := UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	top.add_child(chip)
	_progress = UiKit.label("", UiKit.BODY)
	chip.add_child(_progress)
	var deck := UiKit.paint(UiKit.button("Montar deck", func() -> void: deck_screen.open(), Vector2(170, 50)), UiKit.BLUE)
	_deck_badge = UiKit.badge("")
	_deck_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_deck_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_deck_badge.offset_top = -8
	_deck_badge.offset_right = 6
	deck.add_child(_deck_badge)
	top.add_child(deck)
	_power = UiKit.paint(UiKit.button("", func() -> void: power_requested.emit(), Vector2(270, 50)), UiKit.BLUE)
	top.add_child(_power)
	_cards = PartnerHand.new()
	add_child(_cards)
	_cards.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_cards.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_cards.grow_vertical = Control.GROW_DIRECTION_END
	_cards.offset_left = -24
	_cards.offset_right = -24
	_cards.offset_top = 80
	_cards.offset_bottom = 80

	# Quem está no lugar escolhido, no canto vazio do desenho
	var info := UiKit.panel(UiKit.PANEL_DARK, 14, 16)
	info.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.offset_right = -24
	info.offset_bottom = -20
	info.custom_minimum_size.x = 468
	add_child(info)
	_info = info
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	info.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_faces = HBoxContainer.new()
	_faces.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_faces)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.custom_minimum_size.y = 112
	texts.add_theme_constant_override("separation", 3)
	row.add_child(texts)
	_title = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	texts.add_child(_title)
	_about = UiKit.text("", UiKit.BODY, 300, UiKit.TEXT)
	texts.add_child(_about)
	_prize = UiKit.text("", UiKit.BODY, 300, UiKit.PURPLE_SOFT)
	texts.add_child(_prize)
	_play = UiKit.primary(UiKit.button("Jogar", _on_play, Vector2(0, 62)))
	col.add_child(_play)
	_build_party()
	_build_news()


## O próximo ato, ainda fechado: silhueta do lugar e a placa. O nome é surpresa (veja `_secret`).
func _build_soon() -> Control:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	c.add_child(box)
	if Story.OPEN_ACTS >= Story.ACTS.size():
		return c
	var act: Dictionary = Story.ACTS[Story.OPEN_ACTS]
	for line: Array in [["ATO %d" % (Story.OPEN_ACTS + 1), UiKit.H2, UiKit.YELLOW], [String(act["name"]).to_upper(), UiKit.DISPLAY, Color.WHITE], [act["place"], UiKit.H2, (act["color"] as Color).lightened(0.55)]]:
		var l := UiKit.label(line[0], line[1], line[2])
		l.add_theme_font_override("font", UiKit.font(800))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
		_soon_place = l # a última linha
		if line[0] == String(act["name"]).to_upper():
			_soon_name = l
	var tag := UiKit.paint(UiKit.button("Em breve", func() -> void: _pick(Story.playable()), Vector2(300, 84)), UiKit.BLUE)
	tag.add_theme_font_size_override("font_size", UiKit.H1)
	tag.focus_mode = Control.FOCUS_NONE
	tag.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(tag)
	return c


func _build_party() -> void:
	_party = UiKit.overlay(0.72)
	_party.visible = false
	add_child(_party)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_party.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_DARK, 18, 34)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	_party_text = UiKit.label("", UiKit.DISPLAY, UiKit.YELLOW)
	_party_text.add_theme_font_override("font", UiKit.font(800))
	_party_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_party_text)
	var fresh := UiKit.label("Novo poder", UiKit.H2, UiKit.TEXT)
	fresh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(fresh)
	_party_art = CenterContainer.new()
	_party_art.custom_minimum_size.y = 236
	box.add_child(_party_art)
	_party_power = UiKit.label("", UiKit.DISPLAY)
	_party_power.add_theme_font_override("font", UiKit.font(800))
	_party_power.add_theme_constant_override("outline_size", 12)
	_party_power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_party_power)
	_party_note = UiKit.text("", UiKit.H3, 620)
	_party_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_party_note)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	row.add_child(UiKit.paint(UiKit.button("Continuar", _end_party, Vector2(200, 60)), UiKit.GRAY))
	_party_use = UiKit.primary(UiKit.button("Usar este poder", func() -> void:
		profile.set_power(_party_use.get_meta("power"), false)
		_end_party(), Vector2(280, 60)))
	row.add_child(_party_use)


func _build_news() -> void:
	_news = UiKit.overlay(0.72)
	_news.visible = false
	add_child(_news)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_news.add_child(center)
	var panel := UiKit.panel(UiKit.PANEL_DARK, 18, 30)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var head := UiKit.label("Cartas novas!", UiKit.DISPLAY, UiKit.YELLOW)
	head.add_theme_font_override("font", UiKit.font(800))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	_news_note = UiKit.text("", UiKit.H3, 760)
	_news_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_news_note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_news_note)
	_news_row = HBoxContainer.new()
	_news_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_news_row.add_theme_constant_override("separation", 26)
	_news_row.custom_minimum_size.y = 370
	box.add_child(_news_row)
	_news_more = UiKit.label("", UiKit.H3, UiKit.SOFT)
	_news_more.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_news_more)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	row.add_child(UiKit.paint(UiKit.button("Continuar", _end_news, Vector2(200, 60)), UiKit.GRAY))
	row.add_child(UiKit.primary(UiKit.button("Montar deck", func() -> void:
		_news.visible = false
		deck_screen.open()
		await deck_screen.closed
		_end_news(), Vector2(240, 60))))


## As cartas liberadas desde o último aviso. Quem já tinha avançado antes do deck existir recebe
## todas de uma vez: aparecem as mais raras, e o resto vira um número.
func _show_news() -> void:
	var from: int = profile.cards_told
	var step: int = profile.story_step
	var ids: Array[String] = Story.cards_at(step).slice(Story.cards_at(from).size())
	profile.cards_told = step
	profile.save()
	if ids.is_empty():
		return
	var total: int = ids.size()
	if total > MAX_NEWS:
		ids.sort_custom(func(a: String, b: String) -> bool: return CardLibrary.get_card(a).rarity > CardLibrary.get_card(b).rarity)
		ids = ids.slice(0, MAX_NEWS)
	_news_note.text = "Você venceu %s e liberou cartas para o seu deck." % Story.title_of(step - 1) if step == from + 1 else "Agora você monta o seu deck. Estas são dos adversários que você já venceu."
	_news_more.text = "e mais %d" % (total - ids.size())
	_news_more.visible = total > ids.size()
	UiKit.clear(_news_row)
	for i: int in ids.size():
		var v := CardView.new(ids[i], 200.0 if ids.size() <= 4 else 180.0)
		v.focus_mode = Control.FOCUS_NONE
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_news_row.add_child(v)
		v.scale = Vector2.ONE * 0.2
		v.modulate.a = 0.0
		var t := v.create_tween().set_parallel()
		t.tween_property(v, "scale", Vector2.ONE, 0.45).set_delay(0.2 + i * 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(v, "modulate:a", 1.0, 0.12).set_delay(0.2 + i * 0.15)
	_news.visible = true
	if audio != null:
		audio.play("card_draw", 0.9)
	await _news_closed


func _end_news() -> void:
	_news.visible = false
	_news_closed.emit()


## Esc ou "voltar" do Android.
func go_back() -> void:
	if _news.visible:
		_end_news()
	else:
		lobby_requested.emit()


## Abre o mapa. Se você venceu desde a última vez, o personagem anda até o novo lugar.
func open(p_profile: PlayerProfile) -> void:
	profile = p_profile
	visible = true
	_party.visible = false
	_news.visible = false
	_me.set_look(profile.look())
	for i: int in _bodies.size():
		_bodies[i].set_look(Story.look_of(Story.fight(i)["rivals"][0], profile.character))
	for i: int in _seconds:
		(_seconds[i] as Portrait).set_look(Story.look_of(Story.fight(i)["rivals"][1], profile.character))
	var step: int = mini(profile.story_step, Story.playable())
	var from: int = _shown_step if _shown_step >= 0 and _shown_step < step else step
	_shown_step = from
	_busy = true
	_pick(step)
	_place()
	await get_tree().process_frame # o tamanho do mapa só existe depois de aparecer
	_place()
	_center_on(_my_spot(from).x)
	if from < step:
		await _walk_to(step)
	if is_visible_in_tree():
		await _show_news()
	if is_visible_in_tree() and profile.story_acts_done < Story.acts_won(step):
		_start_party()
	else:
		_settle()


## Espera acabar a caminhada e a comemoração, se houver.
func wait_settled() -> void:
	if _busy:
		await settled


func _settle() -> void:
	_busy = false
	settled.emit()


## Só o desenho, sem botões: alguém está falando por cima.
func set_quiet(v: bool) -> void:
	_top.visible = not v
	_info.visible = not v
	_cards.visible = not v
	if not v:
		refresh() # o fecho do ato pode ter revelado o próximo


## O próximo ato é surpresa até você ver o fecho do último que já dá para jogar.
func _secret() -> bool:
	return profile == null or profile.story_outros < Story.OPEN_ACTS


## Quantos atos aparecem: os que você já zerou e comemorou, mais o de agora.
func _acts() -> int:
	return 1 if profile == null else clampi(profile.story_acts_done + 1, 1, Story.OPEN_ACTS)


## Zerou tudo o que dá para jogar? Só aí aparece o "Em breve".
func _all_done() -> bool:
	return profile != null and profile.story_acts_done >= Story.OPEN_ACTS


func refresh() -> void:
	if profile == null:
		return
	_soon.visible = _all_done()
	if _soon_name != null:
		_soon_name.text = "???" if _secret() else String(Story.ACTS[Story.OPEN_ACTS]["name"]).to_upper()
		_soon_place.visible = not _secret()
	_land.acts = _acts()
	_land.soon = _all_done()
	_land.secret = _secret()
	_land.queue_redraw()
	var total: int = Story.playable()
	_progress.text = "%d de %d vitórias" % [mini(profile.story_step, total), total]
	_power.text = "Poder: %s" % CardLibrary.get_card(profile.power_in(false)).title
	_cards.set_own(profile.deck_in(false))
	var fresh: int = profile.new_cards().size()
	UiKit.set_badge(_deck_badge, str(fresh) if fresh > 0 else "")
	for i: int in _points.size():
		_points[i].step = profile.story_step
		_points[i].picked = i == _picked
		# Quem você já venceu dá o lugar; quem ainda está trancado aparece só como sombra
		_points[i].visible = int(Story.locate(i)["act"]) < _acts()
		_bodies[i].visible = _points[i].visible and i >= _shown_step
		_bodies[i].modulate = Color.WHITE if i <= profile.story_step else Color(0.13, 0.1, 0.2, 0.92)
		if _seconds.has(i):
			_seconds[i].visible = _bodies[i].visible
			_seconds[i].modulate = _bodies[i].modulate
	var partner: String = "" if _shown_step >= total else String(Story.fight(_shown_step).get("partner", ""))
	_ally.visible = partner != ""
	if partner != "":
		_ally.set_look(Story.look_of(partner, profile.character))


## Lugar `i` do caminho: 0 é a chegada, 1 o primeiro confronto e assim por diante.
func _spot(i: int) -> Vector2:
	var left: int = i
	for a: int in Story.OPEN_ACTS:
		var spots: Array = Story.ACTS[a]["spots"]
		if left < spots.size():
			return Vector2(_act_w() * a, 0) + (spots[left] as Vector2) * Vector2(_act_w(), size.y)
		left -= spots.size() - 1
	return Vector2(_act_w(), size.y * 0.5)


func _act_w() -> float:
	return size.y * 16.0 / 9.0


func _k() -> float:
	return size.y / 720.0


func _place() -> void:
	if size.y < 1.0:
		return
	_land.act_w = _act_w()
	# Tela mais larga que o desenho: sobra um escuro à direita, e o ato de agora continua no meio
	var spare: float = SOON_W if _all_done() else maxf(size.x - _act_w(), 0.0) * 0.5
	_land.custom_minimum_size = Vector2(maxf(_act_w() * _acts() + spare, size.x), 0)
	_land.queue_redraw()
	for i: int in _points.size():
		var at: Vector2 = _spot(i + 1)
		var zoom: float = _zoom(int(Story.locate(i)["act"]))
		var side := Vector2(24, 7) * _k() * zoom if _seconds.has(i) else Vector2.ZERO
		_points[i].size = PAD * 2.0 * _k() * zoom + Vector2(24, 20)
		_points[i].position = at - _points[i].size * 0.5
		_stand(_bodies[i], at - side, zoom)
		if _seconds.has(i):
			_stand(_seconds[i], at + side * Vector2(1.2, -1.0), zoom)
	if _walk == null or not _walk.is_running():
		_stand_me(_my_spot(_shown_step))
	_soon.position = Vector2(_act_w() * Story.OPEN_ACTS, 0)
	_soon.size = Vector2(_land.custom_minimum_size.x - _soon.position.x, size.y * 0.72)


## Põe o boneco de pé em `at`, no tamanho das coisas daquele desenho.
func _stand(body: Portrait, at: Vector2, zoom: float) -> void:
	body.custom_minimum_size = Vector2.ZERO # pode ficar menor do que foi desenhado
	body.size = Vector2.ONE * BODY * _k() * zoom
	body.position = at - Vector2(0.5, 0.86) * body.size


## Você (e o parceiro, logo atrás) no ponto `at` do mapa.
func _stand_me(at: Vector2) -> void:
	var act: int = clampi(int(at.x / _act_w()), 0, Story.OPEN_ACTS - 1)
	_stand(_me, at, _zoom(act))
	_stand(_ally, at + Vector2(-52, 6) * _k() * _zoom(act), _zoom(act))


func _zoom(act: int) -> float:
	return float(Story.ACTS[act].get("zoom", 1.0))


## Onde você fica: no lugar que acabou de vencer ou, com o ato já comemorado, na chegada do
## próximo.
func _my_spot(step: int) -> Vector2:
	var act: int = Story.acts_won(step)
	if act > 0 and act < Story.OPEN_ACTS and step == Story.first_of(act) and profile.story_acts_done >= act:
		return Vector2(_act_w() * act, 0) + (Story.ACTS[act]["spots"][0] as Vector2) * Vector2(_act_w(), size.y)
	return _spot(maxi(step, 0))


func _walk_to(step: int) -> void:
	var start: Vector2 = _my_spot(step - 1)
	var goal: Vector2 = _my_spot(step)
	_shown_step = step
	var gone: Portrait = _bodies[step - 1]
	if _walk:
		_walk.kill()
	_walk = create_tween()
	_walk.tween_interval(0.35)
	_walk.tween_callback(refresh)
	_walk.tween_method(func(t: float) -> void:
		var hop: float = absf(sin(t * PI * 4.0)) * 9.0
		_stand_me(start.lerp(goal, t) - Vector2(0, hop)), 0.0, 1.0, WALK).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	gone.visible = false
	if _seconds.has(step - 1):
		_seconds[step - 1].visible = false
	await _walk.finished


func _center_on(x: float) -> void:
	_scroll.scroll_horizontal = _scroll_for(x)


## Onde parar o mapa para ver o ponto `x`: o desenho do ato inteiro, se couber na tela (cada
## desenho tem o canto de baixo livre para o painel).
func _scroll_for(x: float) -> int:
	var w: float = _act_w()
	var left: float = floorf(x / w) * w
	if w <= size.x + 1.0:
		return int(left + (w - size.x) * 0.5)
	return int(clampf(x - size.x * 0.5, left, left + w - size.x))


func _pick(i: int) -> void:
	_picked = i
	refresh()
	UiKit.clear(_faces)
	if i >= Story.playable():
		var next: Dictionary = Story.ACTS[mini(Story.OPEN_ACTS, Story.ACTS.size() - 1)]
		_title.text = "Em breve"
		_about.text = ("" if _secret() else "Próxima parada: %s. " % next["place"]) + "O Ato %d ainda está sendo preparado." % (Story.OPEN_ACTS + 1)
		_prize.text = "Enquanto isso, toque em qualquer lugar do mapa para jogar de novo."
		_play.text = "Ver o Ato %d" % (Story.OPEN_ACTS + 1)
		_play.disabled = false
		return
	var f: Dictionary = Story.fight(i)
	var open_now: bool = i <= profile.story_step
	for id: String in f["rivals"]:
		var p := Portrait.new(104)
		_faces.add_child(p)
		p.set_look(Story.look_of(id, profile.character))
		p.modulate = Color.WHITE if open_now else Color(0.13, 0.1, 0.2)
	_title.text = Story.title_of(i)
	_about.text = String(Story.PEOPLE[f["rivals"][0]]["about"])
	if f.has("partner"):
		# O parceiro é surpresa: só aparece quando a final abre
		_about.text = "Final em dupla: você e %s contra a dupla campeã nacional." % Story.PEOPLE[f["partner"]]["name"] if open_now else "A dupla campeã nacional: uniforme idêntico, sorriso de comercial."
	var gifts: int = Story.cards_of(i).size()
	var gift: String = "%s para o deck" % ("1 carta" if gifts == 1 else "%d cartas" % gifts)
	_prize.text = "Já venceu  •  %s" % UiKit.match_size(int(f["balls"])) if i < profile.story_step \
		else "Chefe  •  Vença e ganhe o poder %s e %s" % [CardLibrary.get_card(f["power"]).title, gift] if f.has("power") \
		else "%s  •  Vença e ganhe %s" % [UiKit.match_size(int(f["balls"])), gift]
	_play.disabled = not open_now
	_play.text = "Jogar" if i == profile.story_step else "Jogar de novo" if open_now else "Vença %s primeiro" % Story.short_name(Story.fight(profile.story_step)["rivals"][0])


func _on_play() -> void:
	if _picked >= Story.playable():
		_show_soon()
	else:
		play_requested.emit(_picked)


func _show_soon() -> void:
	create_tween().tween_property(_scroll, "scroll_horizontal", int(_land.custom_minimum_size.x - size.x), 1.1).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)


## Venceu o chefe: a comemoração aparece uma vez e, no fim, você vai para o próximo ato (ou o
## mapa anda até o "Em breve").
func _start_party() -> void:
	var done: int = Story.acts_won(profile.story_step)
	var act: Dictionary = Story.ACTS[done - 1]
	var power: CardData = CardLibrary.get_card(Story.power_of(Story.first_of(done) - 1))
	_party_text.text = "Ato %d completo!" % done
	UiKit.clear(_party_art)
	var emblem := PowerEmblem.new(180.0, power.id)
	emblem.lit = true
	_party_art.add_child(emblem)
	emblem.scale = Vector2.ONE * 0.2
	emblem.create_tween().tween_property(emblem, "scale", Vector2.ONE, 0.7).set_delay(0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
	_party_power.text = power.title.to_upper()
	_party_power.add_theme_color_override("font_color", PowerEmblem.colors(power.id)[0].lerp(Color.WHITE, 0.6))
	_party_power.add_theme_color_override("font_outline_color", PowerEmblem.colors(power.id)[1].darkened(0.7))
	_party_use.set_meta("power", power.id)
	_party_use.visible = profile.power_in(false) != power.id
	_party_note.text = "%s\n%s já conhece o seu nome." % [power.description, act["known"]]
	_party.visible = true
	_party.modulate.a = 0.0
	create_tween().tween_property(_party, "modulate:a", 1.0, 0.3)
	if audio != null:
		audio.play("win", 1.0, 0.0) # sozinho: o acorde do poder por cima embolava com os metais


func _end_party() -> void:
	profile.story_acts_done = Story.acts_won(profile.story_step)
	profile.save()
	_party.visible = false
	refresh() # o poder pode ter trocado na festa, e o ato novo entra no mapa
	_place()
	if profile.story_acts_done >= Story.OPEN_ACTS:
		_show_soon()
		_settle()
		return
	# Viaja para a chegada do próximo ato
	_stand_me(_my_spot(profile.story_step))
	var t := create_tween()
	# Se a chegada tem cena, ela cobre a viagem do mapa
	var intro: Array = Story.ACTS[profile.story_acts_done]["intro"]
	if (intro[0] as Array).size() > 2 and profile.story_intros <= profile.story_acts_done:
		_settle()
		t.tween_interval(CutsceneView.FADE_IN)
		t.tween_property(_scroll, "scroll_horizontal", _scroll_for(_my_spot(profile.story_step).x), 0.1)
		return
	t.tween_property(_scroll, "scroll_horizontal", _scroll_for(_my_spot(profile.story_step).x), 1.4).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_callback(_settle)


func _input(event: InputEvent) -> void:
	# No computador, arrastar com o mouse também anda pelo mapa (no toque o ScrollContainer já faz)
	if is_visible_in_tree() and not _party.visible and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and _scroll.get_global_rect().has_point((event as InputEventMouseMotion).position):
		_scroll.scroll_horizontal -= int((event as InputEventMouseMotion).relative.x)


## O chão do mapa: o desenho de cada ato aberto e, no fim, o próximo ainda no escuro.
class _Land extends Control:
	var act_w: float = 1280.0
	var acts: int = 1 # quantos atos aparecem
	var soon: bool = false # mostra o "Em breve" depois deles
	var secret: bool = true # não mostra que lugar é o próximo ato
	var _art: Array[Texture2D] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for i: int in Story.OPEN_ACTS:
			_art.append(load("res://assets/story/act_%d.png" % (i + 1)))

	func _draw() -> void:
		for i: int in acts:
			draw_texture_rect(_art[i], Rect2(act_w * i, 0, act_w, size.y), false)
		# Um desenho some no escuro antes do próximo, sem um corte seco
		for i: int in range(1, acts):
			_seam(act_w * i)
		# Os títulos vão por cima do escuro, senão ele apaga o começo das palavras
		for i: int in acts:
			_act_title(i)
		if not soon or Story.OPEN_ACTS >= Story.ACTS.size():
			if size.x > act_w * acts + 1.0:
				_unknown(act_w * acts)
			return
		var x: float = act_w * Story.OPEN_ACTS
		var area := Rect2(x, 0, size.x - x, size.y)
		var c: Color = Color("4b3a78") if secret else Story.ACTS[Story.OPEN_ACTS]["color"]
		var top: Color = c.darkened(0.8)
		var low: Color = c.darkened(0.45)
		draw_polygon(PackedVector2Array([area.position, area.position + Vector2(area.size.x, 0), area.end, area.end - Vector2(area.size.x, 0)]), PackedColorArray([top, top, low, low]))
		if not secret:
			_scenery(Story.OPEN_ACTS, area, c)
		_seam(x)

	## O que ainda falta descobrir, à direita do último ato: só escuro, sem contar que lugar é.
	func _unknown(x: float) -> void:
		draw_rect(Rect2(x, 0, size.x - x, size.y), Color(0.03, 0.02, 0.08))
		draw_polygon(PackedVector2Array([Vector2(x - 170, 0), Vector2(x, 0), Vector2(x, size.y), Vector2(x - 170, size.y)]),
			PackedColorArray([Color(0.03, 0.02, 0.08, 0), Color(0.03, 0.02, 0.08), Color(0.03, 0.02, 0.08), Color(0.03, 0.02, 0.08, 0)]))

	func _act_title(i: int) -> void:
		var act: Dictionary = Story.ACTS[i]
		var f: Font = UiKit.font(800)
		var at := Vector2(act_w * i + 28.0, 110.0)
		draw_string_outline(f, at, "ATO %d  •  %s" % [i + 1, act["place"]], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.H2, 10, UiKit.OUTLINE)
		draw_string(f, at, "ATO %d  •  %s" % [i + 1, act["place"]], HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.H2, UiKit.YELLOW)
		draw_string_outline(f, at + Vector2(0, 46), String(act["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.DISPLAY, 16, UiKit.OUTLINE)
		draw_string(f, at + Vector2(0, 46), String(act["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.DISPLAY, Color.WHITE)

	func _seam(x: float) -> void:
		var fade := Color(0.03, 0.02, 0.08)
		draw_polygon(PackedVector2Array([Vector2(x - 170, 0), Vector2(x, 0), Vector2(x, size.y), Vector2(x - 170, size.y)]), PackedColorArray([Color(fade, 0), fade, fade, Color(fade, 0)]))
		draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 200, 0), Vector2(x + 200, size.y), Vector2(x, size.y)]), PackedColorArray([fade, Color(fade, 0), Color(fade, 0), fade]))

	## Enfeites simples de cada ato, enquanto o desenho do mapa não chega.
	func _scenery(act: int, area: Rect2, c: Color) -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = act + 11
		var soft := Color(c.lightened(0.4), 0.28)
		var x0: float = area.position.x
		var h: float = area.size.y
		match act:
			0: # luminárias de bar e garrafas na prateleira
				for i: int in 4:
					var x: float = x0 + 470.0 + i * 130.0
					draw_line(Vector2(x, 0), Vector2(x, 70 + (i % 2) * 24), soft, 3.0)
					draw_colored_polygon(PackedVector2Array([Vector2(x - 14, 70 + (i % 2) * 24), Vector2(x + 14, 70 + (i % 2) * 24), Vector2(x + 95, 330), Vector2(x - 95, 330)]), Color(1.0, 0.85, 0.4, 0.07))
					draw_circle(Vector2(x, 76 + (i % 2) * 24), 14, Color(1.0, 0.85, 0.4, 0.8))
				for i: int in 16:
					var bx: float = x0 + 40.0 + i * 58.0
					var bh: float = rng.randf_range(40, 70)
					draw_rect(Rect2(bx, h - bh, 20, bh), soft)
					draw_rect(Rect2(bx + 6, h - bh - 18, 8, 18), soft)
			1: # holofotes, arquibancada e estrelas
				for i: int in 5:
					var x: float = x0 + 150.0 + i * 190.0
					draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 0), Vector2(x + 10, 0), Vector2(x + 130, h), Vector2(x - 40, h)]), Color(0.8, 0.9, 1.0, 0.06))
				for row: int in 3:
					for i: int in 32:
						draw_circle(Vector2(x0 + 16.0 + i * 31.0 + row * 14.0, h - 12.0 - row * 24.0), 11.0, Color(soft, 0.16 + 0.05 * (i * 7 % 3)))
			2: # portal de templo, prédios e chuva neon
				for i: int in 12:
					var bh: float = rng.randf_range(90, 230)
					draw_rect(Rect2(x0 + i * 84.0, h - bh, 70, bh), Color(0.05, 0.03, 0.12, 0.45))
					for k: int in 5:
						draw_rect(Rect2(x0 + i * 84.0 + rng.randf_range(6, 50), h - rng.randf_range(10, bh - 10), 12, 5), Color(0.4, 0.95, 1.0, 0.5) if k % 2 == 0 else Color(1.0, 0.4, 0.8, 0.5))
				var tx: float = x0 + 640.0
				draw_rect(Rect2(tx, 150, 22, h - 150), Color(0.9, 0.2, 0.25, 0.4))
				draw_rect(Rect2(tx + 210, 150, 22, h - 150), Color(0.9, 0.2, 0.25, 0.4))
				draw_rect(Rect2(tx - 40, 128, 312, 24), Color(0.9, 0.2, 0.25, 0.5))
				draw_rect(Rect2(tx - 10, 190, 252, 14), Color(0.9, 0.2, 0.25, 0.4))
				for i: int in 60:
					var p := Vector2(x0 + rng.randf() * area.size.x, rng.randf() * h)
					draw_line(p, p + Vector2(-4, 20), Color(0.8, 0.9, 1.0, 0.14), 2.0)
			3: # correntes, chamas e brasas
				for i: int in 7:
					var x: float = x0 + 420.0 + i * 85.0
					for k: int in 4 + (i * 3) % 5:
						draw_arc(Vector2(x, 8.0 + k * 20.0), 8.0, 0, TAU, 14, Color(0, 0, 0, 0.45), 4.0)
				for i: int in 22:
					var x: float = x0 + i * 46.0
					var fh: float = rng.randf_range(40, 110)
					draw_colored_polygon(PackedVector2Array([Vector2(x, h), Vector2(x + 24 + rng.randf_range(-8, 8), h - fh), Vector2(x + 50, h)]), Color(1.0, 0.45, 0.1, 0.35))
				for i: int in 50:
					draw_circle(Vector2(x0 + rng.randf() * area.size.x, rng.randf() * h), rng.randf_range(1.5, 4.0), Color(1.0, 0.6, 0.2, 0.6))
			_: # estrelas, nebulosa e o buraco negro no fim
				for i: int in 130:
					draw_circle(Vector2(x0 + rng.randf() * area.size.x, rng.randf() * h), rng.randf_range(0.8, 2.6), Color(1, 1, 1, rng.randf_range(0.3, 0.9)))
				for i: int in 7:
					draw_circle(Vector2(x0 + rng.randf() * area.size.x, rng.randf() * h), rng.randf_range(70, 150), Color(0.9, 0.7, 0.3, 0.04) if i % 2 == 0 else Color(0.6, 0.3, 1.0, 0.08))
				var hole := Vector2(x0 + area.size.x - 190.0, h * 0.5)
				for i: int in 8:
					draw_arc(hole, 74.0 + i * 9.0, 0, TAU, 60, Color(1.0, 0.75, 0.4, 0.42 - i * 0.05), 7.0, true)
				draw_circle(hole, 72.0, Color(0, 0, 0, 0.85))


## Um confronto no mapa: a luz em volta do círculo do desenho. Verde = vencido, laranja
## pulsando = o próximo, apagado = trancado.
class _Point extends Button:
	var step: int = 0
	var picked: bool = false
	var _index: int
	var _boss: bool
	var _time: float = 0.0

	func _init(index: int) -> void:
		_index = index
		_boss = Story.locate(index)["boss"]
		mouse_filter = Control.MOUSE_FILTER_PASS
		for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		GameIcon.texture("crown")

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			queue_redraw()

	## O corpo em cima do círculo também conta como toque.
	func _has_point(p: Vector2) -> bool:
		return Rect2(Vector2(0, -size.y * 1.1), Vector2(size.x, size.y * 2.1)).has_point(p)

	func _draw() -> void:
		var now: bool = _index == step
		var color: Color = UiKit.SUCCESS if _index < step else UiKit.ORANGE if now else Color(0.35, 0.33, 0.42)
		var beat: float = 0.5 + 0.5 * sin(_time * 4.0)
		var c: Vector2 = size * 0.5
		var r := Vector2((size.x - 24.0) * 0.5, (size.y - 20.0) * 0.5)
		draw_set_transform(c, 0.0, Vector2(1.0, r.y / r.x))
		draw_circle(Vector2.ZERO, r.x * 0.86, Color(color, 0.25 + (0.3 * beat if now else 0.1)))
		draw_arc(Vector2.ZERO, r.x * 0.98, 0, TAU, 48, UiKit.OUTLINE, 11.0, true)
		draw_arc(Vector2.ZERO, r.x * 0.98, 0, TAU, 48, Color.WHITE if picked or is_hovered() else color, 6.0, true)
		if now:
			draw_arc(Vector2.ZERO, r.x * (1.08 + 0.12 * beat), 0, TAU, 48, Color(color, 0.8 * (1.0 - beat)), 5.0, true)
		draw_set_transform(Vector2.ZERO)
		if _boss and _index >= step:
			GameIcon.draw_icon(self, "crown", Rect2(Vector2(c.x - 21, -size.y * 1.1 - 40.0), Vector2(42, 42)), GameIcon.GOLD)
		var tag := Vector2(c.x, size.y - 4.0)
		draw_circle(tag, 15.0, UiKit.OUTLINE, true, -1.0, true)
		draw_circle(tag, 12.5, color.darkened(0.15), true, -1.0, true)
		if _index < step:
			draw_polyline(PackedVector2Array([tag + Vector2(-6, 0), tag + Vector2(-1.5, 5), tag + Vector2(6.5, -5)]), Color.WHITE, 3.5, true)
			return
		var f: Font = UiKit.font(700)
		var t: String = str(int(Story.locate(_index)["fight"]) + 1)
		draw_string(f, tag + Vector2(-f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x * 0.5, 6), t, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY, Color.WHITE)
