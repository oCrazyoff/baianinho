class_name ProfileScreen
extends Control
## O perfil: quem você é, à esquerda, e o que já fez, à direita. Abre no card do nome, no menu. Os números
## saem de `PlayerStats` (contados desde `since`) e a coleção, do próprio progresso.
## As conquistas e os títulos ainda não aparecem: veja `Achievements`.

signal customize_requested

const WIDTH: float = 868.0 # da parte das estatísticas
const GAP: int = 12

var profile: PlayerProfile
var _dim: Control
var _portrait: Portrait
var _name: Label
var _level: Label
var _xp: ProgressBar
var _xp_text: Label
var _since: Label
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
	head.add_child(UiKit.title_chip("Seu perfil"))
	_since = UiKit.label("", 17, UiKit.SOFT)
	_since.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_name = UiKit.label("", 24)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.custom_minimum_size.x = 256
	_name.clip_text = true
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_name)
	var level_row := HBoxContainer.new()
	level_row.alignment = BoxContainer.ALIGNMENT_CENTER
	level_row.add_theme_constant_override("separation", 8)
	col.add_child(level_row)
	var crown := GameIcon.new("crown", GameIcon.GOLD)
	crown.custom_minimum_size = Vector2(30, 30)
	level_row.add_child(crown)
	_level = UiKit.label("", 21, UiKit.YELLOW)
	level_row.add_child(_level)
	_xp = ProgressBar.new()
	_xp.custom_minimum_size = Vector2(256, 14)
	_xp.show_percentage = false
	for part: Array in [["background", Color("12121c")], ["fill", UiKit.BLUE.lightened(0.15)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = part[1]
		sb.set_corner_radius_all(7)
		_xp.add_theme_stylebox_override(part[0], sb)
	col.add_child(_xp)
	_xp_text = UiKit.label("", 16, UiKit.SOFT)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_xp_text)
	col.add_child(UiKit.paint(UiKit.button("Personalizar", func() -> void:
		close()
		customize_requested.emit(), Vector2(256, 54)), UiKit.BLUE))
	return card


func open() -> void:
	_refresh()
	_dim.visible = true


func close() -> void:
	_dim.visible = false


func is_open() -> bool:
	return _dim.visible


func _refresh() -> void:
	var s: PlayerStats = profile.stats
	_portrait.set_look(profile.look())
	_name.text = profile.name
	_level.text = "Nível %d" % profile.level
	_xp.max_value = profile.xp_to_next()
	_xp.value = profile.xp
	_xp_text.text = "%d de %d XP para o próximo" % [profile.xp, profile.xp_to_next()]
	var day: PackedStringArray = s.since.split("-")
	_since.text = "Partidas, bolas e cartas contadas desde %s/%s/%s" % [day[2], day[1], day[0]] if day.size() == 3 else ""

	UiKit.clear(_page)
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


## Número grande com o nome embaixo.
func _big(title: String, value: String, color: Color = UiKit.TEXT) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 10)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	p.add_child(col)
	for line: Array in [[value, 34, color], [title, 16, UiKit.SOFT]]:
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
	col.add_child(UiKit.label(title, 18, UiKit.YELLOW))
	for line: Array in lines:
		var row := HBoxContainer.new()
		col.add_child(row)
		var l := UiKit.label(line[0], 16, UiKit.SOFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(UiKit.label(line[1], 17))
	return p


## A carta ou o poder mais usado, com o desenho. `fav` vazio = ainda não usou nenhum.
func _favorite(title: String, fav: Dictionary) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 14)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	col.add_child(UiKit.label(title, 18, UiKit.YELLOW))
	if fav.is_empty():
		var none := UiKit.text("Jogue uma partida no modo Caótico para descobrir", 16, 0, UiKit.SOFT)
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
	var called := UiKit.text(card.title, 19, 0)
	called.add_theme_font_override("font", UiKit.font(700))
	texts.add_child(called)
	texts.add_child(UiKit.label("usou 1 vez" if int(fav["uses"]) == 1 else "usou %d vezes" % fav["uses"], 16, UiKit.SOFT))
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
