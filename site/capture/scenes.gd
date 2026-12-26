extends SceneTree
## Ferramenta de desenvolvimento: grava as cenas da página de apresentação, com um bot parado e a mesa arrumada.
##   Godot --path . --resolution 1280x720 --fixed-fps 30 --write-movie <pasta>/<cena>.avi --script <caminho completo>/site/capture/scenes.gd -- cena=<nome> out=<pasta>
## Cenas: as funções _c_*. "mapas" e "telas" salvam fotos em <pasta>/still_*.png (sem --write-movie).
## A cena começa no quadro do "MARK inicio" do console; antes dele o filme mostra o menu.
var _main: Node
var _s: MatchState
var _t: TableView
var _hud: Hud
var _scene := "quebra"
var _out := "user://"
var _rng := RandomNumberGenerator.new()

var _solid_cam: Camera3D

## Ninguém transparente: a câmera do jogo não é a que está filmando.
func _solid() -> void:
	if not is_instance_valid(_solid_cam): return
	_solid_cam.make_current()
	for ch: ChibiCharacter in _main.get("_characters"):
		ch.update_fade(_solid_cam, PackedVector2Array(), 0.0, false, 10.0)

func _initialize() -> void:
	RenderingServer.frame_pre_draw.connect(_solid)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("cena="): _scene = a.trim_prefix("cena=")
		if a.begins_with("out="): _out = a.trim_prefix("out=")
	_go()

func _wait(x: float) -> void:
	for i in int(x * 30.0): await process_frame

func _mark(n: String) -> void:
	print("MARK ", n, " ", Engine.get_process_frames())

func _shot(n: String) -> void:
	for i in 3: await process_frame
	root.get_viewport().get_texture().get_image().save_png(_out.path_join("still_%s.png" % n))
	print("still ", n)

func _only(places: Dictionary) -> void:
	for b: SimBall in _s.balls:
		b.pocketed = not places.has(b.id)
		b.stop()
		if places.has(b.id): b.pos = places[b.id]
	_t.sync_balls(_s.balls)

func _deal(hand: Array[String], chalk: int = 5) -> void:
	_s.card_slots[0]["hand"] = hand
	_s.card_slots[0]["chalk"] = chalk
	_main.call("_refresh_hand")

func _play(i: int, pocket: int = -1, balls: Array[int] = []) -> void:
	_main.call("_on_card_play", i, pocket, -1, balls)

func _aim_to(angle: float, secs: float) -> void:
	var aim: AimController = _main.get("_aim")
	var from: float = aim.angle
	var t := 0.0
	while t < 1.0:
		t = minf(t + root.get_process_delta_time() / secs, 1.0)
		aim.call("_set_angle", lerp_angle(from, angle, smoothstep(0.0, 1.0, t)))
		await process_frame

func _strike(power: float) -> void:
	var aim: AimController = _main.get("_aim")
	var t := 0.0
	while t < 1.0:
		t = minf(t + root.get_process_delta_time() / 0.7, 1.0)
		aim.set_external_power(power * smoothstep(0.0, 1.0, t))
		await process_frame
	await _wait(0.12)
	aim.release_power()

func _match(mode: String, map: String, cards: bool = true) -> void:
	var p: PlayerProfile = _main.get("profile")
	p.cards_on = cards
	p.map = map
	RenderingServer.render_loop_enabled = false
	_main.call("_start_match", mode, 1)
	await _wait(0.5)
	_s = _main.get("state")
	_t = _main.get("_table")

func _mine() -> void:
	_s.is_break = false
	_s.specials.clear()
	_s.ownerless.clear()
	_s.turn_index = 0
	_s.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	_t.set_specials(_s.specials, _s.ownerless)
	_s.card_slots[1]["hand"] = [] as Array[String]
	_s.card_slots[1]["chalk"] = 0
	_main.call("_begin_turn")
	await _wait(3.0)
	_s.modifiers.clear()
	_s.card_slots[1]["hand"] = [] as Array[String]
	_s.card_slots[1]["chalk"] = 0
	_main.call("_refresh_cards")

func _best() -> Dictionary:
	return BotPlayer.choose_shot(_s.clone(), 2, _rng)

func _show() -> void:
	RenderingServer.render_loop_enabled = true
	_mark("inicio")

func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_rng.seed = 7
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.0)
	_hud = _main.get("_hud")
	var p: PlayerProfile = _main.get("profile")
	p.name = "Jogador"
	p.level = 8
	p.coins = 530
	p.story_step = 3
	p.cards_seen = 99
	_hud.refresh_profile()
	_hud.refresh_modes()
	Titles.collect(p)
	for b in AudioServer.bus_count: print("bus ", AudioServer.get_bus_name(b))
	var m := AudioServer.get_bus_index("Music")
	if m >= 0: AudioServer.set_bus_mute(m, true)
	await call("_c_" + _scene)
	_mark("fim")
	quit(0)

func _c_quebra() -> void:
	await _match("vs_bot", "neon")
	_s.turn_index = 0
	_s.specials.clear()
	_t.set_specials(_s.specials, _s.ownerless)
	_main.call("_begin_turn")
	await _wait(3.0)
	_deal(["long_aim", "turbo", "magnet"], 2)
	_show()
	await _wait(0.6)
	await _strike(1.0)
	await _wait(4.5)

func _c_meteoro() -> void:
	await _match("vs_bot", "neon")
	await _mine()
	_only({0: Vector2(-0.45, 0.1), 1: Vector2(0.35, 0.05), 2: Vector2(0.55, -0.15), 5: Vector2(0.6, 0.2), 9: Vector2(0.2, 0.35), 10: Vector2(0.9, 0.1), 8: Vector2(0.0, -0.35), 12: Vector2(-0.2, -0.4)})
	_deal(["meteor", "turbo", "chalk_shield"])
	await _wait(0.6)
	_show()
	await _wait(0.8)
	_play(0, -1, [1] as Array[int])
	await _wait(2.4)
	await _aim_to((_s.ball(1).pos - _s.ball(0).pos).angle(), 0.8)
	await _strike(0.6)
	await _wait(4.5)

func _c_ima() -> void:
	await _match("vs_bot", "beach")
	await _mine()
	_only({0: Vector2(-0.6, 0.25), 3: Vector2(0.72, -0.36), 9: Vector2(-0.1, 0.0), 10: Vector2(0.1, -0.1), 11: Vector2(0.0, 0.2), 8: Vector2(0.5, 0.3), 2: Vector2(0.3, 0.42)})
	_deal(["magnet", "long_aim", "recycle"])
	await _wait(0.6)
	_show()
	await _wait(0.8)
	_play(0, -1, [3] as Array[int])
	await _wait(1.6)
	await _strike(0.65)
	await _wait(4.5)

func _c_gigante() -> void:
	await _match("vs_bot", "cabin")
	await _mine()
	_only({0: Vector2(-0.4, 0.0), 1: Vector2(0.55, -0.2), 4: Vector2(0.75, -0.15), 6: Vector2(0.6, -0.4), 9: Vector2(0.2, 0.35), 10: Vector2(0.9, 0.2), 8: Vector2(-0.1, -0.35)})
	var pk: int = 0
	var pockets: Array[Vector2] = SimTable.pockets()
	for i in pockets.size():
		if pockets[i].x > pockets[pk].x or (pockets[i].x == pockets[pk].x and pockets[i].y < pockets[pk].y): pk = i
	_deal(["giant_pocket", "turbo", "mirror"])
	await _wait(0.6)
	_show()
	await _wait(0.6)
	_play(0, pk)
	await _wait(2.4)
	var b: Dictionary = _best()
	await _aim_to(b["angle"], 0.8)
	await _strike(maxf(b["power"], 0.5))
	await _wait(4.5)

func _power(id: String) -> void:
	_s.card_slots[0]["power"] = id
	_s.card_slots[0]["charge"] = 100
	_main.call("_refresh_hand")
	_main.call("_refresh_cards")

func _c_corte() -> void:
	await _match("vs_bot", "future")
	await _mine()
	_only({0: Vector2(-0.5, 0.0), 1: Vector2(0.1, 0.0), 2: Vector2(0.5, -0.3), 9: Vector2(0.3, 0.35), 10: Vector2(0.8, 0.1), 8: Vector2(0.9, -0.4)})
	_deal(["turbo", "long_aim", "mirror"], 3)
	_power("samurai_cut")
	await _wait(0.6)
	_show()
	await _wait(0.8)
	_main.call("_use_power")
	await _wait(3.4)
	await _aim_to(0.0, 0.3)
	await _strike(0.45)
	await _wait(5.0)

func _c_redemoinho() -> void:
	await _match("vs_bot", "neon")
	await _mine()
	_only({0: Vector2(-0.5, 0.1), 1: Vector2(0.1, 0.0), 2: Vector2(0.3, -0.2), 3: Vector2(-0.2, 0.25), 5: Vector2(0.5, 0.15), 9: Vector2(0.2, 0.35), 10: Vector2(0.75, 0.05), 11: Vector2(-0.7, -0.3), 8: Vector2(0.0, -0.35)})
	_deal(["turbo", "long_aim", "mirror"], 3)
	_power("whirlpool")
	_main.call("_toggle_view")
	await _wait(1.6)
	_show()
	await _wait(0.6)
	_main.call("_use_power")
	await _wait(6.0)

func _c_torta() -> void:
	await _match("vs_bot", "beach")
	await _mine()
	var pockets: Array[Vector2] = SimTable.pockets()
	var pk := Vector2.ZERO
	for q in pockets:
		if q.x > 0.5 and q.y < 0.0: pk = q
	_s.specials = {1: "tilt", 10: "tilt"}
	var spot := pk - Vector2(0.17, -0.17)
	var cue := spot - (pk - spot).normalized() * 0.55
	_only({0: cue, 1: spot, 2: Vector2(-0.15, 0.4), 3: Vector2(-0.4, -0.2), 5: Vector2(0.5, 0.3), 9: Vector2(0.2, 0.4), 10: Vector2(-0.6, 0.3), 11: Vector2(-0.7, -0.3), 12: Vector2(0.45, 0.1), 8: Vector2(-0.1, -0.3), 13: Vector2(0.1, -0.1)})
	_t.set_specials(_s.specials, _s.ownerless)
	_deal(["turbo", "long_aim", "mirror"], 3)
	await _wait(0.6)
	var b: Dictionary = _best()
	_show()
	await _wait(0.5)
	await _aim_to((_s.ball(1).pos - _s.ball(0).pos).angle(), 0.8)
	await _strike(0.55)
	await _wait(5.0)

func _c_zumbis() -> void:
	await _match("vs_bot", "cabin")
	await _mine()
	_only({0: Vector2(-0.5, 0.0), 1: Vector2(0.1, 0.3), 2: Vector2(0.5, -0.3), 12: Vector2(0.8, 0.1), 8: Vector2(0.9, -0.4)})
	_deal(["living_dead", "long_aim", "mirror"])
	await _wait(0.6)
	_show()
	await _wait(0.8)
	_play(0)
	await _wait(4.5)

func _c_chuva() -> void:
	await _match("vs_bot", "future")
	await _mine()
	_only({0: Vector2(-0.6, 0.0), 1: Vector2(0.3, 0.3), 2: Vector2(0.5, -0.3), 3: Vector2(0.75, 0.25), 4: Vector2(0.1, -0.35), 5: Vector2(0.8, -0.1), 9: Vector2(0.2, 0.05), 10: Vector2(0.55, 0.1), 8: Vector2(-0.2, 0.35)})
	_deal(["cue_rain", "long_aim", "mirror"])
	await _wait(0.6)
	_show()
	await _wait(0.8)
	_play(0)
	await _wait(2.4)
	var b: Dictionary = _best()
	await _aim_to(b["angle"], 0.6)
	await _strike(0.7)
	await _wait(5.0)

func _c_dupla() -> void:
	await _match("2v2_bots", "neon")
	_s.turn_index = 1
	_s.is_break = false
	_s.specials.clear()
	_t.set_specials(_s.specials, _s.ownerless)
	for b: SimBall in _s.balls:
		if b.id > 0:
			b.pos = Vector2(_rng.randf_range(-0.8, 0.9), _rng.randf_range(-0.4, 0.4))
	_t.sync_balls(_s.balls)
	_main.call("_begin_turn")
	await _wait(1.0)
	_show()
	await _wait(9.0)

func _c_menu() -> void:
	_show()
	await _wait(4.0)

func _c_telas() -> void:
	_show()
	await _wait(1.0)
	await _shot("menu")
	_hud.call("_open_customize")
	_hud.call("_show_custom_page", 1)
	for f: int in 90: await process_frame
	await _shot("personalizar")
	_hud.get("_custom").visible = false
	_hud.open_shop(0)
	for f: int in 90: await process_frame
	await _shot("loja")
	_hud.shop.close()
	for id: String in ["neon", "beach", "cabin", "future"]:
		await _match("vs_bot", id)
		await _mine()
		for b: SimBall in _s.balls:
			if b.id > 0: b.pos = Vector2(_rng.randf_range(-0.6, 0.9), _rng.randf_range(-0.4, 0.4))
		_t.sync_balls(_s.balls)
		_deal(["meteor", "magnet", "mirror"], 4)
		RenderingServer.render_loop_enabled = true
		await _wait(0.5)
		await _shot("mapa_" + id)

## Fundo da abertura: a dupla jogando, sem HUD, com a câmera andando devagar em volta da mesa.
func _c_heroi() -> void:
	await _match("2v2_bots", "neon")
	_s.turn_index = 1
	_s.is_break = false
	_s.modifiers.clear()
	for sl: Dictionary in _s.card_slots:
		sl["hand"] = [] as Array[String]
		sl["chalk"] = 0
	_s.specials.clear()
	_t.set_specials(_s.specials, _s.ownerless)
	for b: SimBall in _s.balls:
		if b.id > 0: b.pos = Vector2(-0.75 + 0.115 * float(b.id), 0.36 * sin(float(b.id) * 2.4))
	_t.sync_balls(_s.balls)
	_main.call("_begin_turn")
	await _wait(4.6)
	for n: Node in root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
	_hud.visible = false
	var cam := Camera3D.new()
	root.add_child(cam)
	_solid_cam = cam
	cam.fov = 42.0
	cam.h_offset = -0.55
	cam.make_current()
	_show()
	for i in 300:
		cam.make_current()
		var a: float = lerpf(0.75, 1.15, float(i) / 300.0)
		var mid: Vector3 = TableView.to_world(Vector2.ZERO)
		cam.global_position = mid + Vector3(cos(a) * 2.5, 0.75, sin(a) * 2.5)
		cam.look_at(mid + Vector3(0, 0.18, 0), Vector3.UP)
		await process_frame

## Os quatro cenários sem HUD, com a mesa arrumada e a câmera de canto.
func _c_mapas() -> void:
	for id: String in ["neon", "beach", "cabin", "future"]:
		await _match("2v2_bots", id, false)
		_s.turn_index = 1
		_s.is_break = false
		for b: SimBall in _s.balls:
			if b.id > 0: b.pos = Vector2(-0.75 + 0.115 * float(b.id), 0.36 * sin(float(b.id) * 2.4))
		_t.sync_balls(_s.balls)
		_main.call("_begin_turn")
		await _wait(4.6)
		for n: Node in root.find_children("*", "CanvasLayer", true, false): (n as CanvasLayer).visible = false
		_hud.visible = false
		var cam := Camera3D.new()
		root.add_child(cam)
		_solid_cam = cam
		cam.fov = 46.0
		cam.make_current()
		var mid: Vector3 = TableView.to_world(Vector2.ZERO)
		cam.global_position = mid + Vector3(cos(1.05) * 2.45, 1.0, sin(1.05) * 2.45)
		cam.look_at(mid + Vector3(0, 0.12, 0), Vector3.UP)
		RenderingServer.render_loop_enabled = true
		await _wait(0.3)
		await _shot("lugar_" + id)
		cam.queue_free()
