extends SceneTree
## Ferramenta de desenvolvimento: cada chapéu, boné e gorro nas 13 cabeças, para conferir que
## assenta na cabeça e cobre o cabelo (topete, coque, franja). Sem --headless.
## Rodar: Godot --path . --script res://tests/hat_check.gd  (-- --side para de lado)
## Prints em user://hat_<peça>.png

const HATS: Array[String] = ["cap", "cap_back", "beanie", "straw_hat", "top_hat", "cowboy", "crown"]

var _side: bool = false


func _initialize() -> void:
	_side = "--side" in OS.get_cmdline_user_args()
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
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	DisplayServer.window_set_size(Vector2i(1800, 420))
	root.size = Vector2i(1800, 420)
	var n: int = CharacterPresets.PRESETS.size()
	for job: int in HATS.size() * 2:
		var hat: String = HATS[job / 2]
		var first: int = 0 if job % 2 == 0 else 7
		var count: int = mini(7, n - first)
		var made: Array[Node] = []
		for k: int in count:
			var i: int = first + k
			var ch := ChibiCharacter.new({"model": CharacterPresets.PRESETS[i]["model"]})
			ch.position = Vector3((k - 3) * 0.72, 0, 0)
			ch.rotation.y = 1.1 if _side else 0.3
			world.add_child(ch)
			made.append(ch)
			var lab := Label3D.new()
			lab.text = "Cabeça %d" % (i + 1)
			lab.font_size = 30
			lab.pixel_size = 0.002
			lab.outline_size = 8
			lab.position = Vector3(ch.position.x, 0.45, 0.35)
			world.add_child(lab)
			made.append(lab)
		await process_frame
		for node: Node in made:
			if node is ChibiCharacter:
				CharacterKit.apply(node, {"parts": [hat]})
		cam.look_at_from_position(Vector3(0, 1.25, 3.4), Vector3(0, 0.9, 0))
		for _f in 30:
			await process_frame
		root.get_texture().get_image().save_png("user://hat_%s_%d%s.png" % [hat, job % 2 + 1, "_lado" if _side else ""])
		print("salvo ", hat)
		for node: Node in made:
			node.queue_free()
		await process_frame
	quit()
