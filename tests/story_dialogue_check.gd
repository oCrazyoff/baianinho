extends SceneTree
## A conversa da história com cada adversário (padrão: Ato 1; ou os ids depois de --), como aparece no jogo (retrato 3D
## em cima da caixa de fala). Sem --headless. Prints em user://story_dialogue_<id>.png

func _initialize() -> void:
	_go()

func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(1.5).timeout
	var layer := CanvasLayer.new()
	layer.layer = 50
	root.add_child(layer)
	var who: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	var ids: Array = who if not who.is_empty() else ["beto", "cleide", "juninho", "ze"]
	for id: String in ids:
		var box := DialogueBox.new()
		layer.add_child(box)
		var line: String = ""
		for act: Dictionary in Story.ACTS:
			for f: Dictionary in act["fights"]:
				if id in f["rivals"] and line == "":
					line = f["before"][0][1] if f["before"][0][0] == id else f["before"][0][1]
		box.open([[id, line]], id, main.get("profile"))
		box.call("_advance") # fala inteira de uma vez
		await create_timer(1.0).timeout
		root.get_texture().get_image().save_png("user://story_dialogue_%s.png" % id)
		print("salvo ", id)
		box.queue_free()
	# Na mesa: vista larga e o adversário tacando (prints story_mesa_<id> e story_tacada_<id>)
	main.get("_hud").set("visible", false)
	var total: int = 0
	for act: Dictionary in Story.ACTS:
		total += (act["fights"] as Array).size()
	for index: int in total:
		var id: String = Story.fight(index)["rivals"][0]
		if not id in ids:
			continue
		main.set("_story_fight", index)
		main.call("_start_story_match")
		await create_timer(3.0).timeout
		main.get("_hud").set("visible", false)
		_snap(main, Vector3(0.0, 1.5, 2.3), Vector3(0, -0.1, 0))
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("user://story_mesa_%s.png" % id)
		var s: MatchState = main.get("state")
		s.is_break = false
		s.turn_index = 1
		var pos := Vector2(-0.6, 0.1)
		s.ball(0).pos = pos
		(main.get("_table") as TableView).sync_balls(s.balls)
		main.get("_aim").set("angle", 0.0)
		main.call("_place_characters", 0.0, false)
		main.call("_update_cue", pos, 0.0, 0.0, true, true)
		await create_timer(0.5).timeout
		var ch: Node3D = main.call("_shooter")
		_snap(main, ch.global_position + Vector3(0.9, 0.7, 1.4), ch.global_position + Vector3(0.35, 0.25, 0))
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("user://story_tacada_%s.png" % id)
		print("salvo mesa ", id)
	quit()


func _snap(main: Node, pos: Vector3, look: Vector3) -> void:
	var tr := Transform3D(Basis.IDENTITY, pos).looking_at(look, Vector3.UP)
	main.set("_first_person", false)
	main.set("_cam_target", tr)
	main.set("_cam_smoothed", tr)
