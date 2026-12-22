class_name BeachRoom
extends RoomView
## Praia ao pôr do sol: deck de madeira na areia com pergolado e varal de luzes,
## coqueiros e fogueira (Kenney Nature Kit, CC0) e o mar no fundo.

const SHORE_Z: float = -7.0
const DECK := Vector2(6.6, 5.2) # x, z


func _build() -> void:
	_build_landscape()
	_build_deck()
	_build_decor()
	_build_table_lamp(Color(0.75, 0.35, 0.2), Color(1.0, 0.86, 0.68), 2.6)
	# Brilho quente do fogo e rosado do céu nas pessoas
	_build_corner_lights(Color(1.0, 0.6, 0.35), Color(1.0, 0.5, 0.6), 0.7)


func _plane(size: Vector2, pos: Vector3, shader: Shader) -> void:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("shore_z", SHORE_Z)
	p.material = m
	mi.mesh = p
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _build_landscape() -> void:
	var sky := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 90.0
	dome.height = 180.0
	dome.radial_segments = 32
	dome.rings = 16
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://game/shaders/beach_sky.gdshader")
	dome.material = sm
	sky.mesh = dome
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sky)
	var ground: float = FLOOR_Y - 0.12
	_plane(Vector2(160, 100), Vector3(0, ground, 40), preload("res://game/shaders/sand.gdshader"))
	_plane(Vector2(180, 84), Vector3(0, ground + 0.02, SHORE_Z + 1.5 - 42.0), preload("res://game/shaders/sea.gdshader"))
	# Morros no horizonte
	var hill := _mat(Color(0.42, 0.24, 0.42), 1.0)
	for h: Array in [[-46.0, 10.0, 5.0], [-34.0, 7.0, 3.2], [40.0, 13.0, 6.5], [54.0, 9.0, 4.0]]:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 14
		s.rings = 7
		s.material = hill
		mi.mesh = s
		mi.position = Vector3(h[0], ground - 0.5, -60)
		mi.scale = Vector3(h[1], h[2], 4.0)
		add_child(mi)


func _build_deck() -> void:
	var planks := ShaderMaterial.new()
	planks.shader = SH_FLOOR
	planks.set_shader_parameter("color_a", Color(0.66, 0.45, 0.29))
	planks.set_shader_parameter("color_b", Color(0.52, 0.34, 0.21))
	_box(Vector3(DECK.x, 0.12, DECK.y), Vector3(0, FLOOR_Y - 0.06, 0), planks)
	# Pergolado com vigas e varal de luzinhas
	var post := _wood(false, 22.0)
	var top: float = FLOOR_Y + 2.6
	var px: float = DECK.x * 0.5 - 0.15
	var pz: float = DECK.y * 0.5 - 0.15
	for x: float in [-px, px]:
		for z: float in [-pz, pz]:
			_box(Vector3(0.13, 2.6, 0.13), Vector3(x, FLOOR_Y + 1.3, z), post)
		_box(Vector3(0.12, 0.14, DECK.y + 0.4), Vector3(x, top, 0), post)
	for z: float in [-pz, 0.0, pz]:
		_box(Vector3(DECK.x + 0.4, 0.12, 0.1), Vector3(0, top + 0.12, z), post)
	for z: float in [-pz, pz]:
		_string_lights(Vector3(-px, top - 0.05, z), Vector3(0, top - 0.05, z))
		_string_lights(Vector3(0, top - 0.05, z), Vector3(px, top - 0.05, z))


## Varal de luzinhas com barriga, de `a` até `b` (na mesma altura, ao longo de X).
func _string_lights(a: Vector3, b: Vector3) -> void:
	const STEPS: int = 6
	const SAG: float = 0.34
	var wire := _mat(Color(0.12, 0.08, 0.08), 0.9)
	var bulb := _mat(Color(1.0, 0.82, 0.5), 0.4, 3.5)
	var prev: Vector3 = a
	for i: int in range(1, STEPS + 1):
		var t: float = i / float(STEPS)
		var pos: Vector3 = a.lerp(b, t) - Vector3(0, SAG * 4.0 * t * (1.0 - t), 0)
		var seg := _box(Vector3(prev.distance_to(pos), 0.008, 0.008), (prev + pos) * 0.5, wire)
		seg.rotation.z = atan2(pos.y - prev.y, pos.x - prev.x)
		prev = pos
		if i == STEPS:
			break
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.035
		s.height = 0.07
		s.radial_segments = 10
		s.rings = 5
		s.material = bulb
		mi.mesh = s
		mi.position = pos - Vector3(0, 0.04, 0)
		add_child(mi)


func _build_decor() -> void:
	var y: float = FLOOR_Y - 0.12
	# [modelo, x, z, escala, giro]
	for p: Array in [
		["tree_palmDetailedTall", -4.6, -3.4, 2.1, 0.3], ["tree_palmBend", 4.7, -3.9, 2.2, 2.4],
		["tree_palmDetailedShort", -5.8, -0.6, 2.0, 1.4], ["tree_palmDetailedTall", 6.0, 0.4, 2.3, 4.0],
		["tree_palmDetailedShort", 5.4, 4.6, 2.1, 5.2], ["tree_palmBend", -5.2, 4.4, 2.2, 0.8],
		["tree_palmDetailedTall", 0.8, 7.6, 2.2, 3.0], ["tree_palmDetailedTall", -8.6, -4.2, 2.4, 2.0],
		["rock_largeA", -6.6, -5.0, 1.2, 0.5], ["rock_largeC", 7.4, -4.8, 1.3, 1.8],
		["rock_smallA", -4.2, -4.9, 1.3, 0.0], ["rock_smallD", 5.7, -5.3, 1.4, 1.0],
		["plant_bushDetailed", -4.4, -2.5, 1.0, 0.0], ["plant_bushLarge", 5.3, -2.7, 1.0, 1.0],
		["flower_redA", -4.0, -2.9, 1.1, 0.0], ["flower_yellowA", 4.5, -2.9, 1.1, 0.0],
		["canoe", 2.6, -5.4, 1.5, 1.9],
	]:
		_nature(p[0], Vector3(p[1], y, p[2]), p[3], p[4])
	# Fogueira ao lado do deck
	var fire := Vector3(-3.0, y, -4.5)
	_nature("campfire_stones", fire, 1.5)
	_add_fire(fire + Vector3(0, 0.3, 0), 0.5, 0.65)
	# Cantinho para sentar no deck
	_prop("armchair_pillows", Vector3(-2.75, FLOOR_Y, -2.0), 0.7, 0.42)
	_prop("chair_stool_wood", Vector3(2.8, FLOOR_Y, -2.1), 0.0)
	_prop("table_small", Vector3(2.3, FLOOR_Y, -2.2), 0.0, 0.45)
	_prop("couch_pillows", Vector3(2.9, FLOOR_Y, 1.6), -PI * 0.5, 0.45)
