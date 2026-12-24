extends SceneTree
## Cores do Personalizar nas 13 cabeças e roupas (user://cores_<nome>.png): uma fileira por
## receita, com o personagem inteiro de frente. Sem --headless. Toda cor tem de aparecer em todas.

const RECIPES: Array = [
	["original", {}],
	["cabelo", {"hair": "blue"}],
	["pele", {"skin_tone": "green"}],
	["olhos", {"eyes": "3fbf6a"}],
	["boca", {"mouth": "e23b3b"}],
	["roupa", {"shirt": "e23b3b", "legs": "f2f2ee", "shoes": "3b6fe2"}],
	["misturado", {"hair": "blue", "eyes": "3fbf6a", "mouth": "e23b3b", "skin_tone": "peach"}],
]
const CELL := Vector2i(150, 230)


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
	sun.rotation = Vector3(-0.5, 0.3, 0)
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	DisplayServer.window_set_size(CELL)
	root.size = CELL
	var only: String = ""
	var close: String = "" # head = de perto no rosto, feet = nos pés
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
		if a.begins_with("--close="):
			close = a.substr(8)
	var n: int = CharacterPresets.PRESETS.size()
	for rec: Array in RECIPES:
		if only != "" and rec[0] != only:
			continue
		var sheet := Image.create(CELL.x * n, CELL.y, false, Image.FORMAT_RGBA8)
		for i: int in n:
			var look: Dictionary = CharacterPresets.get_look(i)
			look["outfit"] = rec[1]
			var ch := ChibiCharacter.new(look)
			world.add_child(ch)
			for _f in 3:
				await process_frame
			cam.look_at_from_position(Vector3(0, 0.75, 2.6), Vector3(0, 0.62, 0))
			if close == "head":
				cam.look_at_from_position(Vector3(0, 0.86, 1.15), Vector3(0, 0.84, 0))
			elif close == "feet":
				cam.look_at_from_position(Vector3(0.5, 0.35, 0.9), Vector3(0, 0.08, 0))
			for _f in 2:
				await process_frame
			var img: Image = root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(CELL.x * i, 0))
			ch.queue_free()
			await process_frame
		sheet.save_png("user://cores_%s%s.png" % [rec[0], "" if close == "" else "_" + close])
		print("salvo ", rec[0])
	quit()
