extends SceneTree
## Ferramenta de desenvolvimento: as bolas especiais de perto (ouro, torta e gelo), e a mesa tombando,
## e na mesa, ao lado de bolas comuns. Prints em user://especiais_*.png
##   Godot --path . --script res://tests/special_balls_check.gd

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://especiais_%s.png" % shot)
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
	var spots: Dictionary = {1: Vector2(0.3, -0.06), 10: Vector2(0.36, 0.0), 5: Vector2(0.3, 0.06), 3: Vector2(0.42, -0.06), 12: Vector2(0.42, 0.06)}
	var far: float = -0.9
	for b: SimBall in s.balls:
		if b.id > 0:
			b.pos = spots.get(b.id, Vector2(far, 0.45))
			if not spots.has(b.id):
				far += 0.07
	s.ball(0).pos = Vector2(0.0, 0.0)
	s.specials = {1: "gold", 10: "tilt", 5: "ice"}
	var table: TableView = _main.get("_table")
	table.sync_balls(s.balls)
	table.set_specials(s.specials)
	await _wait(3.0)
	await _save("mira")
	_main.call("_toggle_view")
	await _wait(1.8)
	await _save("cima")
	_main.set("phase", _main.get_script().get_script_constant_map()["Phase"]["ROLLING"])
	table.tip(Vector2(0, 1))
	await _wait(0.8)
	await _save("tombada")
	table.tip(Vector2.ZERO)
	await _wait(0.8)
	# De perto: a câmera parada olhando as cinco bolas
	_main.set_process(false)
	var cam: Camera3D = _main.get("_camera")
	var center: Vector3 = TableView.to_world(Vector2(0.36, 0.0))
	for view: Array in [["perto", Vector3(-0.26, 0.12, 0.0)], ["perto_lado", Vector3(-0.12, 0.08, 0.2)]]:
		cam.global_position = center + view[1]
		cam.look_at(center, Vector3.UP)
		cam.fov = 35.0
		await _wait(0.3)
		await _save(view[0])
	quit(0)
