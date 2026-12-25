class_name RunScreen
extends Control
## Telas da jornada entre as partidas: escolher adversário, balcão (loja),
## prêmio de carta, amuleto e o fim. Mostra um RunState e emite as escolhas.

signal play_requested(route: int)
signal lobby_requested
signal new_run_requested
signal changed
signal power_requested

const RED := UiKit.ERROR

var run: RunState
var audio: GameAudio
var profile: PlayerProfile
## Linha extra na tela final (moedas, XP).
var summary: String = ""
## Personagem do jogador, para nenhum adversário aparecer com a mesma cara.
var player_character: int = 0

var _body: VBoxContainer
var _grid: CardGrid
var _removing: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	var dim := UiKit.overlay(0.5)
	dim.visible = true
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	dim.add_child(margin)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 14)
	margin.add_child(_body)
	_grid = CardGrid.new()
	add_child(_grid)
	_grid.card_chosen.connect(_on_grid_card)


func open(p_run: RunState) -> void:
	run = p_run
	visible = true
	_grid.close()
	refresh()


func refresh() -> void:
	UiKit.clear(_body)
	_body.add_child(_header())
	match run.step:
		RunState.Step.ROUTE:
			_build_route()
		RunState.Step.CARD_REWARD:
			_build_card_reward()
		RunState.Step.AMULET_REWARD:
			_build_amulets()
		_:
			_build_end()


func _sound(sfx: String, strength: float = 0.7) -> void:
	if audio:
		audio.play(sfx, strength)


func _done(sfx: String) -> void:
	_sound(sfx)
	changed.emit()
	refresh()


# --- cabeçalho ----------------------------------------------------------------------

func _header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var title: String = Campaign.ALL[run.campaign]["title"] if run.is_over() else "Ato %d: %s" % [run.act() + 1, run.chapter()["name"]]
	row.add_child(UiKit.header(title, "", false))
	var track := _Track.new()
	track.run = run
	track.stage = run.stage
	track.finished = run.step == RunState.Step.WON
	track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track.custom_minimum_size = Vector2(360, 56)
	row.add_child(track)
	var lives := _stat_box(row)
	for i: int in maxi(run.lives, RunState.START_LIVES):
		var h := CardIcon.new("heart", 28)
		h.tint = RED if i < run.lives else Color(0.3, 0.27, 0.4)
		h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		lives.add_child(h)
	var chips := _stat_box(row)
	var ci := CardIcon.new("chips", 30)
	ci.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chips.add_child(ci)
	chips.add_child(UiKit.label("%d fichas" % run.chips, UiKit.H2))
	return row


func _stat_box(parent: Control) -> HBoxContainer:
	var p := UiKit.panel(UiKit.PANEL_DARK, 18, 10)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(p)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	p.add_child(row)
	return row


# --- escolher adversário e balcão ------------------------------------------------------

func _build_route() -> void:
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(cols)
	for i: int in run.routes.size():
		cols.add_child(_opponent_card(i))
	cols.add_child(_counter())
	_body.add_child(_footer())


func _opponent_card(index: int) -> Control:
	var o: Dictionary = Opponents.get_opponent(run.routes[index])
	var quirk: Dictionary = Opponents.TRAITS[o["trait"]]
	var level: int = int(o["level"])
	var accent: Color = [UiKit.SUCCESS, UiKit.ORANGE, RED][level]
	var p := UiKit.panel(UiKit.PANEL, 14, 18)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = accent
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.custom_minimum_size.x = 290
	p.add_child(box)
	var tag := UiKit.label(["Adversário comum", "Casca-grossa", "CHEFE"][level], UiKit.BODY, accent)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tag)
	var portrait := Portrait.new(150)
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(portrait)
	portrait.set_look(CharacterPresets.rival_look(int(o["look"]), player_character))
	var n := UiKit.label(o["name"], UiKit.H2)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(n)
	box.add_child(UiKit.text("%s • %s" % [BotPlayer.difficulty_name(int(o["difficulty"])), _balls_text()], UiKit.BODY, 290, UiKit.SOFT))
	box.add_child(UiKit.label(quirk["title"], UiKit.H3, UiKit.YELLOW))
	var desc := UiKit.text(quirk["desc"], UiKit.BODY, 290)
	desc.custom_minimum_size.y = 48
	box.add_child(desc)
	box.add_child(UiKit.label("Poder: %s" % CardLibrary.get_card(o.get("power", CardLibrary.FIRST_POWER)).title, UiKit.BODY, UiKit.PURPLE_SOFT))
	var prize: String = "Prêmio: %d fichas e 1 carta%s" % [[15, 25, 35][level] + run.act() * 5, ["", " melhor", ""][level]]
	if level == 2 and run.stage < run.total_stages() - 1:
		prize = "Prêmio: fichas, carta e amuleto"
	elif level == 2:
		prize = "Vença para terminar a jornada!"
	box.add_child(UiKit.label(prize, UiKit.BODY, UiKit.SUCCESS_SOFT))
	var play := UiKit.primary(UiKit.button("Jogar", func() -> void:
		_sound("click", 0.6)
		play_requested.emit(index), Vector2(290, 58)))
	play.alignment = HORIZONTAL_ALIGNMENT_CENTER
	play.add_theme_font_size_override("font_size", UiKit.H2)
	box.add_child(play)
	return p


func _balls_text() -> String:
	return UiKit.match_size(run.balls_per_group())


func _counter() -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 16)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	p.add_child(box)
	box.add_child(UiKit.label("Balcão", UiKit.H2, UiKit.YELLOW))
	box.add_child(UiKit.label("Gaste suas fichas antes da partida", UiKit.BODY, UiKit.SOFT))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 14)
	box.add_child(cards)
	for i: int in run.shop.size():
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		cards.add_child(col)
		var price: int = RunState.card_price(run.shop[i])
		var buy := func() -> void:
			if run.buy_card(i):
				_done("chips")
			else:
				_sound("foul", 0.4)
		var v := CardView.new(run.shop[i], 152)
		v.pressed.connect(buy)
		col.add_child(v)
		var b := UiKit.button("%d fichas" % price, buy, Vector2(152, 44))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", UiKit.BODY)
		b.disabled = run.chips < price
		col.add_child(b)
	if run.shop.is_empty():
		var sold := UiKit.text("Você levou tudo! Volte depois da próxima partida.", UiKit.BODY, 318, UiKit.SOFT)
		sold.custom_minimum_size.y = 80
		cards.add_child(sold)
	var heal := UiKit.button("+1 vida  (%d fichas)" % RunState.HEAL_COST, func() -> void:
		if run.heal():
			_done("chips"), Vector2(318, 46))
	heal.disabled = not run.can_heal()
	heal.add_theme_font_size_override("font_size", UiKit.BODY)
	box.add_child(heal)
	var remove := UiKit.button("Tirar uma carta  (%d fichas)" % RunState.REMOVE_COST, func() -> void: _open_deck(true), Vector2(318, 46))
	remove.disabled = not run.can_remove()
	remove.add_theme_font_size_override("font_size", UiKit.BODY)
	box.add_child(remove)
	return p


func _footer() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UiKit.paint(UiKit.button("Meu baralho (%d)" % run.deck.size(), func() -> void: _open_deck(false), Vector2(220, 50)), UiKit.BLUE))
	row.add_child(UiKit.paint(UiKit.button("Poder: %s" % CardLibrary.get_card(profile.power_in(false)).title, func() -> void: power_requested.emit(), Vector2(260, 50)), UiKit.BLUE))
	for id: String in run.amulets:
		var a: Dictionary = Amulets.get_amulet(id)
		var chip := UiKit.panel(UiKit.PANEL_DARK, 14, 6)
		UiKit.tip(chip, a["desc"])
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(r)
		r.add_child(CardView.art_view(id, 36))
		r.add_child(UiKit.label(a["title"], UiKit.BODY))
		row.add_child(chip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	row.add_child(UiKit.paint(UiKit.button("Salvar e sair", func() -> void: lobby_requested.emit(), Vector2(190, 50)), UiKit.GRAY))
	return row


func _open_deck(removing: bool) -> void:
	_removing = removing
	_sound("card_draw", 0.7)
	var ids: Array[String] = run.deck.duplicate()
	ids.sort()
	_grid.open("Tirar uma carta" if removing else "Meu baralho", "Toque na carta que você quer tirar" if removing else "%d cartas" % ids.size(), ids)


func _on_grid_card(id: String) -> void:
	if _removing and run.remove_card(id):
		_removing = false
		_grid.close()
		_done("card")


# --- prêmios ---------------------------------------------------------------------------

func _build_card_reward() -> void:
	var box := _centered("Vitória! Escolha uma carta para o seu baralho")
	var row := _row(box)
	for i: int in run.offers.size():
		var v := CardView.new(run.offers[i], 226)
		v.pressed.connect(func() -> void:
			run.take_card(i)
			_done("card"))
		row.add_child(v)
	var skip := UiKit.button("Não quero nenhuma (+%d fichas)" % RunState.SKIP_CHIPS, func() -> void:
		run.take_card(-1)
		_done("chips"), Vector2(360, 52))
	UiKit.paint(skip, UiKit.GRAY)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(skip)


func _build_amulets() -> void:
	var box := _centered("Chefe derrotado! Escolha um amuleto")
	var row := _row(box)
	for i: int in run.offers.size():
		var a: Dictionary = Amulets.get_amulet(run.offers[i])
		var b := Button.new()
		b.custom_minimum_size = Vector2(290, 300)
		b.pressed.connect(func() -> void:
			run.take_amulet(i)
			_done("chips"))
		var col := VBoxContainer.new()
		col.set_anchors_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 12)
		b.add_child(col)
		var icon := CardView.art_view(a["id"], 130)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(icon)
		var t := UiKit.label(a["title"], UiKit.H2, UiKit.YELLOW)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(t)
		var d := UiKit.text(a["desc"], UiKit.BODY, 250)
		d.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(d)
		row.add_child(b)


func _build_end() -> void:
	var won: bool = run.step == RunState.Step.WON
	var box := _centered("Você zerou a jornada!" if won else "Fim da jornada")
	var info := UiKit.label("%d de %d partidas vencidas  •  baralho com %d cartas" % [run.wins, run.total_stages(), run.deck.size()], UiKit.H2)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(info)
	if summary != "":
		var s := CoinText.new(summary, UiKit.H2, UiKit.SUCCESS_SOFT)
		box.add_child(s)
	var row := _row(box)
	var again := UiKit.primary(UiKit.button("Nova jornada", func() -> void: new_run_requested.emit(), Vector2(280, 62)))
	again.alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(again)
	var back := UiKit.button("Voltar ao lobby", func() -> void: lobby_requested.emit(), Vector2(240, 62))
	UiKit.paint(back, UiKit.GRAY)
	row.add_child(back)


func _centered(title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 26)
	_body.add_child(box)
	var t := UiKit.label(title, UiKit.H1, UiKit.YELLOW)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(t)
	return box


func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 26)
	parent.add_child(row)
	return row


## Trilha das partidas da campanha: bolinhas, com o chefe maior no fim de cada ato.
class _Track extends Control:
	var run: RunState
	var stage: int = 0
	var finished: bool = false

	func _draw() -> void:
		var n: int = run.total_stages()
		var y: float = size.y * 0.5
		var step: float = minf((size.x - 60.0) / (n - 1), 62.0)
		var x0: float = (size.x - step * (n - 1)) * 0.5
		draw_line(Vector2(x0, y), Vector2(x0 + step * (n - 1), y), UiKit.OUTLINE, 8)
		for i: int in n:
			var c := Vector2(x0 + step * i, y)
			var boss: bool = Campaign.locate(run.campaign, i)["boss"]
			var r: float = 17.0 if boss else 11.0
			var col := UiKit.GRAY
			if i < stage or finished:
				col = UiKit.SUCCESS
			elif i == stage:
				col = UiKit.ORANGE
			draw_circle(c, r + 4.0, UiKit.OUTLINE)
			draw_circle(c, r, col)
			if boss:
				# Coroa do chefe
				draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 6), c + Vector2(-9, -5), c + Vector2(-4, 0), c + Vector2(0, -8), c + Vector2(4, 0), c + Vector2(9, -5), c + Vector2(9, 6)]), Color.WHITE)
