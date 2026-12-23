extends SceneTree
## Os adversários da história com a roupa deles (Story.PEOPLE com "outfit"; ou só os ids depois de --), de corpo
## inteiro, de lado e de perto como no diálogo. Sem --headless.
## Prints em user://story_cast_frente.png, _lado.png e _rosto.png

func _initialize() -> void:
	_go()

func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.08, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.55, 0.7)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.4, 0)
	sun.light_energy = 0.75
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	DisplayServer.window_set_size(Vector2i(1600, 640))
	root.size = Vector2i(1600, 640)
	var ids: Array[String] = []
	var who: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	for id: String in Story.PEOPLE:
		if (Story.PEOPLE[id] as Dictionary).has("outfit") and (who.is_empty() or id in who):
			ids.append(id)
	var made: Array[ChibiCharacter] = []
	var n: int = ids.size()
	for i: int in n:
		var ch := ChibiCharacter.new(Story.look_of(ids[i], -1))
		ch.position = Vector3((i - (n - 1) * 0.5) * 0.95, 0, 0)
		world.add_child(ch)
		made.append(ch)
		var lab := Label3D.new()
		lab.text = Story.PEOPLE[ids[i]]["name"]
		lab.font_size = 30
		lab.pixel_size = 0.0022
		lab.outline_size = 10
		lab.position = Vector3(ch.position.x, 0.02, 0.5)
		lab.rotation.x = -0.3
		world.add_child(lab)
	for shot: Array in [["frente", 0.3, Vector3(0, 1.0, 4.0), Vector3(0, 0.62, 0)], ["lado", 1.1, Vector3(0, 1.0, 4.0), Vector3(0, 0.62, 0)],
			["costas", PI - 0.4, Vector3(0, 1.0, 4.0), Vector3(0, 0.62, 0)], ["rosto", 0.15, Vector3(0, 0.95, 2.3), Vector3(0, 0.78, 0)], ["mao", 0.3, Vector3(-0.1, 0.6, 1.4), Vector3(-0.3, 0.35, 0)]]:
		for ch: ChibiCharacter in made:
			ch.rotation.y = shot[1]
		cam.look_at_from_position(shot[2], shot[3])
		for _f in 40:
			await process_frame
		root.get_texture().get_image().save_png("user://story_cast_%s.png" % shot[0])
		print("salvo ", shot[0])
	quit()
