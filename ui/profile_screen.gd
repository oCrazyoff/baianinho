class_name ProfileScreen
extends Control
## O perfil: quem você é, à esquerda, e o que já fez, à direita. Abre no card do nome, no menu. Os números
## saem de `PlayerStats` (contados desde `since`) e a coleção, do próprio progresso.
## Três abas: estatísticas, conquistas (`Achievements`) e títulos, com a reputação (`Reputation`, `Titles`).

signal customize_requested
signal changed ## trocou o título ou viu as novidades

enum Tab { STATS, ACHIEVEMENTS, TITLES }

const WIDTH: float = 868.0 # da parte das estatísticas
const GAP: int = 12
const TAB_NAMES: Array[String] = ["Estatísticas", "Conquistas", "Títulos"]

var profile: PlayerProfile
var _dim: Control
var _portrait: Portrait
var _name: Label
var _level: Label
var _xp: ProgressBar
var _xp_text: Label
var _title: Label
var _since: Label
var _tab: Tab = Tab.STATS
var _tabs: Array[Button] = []
var _page: VBoxContainer


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var w := UiKit.window(0.78, GAP)
	_dim = w["dim"]
	add_child(_dim)
	var box: VBoxContainer = w["box"]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	box.add_child(head)
	head.add_child(UiKit.header("Seu perfil", "crown", false))
	for i: int in TAB_NAMES.size():
		var b := UiKit.button(TAB_NAMES[i], _open_tab.bind(i), Vector2(170, 52))
		_tabs.append(b)
		head.add_child(b)
	_since = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_since.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_since.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_since)
	head.add_child(UiKit.primary(UiKit.button("Pronto", close, Vector2(160, 52))))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	box.add_child(cols)
	cols.add_child(_build_player())
	_page = VBoxContainer.new()
	_page.custom_minimum_size.x = WIDTH
	_page.add_theme_constant_override("separation", GAP)
	cols.add_child(_page)


func _build_player() -> Control:
	var card := UiKit.panel(UiKit.PANEL_DARK, 14, 16)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)
	_portrait = Portrait.new(256, true)
	col.add_child(_portrait)
	_name = UiKit.label("", UiKit.H2)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.custom_minimum_size.x = 256
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_name)
	_title = UiKit.label("", UiKit.BODY, UiKit.YELLOW)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	var level_row := HBoxContainer.new()
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.add_theme_constant_override("separation", 8)
	col.add_child(level_row)
	var crown := GameIcon.new("crown", GameIcon.GOLD)
	crown.custom_minimum_size = Vector2(30, 30)
	level_row.add_child(crown)
	_level = UiKit.label("", UiKit.H3, UiKit.YELLOW)
	level_row.add_child(_level)
	_xp = _bar(0.0, 14)
	_xp.custom_minimum_size.x = 256
	col.add_child(_xp)
	_xp_text = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_xp_text)
	col.add_child(UiKit.paint(UiKit.button("Personalizar", func() -> void:
		close()
		customize_requested.emit(), Vector2(256, 54)), UiKit.BLUE))
	return card


## Abre nas conquistas quando há novidade para ver.
func open() -> void:
	_tab = Tab.ACHIEVEMENTS if profile.awards_unseen > 0 else Tab.STATS
	_refresh()
	_dim.visible = true
	if profile.awards_unseen > 0:
		profile.awards_unseen = 0
		profile.save()
		changed.emit()


func _open_tab(tab: Tab) -> void:
	_tab = tab
	_refresh()


func close() -> void:
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func _refresh() -> void:
	for i: int in _tabs.size():
		UiKit.tab(_tabs[i], i == _tab)
	_title.text = Titles.text(Titles.worn(profile))
	_title.visible = _title.text != ""
	_portrait.set_look(profile.look())
	_name.text = profile.name
	_level.text = "Nível %d" % profile.level
	_xp.max_value = profile.xp_to_next()
	_xp.value = profile.xp
	_xp_text.text = "%d de %d XP para o próximo" % [profile.xp, profile.xp_to_next()]
	_since.text = ""
	UiKit.clear(_page)
	match _tab:
		Tab.STATS:
			_fill_stats()
		Tab.ACHIEVEMENTS:
			_fill_achievements()
		Tab.TITLES:
			_fill_titles()


func _fill_stats() -> void:
	var s: PlayerStats = profile.stats
	var day: PackedStringArray = s.since.split("-")
	if day.size() == 3:
		_since.text = "Contadas desde %s/%s/%s" % [day[2], day[1], day[0]]
	_row([
		_big("Vitórias", str(s.count("wins")), UiKit.YELLOW),
		_big("Partidas", str(s.count("matches"))),
		_big("Aproveitamento", _percent(s.percent("wins", "matches"))),
		_big("Tempo de jogo", _time(s.count("seconds"))),
	])
	_row([
		_favorite("Carta favorita", s.favorite_card()),
		_favorite("Poder favorito", s.favorite_power()),
		_list("Cartas", [
			["Cartas usadas", str(s.cards_used())],
			["Poderes usados", str(s.powers_used())],
			["Cartas roubadas", str(s.count("cards_stolen"))],
			["Ataques segurados", str(s.count("attacks_stopped"))],
		]),
	])
	var items: Array[Dictionary] = ShopCatalog.on_display()
	_row([
		_list("Na mesa", [
			["Bolas encaçapadas", str(s.count("balls"))],
			["Tacadas certeiras", _percent(s.percent("hits", "shots"))],
			["Mais bolas seguidas", str(s.count("best_run"))],
			["Faltas", str(s.count("fouls"))],
			["Tacadas de ouro", str(s.count("golden_wins"))],
		]),
		_list("Vitórias", [
			["História", _won(s, "story")],
			["Contra bots", _won(s, "bots")],
			["Campeonato", _won(s, "cup")],
			["Online", _won(s, "online")],
			["Mais vitórias seguidas", str(s.count("best_streak"))],
		]),
		_list("Coleção", [
			["História", _of(mini(profile.story_step, Story.playable()), Story.playable())],
			["Cartas", _of(profile.cards().size(), Story.cards_at(Story.playable()).size())],
			["Poderes", _of(profile.powers().size(), Story.powers_at(Story.playable()).size())],
			["Itens da loja", _of(items.filter(func(it: Dictionary) -> bool: return it["id"] in profile.owned_items).size(), items.size())],
			["Taças de campeão", str(s.count("cups"))],
		]),
	])


func _fill_achievements() -> void:
	_since.text = _of(profile.achievements.size(), Achievements.LIST.size())
	var grid := _scroll_grid(2)
	for a: Dictionary in Achievements.LIST:
		grid.add_child(_achievement(a))


## O nome, o que falta e o título que dá. A de um ato que a pessoa ainda não alcançou fica em segredo.
func _achievement(a: Dictionary) -> Control:
	var done: bool = profile.achievements.has(a["id"])
	var secret: bool = not done and Achievements.is_secret(profile, a)
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	p.mouse_filter = Control.MOUSE_FILTER_PASS # arrastar em cima dela rola a lista
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if done:
		(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.ORANGE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var icon := GameIcon.new("lock" if secret else "trophy", GameIcon.GOLD if done else UiKit.GRAY.lightened(0.25))
	icon.custom_minimum_size = Vector2(46, 46)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var called := UiKit.label("Em segredo" if secret else a["name"], UiKit.BODY, UiKit.YELLOW if done else UiKit.TEXT)
	called.add_theme_font_override("font", UiKit.font(700))
	col.add_child(called)
	var about := UiKit.text("Continue a história para descobrir" if secret else a["text"], UiKit.BODY, 0, UiKit.SOFT)
	col.add_child(about)
	if not secret:
		col.add_child(UiKit.label("Título: %s" % a["title"], UiKit.BODY, UiKit.TEXT if done else UiKit.SOFT))
	if done or secret:
		return p
	var bar_row := HBoxContainer.new()
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_theme_constant_override("separation", 10)
	col.add_child(bar_row)
	bar_row.add_child(_bar(Achievements.progress(profile, a), 10))
	bar_row.add_child(UiKit.label("%d/%d" % [mini(Achievements.value(profile, a["stat"]), a["goal"]), a["goal"]], UiKit.SMALL, UiKit.SOFT))
	return p


func _fill_titles() -> void:
	_page.add_child(_reputation())
	var ids: Array[String] = Titles.owned(profile)
	if ids.is_empty():
		_page.add_child(UiKit.text("Vença o primeiro adversário da história ou cumpra uma conquista para ganhar um título.", UiKit.BODY, WIDTH, UiKit.SOFT))
		return
	_page.add_child(UiKit.label("Escolha o título que aparece embaixo do seu nome", UiKit.BODY, UiKit.SOFT))
	var grid := _scroll_grid(3)
	if Reputation.level(profile) > 0:
		grid.add_child(_title_button("", "Seguir a reputação"))
	for id: String in ids:
		grid.add_child(_title_button(id, Titles.text(id)))


func _title_button(id: String, called: String) -> Button:
	var on: bool = profile.title == id
	var b := UiKit.choice(UiKit.button(called, func() -> void:
		profile.title = id
		profile.save()
		_refresh()
		changed.emit(), Vector2(0, 54)), on)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", UiKit.BODY)
	return b


## O nível de agora, a barra até o próximo e como subir.
func _reputation() -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 14)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var goal: Dictionary = Reputation.next(profile)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	col.add_child(head)
	var icon := GameIcon.new("crown", GameIcon.GOLD)
	icon.custom_minimum_size = Vector2(44, 44)
	head.add_child(icon)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_theme_constant_override("separation", 0)
	head.add_child(names)
	names.add_child(UiKit.label("Sua reputação", UiKit.BODY, UiKit.SOFT))
	names.add_child(UiKit.label(Reputation.LEVELS[Reputation.level(profile)]["name"], UiKit.H2, UiKit.YELLOW))
	var points: int = Reputation.points(profile)
	head.add_child(UiKit.label("%d pontos" % points if goal.is_empty() else "%d de %d" % [points, goal["points"]], UiKit.H3))
	col.add_child(_bar(Reputation.progress(profile), 16))
	col.add_child(UiKit.label("Você chegou ao topo" if goal.is_empty() else "Próximo título: %s. Vença na história para subir" % goal["name"], UiKit.BODY, UiKit.SOFT))
	return p


# --- peças ------------------------------------------------------------------------------

func _row(parts: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL if parts.size() == 3 else Control.SIZE_FILL # preenche até o pé do card do lado
	_page.add_child(row)
	for p: Control in parts:
		p.custom_minimum_size.x = (WIDTH - GAP * (parts.size() - 1)) / parts.size()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)


## Barrinha de 0 a 1.
func _bar(part: float, tall: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size.y = tall
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = part
	for look: Array in [["background", UiKit.OUTLINE], ["fill", UiKit.BLUE.lightened(0.15)]]:
		var sb := UiKit.flat(look[1], tall / 2)
		bar.add_theme_stylebox_override(look[0], sb)
	return bar


## Grade que rola, do tamanho que sobrar na página.
func _scroll_grid(columns: int) -> GridContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = WIDTH
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_page.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["h_separation", "v_separation"]:
		grid.add_theme_constant_override(side, GAP)
	scroll.add_child(grid)
	return grid


## Número grande com o nome embaixo.
func _big(title: String, value: String, color: Color = UiKit.TEXT) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	for line: Array in [[value, UiKit.H1, color], [title, UiKit.BODY, UiKit.SOFT]]:
		var l := UiKit.label(line[0], line[1], line[2])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	return p


## Título e linhas "nome ... valor".
func _list(title: String, lines: Array) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 14)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	p.add_child(col)
	col.add_child(UiKit.label(title, UiKit.BODY, UiKit.YELLOW))
	for line: Array in lines:
		var row := HBoxContainer.new()
		col.add_child(row)
		var l := UiKit.label(line[0], UiKit.BODY, UiKit.SOFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UiKit.label(line[1], UiKit.BODY))
	return p


## A carta ou o poder mais usado, com o desenho. `fav` vazio = ainda não usou nenhum.
func _favorite(title: String, fav: Dictionary) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 14)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	col.add_child(UiKit.label(title, UiKit.BODY, UiKit.YELLOW))
	if fav.is_empty():
		var none := UiKit.text("Jogue uma partida no modo Caótico para descobrir", UiKit.BODY, 0, UiKit.SOFT)
		none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(none)
		return p
	var card: CardData = CardLibrary.get_card(fav["id"])
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var art: Control = CardView.art_view(card.id, 96)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var called := UiKit.text(card.title, UiKit.H3, 0)
	called.add_theme_font_override("font", UiKit.font(700))
	texts.add_child(called)
	texts.add_child(UiKit.label("usou 1 vez" if int(fav["uses"]) == 1 else "usou %d vezes" % fav["uses"], UiKit.BODY, UiKit.SOFT))
	return p


static func _percent(value: int) -> String:
	return "–" if value < 0 else "%d%%" % value


static func _of(have: int, total: int) -> String:
	return "%d de %d" % [have, total]


static func _won(s: PlayerStats, mode: String) -> String:
	return _of(s.count(mode + "_wins"), s.count(mode + "_matches"))


static func _time(seconds: int) -> String:
	var minutes: int = seconds / 60
	return "%d min" % minutes if minutes < 60 else "%d h %02d" % [minutes / 60, minutes % 60]
