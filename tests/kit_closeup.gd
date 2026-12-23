extends SceneTree
## Vitrine de perto das peças e cores (user://kit_closeup_<n>.png). Sem --headless.
## Uma fileira por print; cada boneco com uma receita do CharacterKit.

const ROWS: Array = [
	[
		["Padrão", "male-a", {}],
		["Pele clara + loiro", "male-a", {"skin_tone": "cream", "hair": "blond"}],
		["Pele escura", "male-e", {"skin_tone": "deep", "hair": "black"}],
		["Ruiva", "female-b", {"hair": "ginger", "skin_tone": "light"}],
		["Cabelo rosa", "female-c", {"hair": "pink"}],
		["Pele verde", "male-c", {"skin_tone": "green"}],
	],
	[
		["Óculos", "male-a", {"parts": ["glasses"]}],
		["Óculos escuros", "female-a", {"parts": ["sunglasses", "chain"]}],
		["Bigode", "male-e", {"parts": ["mustache", "bow_tie"]}],
		["Barba", "male-d", {"parts": ["beard", "scarf"]}],
		["Seu Zé", "male-e", {"shirt": Color(0.96, 0.96, 0.93), "hair": "gray", "parts": ["belly", "towel", "straw_hat", "mustache"]}],
		["Faixa", "female-d", {"parts": ["headband"]}],
	],
	[
		["Boné", "male-b", {"shirt": Color(0.23, 0.43, 0.89), "parts": ["cap"]}],
		["Gorro", "female-e", {"parts": ["beanie"]}],
		["Cartola", "male-f", {"parts": ["top_hat", "bow_tie"]}],
		["Caubói", "male-g", {"parts": ["cowboy"]}],
		["Coroa", "female-f", {"parts": ["crown"]}],
		["Lúcifer", "male-d", {"skin_tone": "red", "hair": "black", "shirt": Color(0.1, 0.05, 0.06), "parts": ["horns", "beard"]}],
	],
]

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
	sun.shadow_enabled = true
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 32
	world.add_child(cam)
	DisplayServer.window_set_size(Vector2i(1600, 560))
	root.size = Vector2i(1600, 560)
	for r: int in ROWS.size():
		var row: Array = ROWS[r]
		var made: Array = []
		var n: int = row.size()
		for i: int in n:
			var cfg: Array = row[i]
			var ch := ChibiCharacter.new({"model": cfg[1]})
			ch.position = Vector3((i - (n - 1) * 0.5) * 0.85, 0, 0)
			ch.rotation.y = 0.9 if _side else 0.35
			world.add_child(ch)
			made.append([ch, cfg[2]])
			var lab := Label3D.new()
			lab.text = cfg[0]
			lab.font_size = 34
			lab.pixel_size = 0.0022
			lab.outline_size = 10
			lab.position = Vector3(ch.position.x, 0.02, 0.45)
			lab.rotation.x = -0.3
			world.add_child(lab)
			made.append([lab, null])
		await process_frame
		for pair: Array in made:
			if pair[1] != null:
				CharacterKit.apply(pair[0], pair[1])
		cam.look_at_from_position(Vector3(0, 1.0, 3.6), Vector3(0, 0.62, 0))
		for _f in 40:
			await process_frame
		root.get_texture().get_image().save_png("user://kit_closeup_%d%s.png" % [r, "_lado" if _side else ""])
		print("salvo ", r)
		for pair: Array in made:
			(pair[0] as Node).queue_free()
		await process_frame
	quit()
