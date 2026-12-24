extends SceneTree
## Ferramenta de desenvolvimento: o efeito de cada carta na mesa, de cima, na mira e de perto.
## Prints em user://cartafx_<efeito>_*.png
##   Godot --path . --script res://tests/card_fx_check.gd

const C = preload("res://simulation/constants.gd")
var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://cartafx_%s.png" % shot)
	print("salvo ", shot)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.0)
	(_main.get("profile") as PlayerProfile).cards_on = false
	_main.call("_start_match", "vs_bot", 1)
	await _wait(0.5)
	var s: MatchState = _main.get("state")
	s.is_break = false
	_main.set("_bot_plan", 9999)
	var table: TableView = _main.get("_table")
	var pockets: Array[Vector2] = SimTable.pockets()
	# Caçapa Gigante na caçapa do fundo à direita, com bolas perto
	var target: int = 0
	for i: int in pockets.size():
		if pockets[i].x > pockets[target].x or pockets[i].x == pockets[target].x and pockets[i].y < pockets[target].y:
			target = i
	s.ball(0).pos = Vector2(0.0, 0.0)
	s.ball(3).pos = pockets[target] * 0.8
	table.sync_balls(s.balls)
	var params := ShotParams.new()
	params.pocket_scale[target] = 3.0
	table.show_shot_params(params)
	await _wait(2.5)
	await _save("gigante_mira")
	_main.call("_toggle_view")
	await _wait(1.8)
	await _save("gigante_cima")
	_main.set_process(false)
	var cam: Camera3D = _main.get("_camera")
	var center: Vector3 = TableView.to_world(pockets[target] * 0.97, 0.0)
	cam.global_position = center + Vector3(-0.45, 0.35, 0.3)
	cam.look_at(center, Vector3.UP)
	cam.fov = 40.0
	for k: int in 2:
		await _wait(0.45)
		await _save("gigante_perto_%d" % k)
	_main.set_process(true)
	# Meteoro: a pedra esperando em cima da bola e caindo
	table.show_shot_params(ShotParams.new())
	for b: SimBall in s.balls:
		if b.id > 0:
			b.pos = Vector2(0.25 + 0.09 * float(b.id % 4), -0.3 + 0.12 * float(b.id / 4))
	table.sync_balls(s.balls)
	s.modifiers.append({"card": "meteor", "player": 0, "shots": 1, "data": {"ball0": 6}})
	_main.call("_refresh_cards")
	await _wait(1.2)
	await _save("meteoro_cima")
	_main.call("_toggle_view")
	await _wait(1.8)
	await _save("meteoro_mira")
	var at: Vector2 = s.ball(6).pos
	_main.call("_play_event_fx", {"type": "meteor", "x": at.x, "y": at.y})
	await _wait(0.08)
	await _save("meteoro_caindo")
	await _wait(0.15)
	await _save("meteoro_bateu")
	# Buraco Negro no meio do pano
	s.modifiers.clear()
	_main.call("_refresh_cards")
	var hp := ShotParams.new()
	hp.hole = Vector2(-0.3, 0.05)
	table.show_shot_params(hp)
	await _wait(1.5)
	await _save("buraco_mira")
	_main.call("_toggle_view")
	await _wait(1.8)
	await _save("buraco_cima")
	# Chuva de Brancas: as brancas a mais chegam num feixe de luz
	table.show_shot_params(ShotParams.new())
	_main.call("_toggle_view")
	await _wait(1.8)
	var extra: Array[SimBall] = s.balls.duplicate()
	for k: int in 2:
		var e: SimBall = s.ball(0).copy()
		e.id = C.EXTRA_CUE + k
		e.pos = s.ball(0).pos + Vector2(0.0, 0.07 if k == 0 else -0.07)
		extra.append(e)
	table.sync_balls(extra)
	await _wait(0.1)
	await _save("chuva")
	# Volta dos Mortos: duas bolas saem do pano
	s.ball(4).pocketed = true
	s.ball(11).pocketed = true
	table.sync_balls(s.balls)
	await _wait(0.3)
	s.ball(4).pocketed = false
	s.ball(4).pos = Vector2(0.15, 0.1)
	s.ball(11).pocketed = false
	s.ball(11).pos = Vector2(0.15, -0.1)
	_main.call("_card_table_fx", "living_dead")
	_main.call("_show_table_changes")
	await _wait(0.25)
	await _save("mortos")
	_main.call("_card_table_fx", "stop_time")
	await _wait(0.7)
	await _save("tempo")
	await _wait(1.5)
	_main.call("_toggle_view")
	await _wait(1.8)
	_main.call("_card_table_fx", "crazy_deck")
	await _wait(0.3)
	await _save("baralho")
	# Comuns na branca e nas caçapas
	_main.call("_toggle_view")
	await _wait(1.8)
	for card: String in ["hellfire", "sticky_ball", "ghost_ball", "magnet"]:
		s.modifiers.clear()
		s.modifiers.append({"card": card, "player": s.turn_index, "shots": 1, "data": {"ball0": 3}})
		_main.call("_refresh_cards")
		await _wait(0.8)
		await _save("comum_%s" % card)
		var cam2: Camera3D = _main.get("_camera")
		_main.set_process(false)
		var near: Vector3 = TableView.to_world(s.ball(0).pos)
		cam2.global_position = near + Vector3(-0.22, 0.1, 0.08)
		cam2.look_at(near, Vector3.UP)
		await _wait(0.3)
		await _save("comum_%s_perto" % card)
		_main.set_process(true)
	s.modifiers.clear()
	_main.call("_refresh_cards")
	quit(0)
