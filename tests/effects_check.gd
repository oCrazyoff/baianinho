extends SceneTree
## Ferramenta de desenvolvimento: o painel dos efeitos ativos, com o mouse e com o dedo, sozinho e em
## dupla. Prints em user://effects_*.png. Rode com --resolution 1600x720 para a tela de um celular.
##   Godot --path . --resolution 1280x720 --script res://tests/effects_check.gd

var _main: Node
var _panel: EffectsPanel
var _bad: int = 0


func _initialize() -> void:
	_go()


func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "ERRO  ", what)
	_bad += int(not ok)


func _mouse(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	e.relative = Vector2.ONE
	Input.parse_input_event(e)
	await create_timer(0.7).timeout


func _finger(at: Vector2, to: Vector2 = Vector2.INF) -> void:
	for down: bool in [true, false]:
		if not down and to != Vector2.INF:
			var d := InputEventScreenDrag.new()
			d.position = root.get_final_transform() * to
			d.relative = to - at
			Input.parse_input_event(d)
			await create_timer(0.05).timeout
		var e := InputEventScreenTouch.new()
		e.position = root.get_final_transform() * (at if down or to == Vector2.INF else to)
		e.pressed = down
		Input.parse_input_event(e)
		await create_timer(0.1).timeout
	await create_timer(0.4).timeout


func _photo(shot: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://effects_%s.png" % shot)


## `mods`: [carta, em quem, tacadas, de quem].
func _put(mods: Array) -> void:
	var state: MatchState = _main.get("state")
	state.modifiers.clear()
	for m: Array in mods:
		CardSystem.add_modifier(state, m[0], m[1], m[2])
		state.modifiers[-1]["data"] = CardLibrary.get_card(m[0]).effect.new_data(state, m[1])
		state.modifiers[-1]["by"] = m[3]
	_main.call("_refresh_cards")
	await create_timer(0.8).timeout


func _start(mode: String) -> void:
	_main.call("_start_match", mode, 1)
	while not (_main.call("_is_my_turn") and int(_main.get("phase")) == 1):
		await create_timer(0.2).timeout
	await create_timer(3.0).timeout


func _balloon() -> Rect2:
	var b: Control = _panel.get("_balloon")
	return (b.get("_panel") as Control).get_global_rect() if b.modulate.a > 0.9 else Rect2()


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.0).timeout
	await _start("vs_bot")
	_panel = (_main.get("_hud") as Hud).get("_effects")
	var aim: AimController = _main.get("_aim")
	await _put([["chalk_shield", 0, -1, 0], ["shaky_hand", 0, 1, 1], ["ice_table", -1, 2, 1], ["sticky_ball", 1, 1, 0]])
	var rects: Array[Rect2] = _panel.rects()
	_expect(rects.size() == 3, "três efeitos na tela (a sua defesa aparece em cima do giz)")
	await _photo("lista")
	for i: int in rects.size():
		await _mouse(rects[i].get_center())
		_expect(_balloon().has_area() and root.get_visible_rect().encloses(_balloon()) and not _balloon().has_point(_panel.ball), "mouse no %d: balão na tela e fora da branca" % (i + 1))
		await _photo("mouse_%d" % (i + 1))
	await _mouse(Vector2(640, 300))
	_expect(not _balloon().has_area(), "tirou o mouse: o balão some")
	var angle: float = aim.angle
	await _finger(rects[0].get_center())
	_expect(_balloon().has_area(), "tocar abre")
	await _photo("toque")
	await _finger(rects[0].get_center())
	_expect(not _balloon().has_area(), "tocar de novo fecha")
	await _finger(rects[1].get_center())
	await _finger(Vector2(640, 300))
	_expect(not _balloon().has_area(), "tocar fora fecha")
	_expect(is_equal_approx(aim.angle, angle), "os toques não mexeram na mira")
	await _finger(rects[0].get_center(), rects[0].get_center() + Vector2(120, 0))
	_expect(not _balloon().has_area() and not is_equal_approx(aim.angle, angle), "arrastar por cima continua mirando")
	var many: Array = [["shaky_hand", 0, 1, 1], ["one_eye", 0, 1, 3], ["inverted_cue", 0, 1, 1], ["mirror", 0, -1, 0], ["magnet", 0, 1, 0],
		["ice_table", -1, 2, -1], ["hiccup", 1, 1, 0], ["chalk_shield", 2, -1, 2], ["sticky_ball", 3, 1, 2]]
	await _start("2v2_bots")
	await _put(many)
	rects = _panel.rects()
	_expect(rects.size() == 8, "oito efeitos em dupla (só a sua defesa fica fora da lista)")
	var partner: Control = (_main.get("_hud") as Hud).get("_partner")
	_expect(rects.all(func(r: Rect2) -> bool: return not r.intersects(partner.get_global_rect())), "nenhum em cima das cartas do parceiro")
	await _mouse((rects.back() as Rect2).get_center())
	_expect(_balloon().has_area(), "o que só tem desenho também abre o balão")
	await _photo("dupla")
	print("PAINEL OK" if _bad == 0 else "PAINEL com %d erros" % _bad)
	quit(_bad)
