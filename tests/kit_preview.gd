extends SceneTree
## Vitrine do protótipo de personagens montáveis (CharacterKit). Salva user://kit_preview.png.
## Rode sem --headless: Godot --path . --script res://tests/kit_preview.gd

const LINEUP: Array = [
	["Jogador (padrão)", {"model": "male-a"}, {}],
	["Seu Zé", {"model": "male-e"}, {"shirt": Color(0.96, 0.96, 0.93), "legs": Color(0.25, 0.3, 0.45), "parts": ["belly", "towel", "straw_hat"]}],
	["Jogador + chapéu do Zé", {"model": "male-a"}, {"parts": ["straw_hat"]}],
	["Mistura de peças", {"model": "male-c"}, {"head": "female-d", "shirt": Color(1.0, 0.55, 0.1), "parts": ["cap_back"]}],
	["Lúcifer", {"model": "male-d"}, {"shirt": Color(0.45, 0.05, 0.08), "legs": Color(0.08, 0.05, 0.06), "parts": ["horns"]}],
	["Campeão do Vazio", {"model": "male-b"}, {"skin": "void", "parts": ["void_core", "accretion_disk", "halo_rings"]}],
	["Jogador + skin do Vazio", {"model": "male-a"}, {"skin": "void", "parts": ["halo_rings"]}],
]

func _init() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.08, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.5, 0.65)
	e.ambient_light_energy = 0.7
	e.glow_enabled = true
	e.glow_intensity = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.5, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 6)
	floor_mi.mesh = pm
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.35, 0.2, 0.3)
	floor_mi.material_override = fm
	world.add_child(floor_mi)
	var chars: Array = []
	var n: int = LINEUP.size()
	for i: int in n:
		var row: Array = LINEUP[i]
		var ch := ChibiCharacter.new(row[1])
		ch.position = Vector3((i - (n - 1) * 0.5) * 0.95, 0, 0)
		ch.rotation.y = -0.25
		world.add_child(ch)
		chars.append([ch, row[2]])
		var lab := Label3D.new()
		lab.text = row[0]
		lab.font_size = 30
		lab.pixel_size = 0.0022
		lab.outline_size = 8
		lab.position = Vector3(ch.position.x, 0.03, 0.5)
		lab.rotation.x = -0.4
		world.add_child(lab)
	await process_frame
	for pair: Array in chars:
		CharacterKit.apply(pair[0], pair[1])
	var cam := Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, 4.3), Vector3(0, 0.55, 0))
	root.size = Vector2i(1600, 700)
	for _f in 50:
		await process_frame
	root.get_texture().get_image().save_png("user://kit_preview.png")
	print("salvo kit_preview")
	quit()
