class_name StoryMap
extends Control
## Mapa da história: os atos lado a lado, com o caminho dos confrontos passando por eles.
## Arraste (ou a roda do mouse) para andar; tocar num ponto mostra quem está lá. Lê tudo de
## `Story`. Com `assets/story/act_<n>.png` (n a partir de 1), o desenho vira o fundo do ato.

signal play_requested(index: int)
signal lobby_requested
signal power_requested

const ACT_W: float = 980.0
const INFO_H: float = 168.0

var profile: PlayerProfile
var _scroll: ScrollContainer
var _land: _Land
var _points: Array[_Point] = []
var _me: Portrait
var _picked: int = 0
var _faces: HBoxContainer
var _title: Label
var _about: Label
var _prize: Label
var _play: Button
var _progress: Label
var _power: Button


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	_scroll = ScrollContainer.new()
	_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_bottom = -INFO_H
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_land = _Land.new()
	_land.custom_minimum_size = Vector2(ACT_W * Story.ACTS.size(), 0)
	_land.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_land)
	for i: int in Story.total():
		var p := _Point.new(i)
		p.pressed.connect(_pick.bind(i))
		_land.add_child(p)
		_points.append(p)
	_me = Portrait.new(84)
	_land.add_child(_me)
	_land.resized.connect(_place_points)

	var top := HBoxContainer.new()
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
	_progress = UiKit.label("", 18)
	chip.add_child(_progress)
	_power = UiKit.paint(UiKit.button("", func() -> void: power_requested.emit(), Vector2(270, 50)), UiKit.PURPLE)
	top.add_child(_power)

	var info := UiKit.panel(UiKit.PANEL, 0, 18)
	info.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	info.offset_top = -INFO_H
	add_child(info)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	info.add_child(row)
	_faces = HBoxContainer.new()
	_faces.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_faces)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	_title = UiKit.label("", 27, UiKit.YELLOW)
	texts.add_child(_title)
	_about = UiKit.text("", 17, 560, UiKit.TEXT)
	texts.add_child(_about)
	_prize = UiKit.label("", 16, Color("d8b4fe"))
	texts.add_child(_prize)
	_play = UiKit.primary(UiKit.button("Jogar", func() -> void: play_requested.emit(_picked), Vector2(250, 76)))
	_play.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_play)


func open(p_profile: PlayerProfile) -> void:
	profile = p_profile
	visible = true
	_me.set_look(profile.look())
	refresh()
	_pick(mini(profile.story_step, Story.total() - 1))
	await get_tree().process_frame # o tamanho do mapa só existe depois de aparecer
	_place_points()
	_scroll.scroll_horizontal = int(_points[_picked].position.x - size.x * 0.5)


func refresh() -> void:
	if profile == null:
		return
	_progress.text = "%d de %d vitórias" % [profile.story_step, Story.total()]
	_power.text = "Poder: %s" % CardLibrary.get_card(profile.power).title
	for i: int in _points.size():
		_points[i].step = profile.story_step
		_points[i].picked = i == _picked
	_land.reached = profile.story_step
	_land.queue_redraw()


func _place_points() -> void:
	var at := PackedVector2Array()
	var h: float = _land.size.y
	for i: int in _points.size():
		var where: Dictionary = Story.locate(i)
		var n: int = (Story.ACTS[where["act"]]["fights"] as Array).size()
		# O caminho sobe e desce, e o chefe fica sempre no alto, no fim do ato
		var x: float = ACT_W * (int(where["act"]) + (int(where["fight"]) + 0.75) / float(n + 0.4))
		var y: float = h * (0.5 if where["boss"] else 0.76 if int(where["fight"]) % 2 == 0 else 0.6)
		at.append(Vector2(x, y))
		_points[i].position = at[i] - _points[i].size * 0.5
	_land.points = at
	_land.queue_redraw()
	if profile != null:
		var here: int = mini(profile.story_step, _points.size() - 1)
		_me.position = at[here] + Vector2(-42, -128 if Story.locate(here)["boss"] else -114)


func _pick(i: int) -> void:
	_picked = i
	refresh()
	var act: Dictionary = Story.act_of(i)
	var f: Dictionary = Story.fight(i)
	var open_now: bool = i <= profile.story_step
	UiKit.clear(_faces)
	for id: String in f["rivals"]:
		var p := Portrait.new(124)
		_faces.add_child(p)
		p.set_look(Story.look_of(id, profile.character))
	_title.text = Story.title_of(i)
	var note: String = String(Story.PEOPLE[f["rivals"][0]]["about"])
	if f.has("partner"):
		note = "Final em dupla: você e %s contra a dupla campeã nacional." % Story.PEOPLE[f["partner"]]["name"]
	_about.text = note
	_prize.text = "%s  •  %s" % [act["name"], "Chefe  •  Vença e ganhe o poder %s" % CardLibrary.get_card(f["power"]).title if f.has("power") else "%d bolas de cada lado + a 8" % int(f["balls"])]
	# Até a 1.0 dá para abrir qualquer confronto, para testar; o progresso só anda na ordem
	_play.disabled = not open_now and not Unlocks.all_open
	_play.text = "Jogar" if i == profile.story_step else "De novo" if open_now else "Testar" if Unlocks.all_open else "Trancado"


func _input(event: InputEvent) -> void:
	# No computador, arrastar com o mouse também anda pelo mapa (no toque o ScrollContainer já faz)
	if is_visible_in_tree() and event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION \
			and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT and _scroll.get_global_rect().has_point((event as InputEventMouseMotion).position):
		_scroll.scroll_horizontal -= int((event as InputEventMouseMotion).relative.x)


## O chão do mapa: um fundo por ato, o nome dele e a trilha.
class _Land extends Control:
	var points := PackedVector2Array()
	var reached: int = 0
	var _art: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		for i: int in Story.ACTS.size():
			var path: String = "res://assets/story/act_%d.png" % (i + 1)
			if ResourceLoader.exists(path):
				_art[i] = load(path)

	func _draw() -> void:
		for i: int in Story.ACTS.size():
			var act: Dictionary = Story.ACTS[i]
			var area := Rect2(ACT_W * i, 0, ACT_W, size.y)
			var c: Color = act["color"]
			if _art.has(i):
				draw_texture_rect(_art[i], area, false)
			else:
				var next: Color = Story.ACTS[mini(i + 1, Story.ACTS.size() - 1)]["color"]
				draw_polygon(PackedVector2Array([area.position, area.position + Vector2(ACT_W, 0), area.end, area.end - Vector2(ACT_W, 0)]),
					PackedColorArray([c.darkened(0.72), next.darkened(0.72), next.darkened(0.35), c.darkened(0.35)]))
				_scenery(i, area, c)
			var f: Font = UiKit.font(900)
			var at := Vector2(area.position.x + 48.0, 128.0)
			draw_string_outline(f, at, "ATO %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, UiKit.OUTLINE)
			draw_string(f, at, "ATO %d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiKit.YELLOW)
			draw_string_outline(f, at + Vector2(0, 46), String(act["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, 14, UiKit.OUTLINE)
			draw_string(f, at + Vector2(0, 46), String(act["name"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color.WHITE)
			draw_string_outline(f, at + Vector2(0, 74), act["place"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, UiKit.OUTLINE)
			draw_string(f, at + Vector2(0, 74), act["place"], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, c.lightened(0.55))
		for i: int in range(1, points.size()):
			var done: bool = i <= reached
			draw_line(points[i - 1], points[i], UiKit.OUTLINE, 14.0, true)
			if done:
				draw_line(points[i - 1], points[i], UiKit.ORANGE, 7.0, true)
			else:
				draw_dashed_line(points[i - 1], points[i], Color(1, 1, 1, 0.55), 5.0, 14.0)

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
					var p := Vector2(x0 + rng.randf() * ACT_W, rng.randf() * h)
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
					draw_circle(Vector2(x0 + rng.randf() * ACT_W, rng.randf() * h), rng.randf_range(1.5, 4.0), Color(1.0, 0.6, 0.2, 0.6))
			_: # estrelas, nebulosa e o buraco negro no fim
				for i: int in 130:
					draw_circle(Vector2(x0 + rng.randf() * ACT_W, rng.randf() * h), rng.randf_range(0.8, 2.6), Color(1, 1, 1, rng.randf_range(0.3, 0.9)))
				for i: int in 7:
					draw_circle(Vector2(x0 + rng.randf() * ACT_W, rng.randf() * h), rng.randf_range(70, 150), Color(0.9, 0.7, 0.3, 0.04) if i % 2 == 0 else Color(0.6, 0.3, 1.0, 0.08))
				var hole := Vector2(x0 + ACT_W - 190.0, h * 0.5)
				for i: int in 8:
					draw_arc(hole, 74.0 + i * 9.0, 0, TAU, 60, Color(1.0, 0.75, 0.4, 0.42 - i * 0.05), 7.0, true)
				draw_circle(hole, 72.0, Color(0, 0, 0, 0.85))


## Um confronto no mapa: vencido, o próximo (pulsando) ou ainda trancado.
class _Point extends Button:
	var step: int = 0
	var picked: bool = false
	var _index: int
	var _boss: bool
	var _time: float = 0.0

	func _init(index: int) -> void:
		_index = index
		_boss = Story.locate(index)["boss"]
		size = Vector2.ONE * (100.0 if _boss else 74.0)
		custom_minimum_size = size
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = Story.title_of(index)
		for s: String in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		GameIcon.texture("crown")

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = 38.0 if _boss else 26.0
		if _index == step:
			r += sin(_time * 4.0) * 2.5
		var color: Color = UiKit.SUCCESS if _index < step else UiKit.ORANGE if _index == step else UiKit.GRAY
		draw_circle(c, r + 7.0, Color.WHITE if picked or is_hovered() else UiKit.OUTLINE, true, -1.0, true)
		draw_circle(c, r + 2.0, UiKit.OUTLINE, true, -1.0, true)
		draw_circle(c, r, color, true, -1.0, true)
		if _boss:
			GameIcon.draw_icon(self, "crown", Rect2(c - Vector2(25, 27), Vector2(50, 50)), GameIcon.GOLD if _index > step else Color.WHITE)
			return
		var f: Font = UiKit.text_font(700)
		var t: String = str(int(Story.locate(_index)["fight"]) + 1)
		var w: float = f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(f, c + Vector2(-w * 0.5, 9), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color.WHITE)
