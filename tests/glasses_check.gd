extends SceneTree
## Óculos nas 13 cabeças, de frente e de lado, numa folha só (user://oculos_<peça>.png). Sem
## --headless. As hastes têm de encostar no rosto em todas. `-- --part=glasses` faz só uma peça.

const PARTS: Array[String] = ["glasses", "sunglasses", "round_shades"]
const CELL := Vector2i(220, 200)
const VIEWS: Array[Vector3] = [Vector3(0.25, 0.05, 1), Vector3(1, 0.05, 0.15), Vector3(0.0, 1.0, 0.02)]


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
	e.ambient_light_color = Color(0.7, 0.65, 0.8)
	e.ambient_light_energy = 0.6
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.6, 0.5, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	DisplayServer.window_set_size(CELL)
	root.size = CELL
	var models: Array[String] = []
	for p: Dictionary in CharacterPresets.PRESETS:
		models.append(p["model"])
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			only = a.substr(7)
	for part: String in PARTS:
		if only != "" and part != only:
			continue
		var sheet := Image.create(CELL.x * models.size(), CELL.y * 3, false, Image.FORMAT_RGBA8)
		for i: int in models.size():
			var ch := ChibiCharacter.new({"model": models[i]})
			world.add_child(ch)
			await process_frame
			CharacterKit.apply(ch, {"parts": [part]})
			await process_frame
			var head: Vector3 = ch.head_center()
			for v: int in 3:
				var dir: Vector3 = VIEWS[v]
				cam.look_at_from_position(head + dir.normalized() * 1.2, head)
				for _f in 3:
					await process_frame
				var img: Image = root.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * i, CELL.y * v))
			ch.queue_free()
			await process_frame
		sheet.save_png("user://oculos_%s.png" % part)
		print("salvo ", part)
	quit()
