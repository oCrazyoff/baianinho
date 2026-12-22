class_name CabinRoom
extends RoomView
## Chalé rústico: paredes de toras, lareira de pedra acesa, janelas com neve
## caindo lá fora, tapete vermelho e luz de fogo.

const SH_NIGHT = preload("res://game/shaders/night_window.gdshader")
const LOG_R: float = 0.13


func _build() -> void:
	_build_shell()
	_build_fireplace()
	_build_windows()
	_build_cabin_props()
	_build_table_lamp(Color(0.45, 0.12, 0.08), Color(1.0, 0.83, 0.6))
	_build_corner_lights(Color(1.0, 0.55, 0.22), Color(1.0, 0.62, 0.3), 1.0)


func _log_wood(a: Color, b: Color) -> ShaderMaterial:
	var m := _wood(false, 9.0)
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("roughness", 0.75)
	return m


func _build_shell() -> void:
	var size: float = ROOM_HALF * 2.0
	var planks := ShaderMaterial.new()
	planks.shader = SH_FLOOR
	planks.set_shader_parameter("color_a", Color(0.42, 0.24, 0.13))
	planks.set_shader_parameter("color_b", Color(0.28, 0.15, 0.08))
	planks.set_shader_parameter("plank_w", 0.36)
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y - 0.05, 0), planks)
	# Tapete vermelho com barra clara
	_box(Vector3(4.6, 0.012, 3.3), Vector3(0, FLOOR_Y + 0.006, 0), _mat(Color(0.75, 0.6, 0.42), 0.95))
	_box(Vector3(4.4, 0.014, 3.1), Vector3(0, FLOOR_Y + 0.007, 0), _mat(Color(0.26, 0.08, 0.06), 0.95))
	_box(Vector3(3.9, 0.016, 2.6), Vector3(0, FLOOR_Y + 0.008, 0), _mat(Color(0.32, 0.11, 0.08), 0.95))
	# Paredes de toras empilhadas (alternando o tom)
	var logs: Array[Material] = [
		_log_wood(Color(0.56, 0.33, 0.18), Color(0.42, 0.23, 0.12)),
		_log_wood(Color(0.5, 0.29, 0.15), Color(0.36, 0.19, 0.1)),
	]
	var rows: int = int(WALL_H / (LOG_R * 1.85)) + 1
	for i: int in rows:
		var y: float = FLOOR_Y + LOG_R + i * LOG_R * 1.85
		for s: float in [-1.0, 1.0]:
			_cyl(LOG_R, LOG_R, size + 0.4, Vector3(0, y, s * (ROOM_HALF + 0.05)), logs[i % 2], 10).rotation.z = PI * 0.5
			_cyl(LOG_R, LOG_R, size + 0.4, Vector3(s * (ROOM_HALF + 0.05), y, 0), logs[(i + 1) % 2], 10).rotation.x = PI * 0.5
	# Telhado escuro com vigas grossas
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + WALL_H + 0.05, 0), _mat(Color(0.14, 0.08, 0.05), 1.0))
	for x: float in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		_cyl(0.11, 0.11, size, Vector3(x, FLOOR_Y + WALL_H - 0.1, 0), logs[1], 10).rotation.x = PI * 0.5


func _build_fireplace() -> void:
	var z: float = -ROOM_HALF
	var stones: Array[Material] = [_mat(Color(0.42, 0.38, 0.36), 0.95), _mat(Color(0.34, 0.31, 0.31), 0.95), _mat(Color(0.5, 0.45, 0.41), 0.95)]
	# Pilares, verga e chaminé de pedras irregulares
	var spots: Array[Vector3] = []
	for row: int in 5:
		for side: float in [-1.0, 1.0]:
			for k: int in 2:
				spots.append(Vector3(side * (0.62 + k * 0.26), 0.12 + row * 0.22, 0.24))
	for row: int in 2:
		for k: int in 7:
			spots.append(Vector3(-0.78 + k * 0.26, 1.2 + row * 0.2, 0.24))
	for row: int in 8:
		for k: int in 4:
			spots.append(Vector3(-0.42 + k * 0.28 + (0.06 if row % 2 == 0 else -0.06), 1.72 + row * 0.2, 0.17))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for p: Vector3 in spots:
		var s := Vector3(rng.randf_range(0.26, 0.31), rng.randf_range(0.2, 0.25), rng.randf_range(0.42, 0.5) if p.y < 1.5 else 0.32)
		var b := _box(s, Vector3(p.x, FLOOR_Y + p.y, z + p.z), stones[rng.randi_range(0, 2)])
		b.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.07, 0.07))
	_box(Vector3(1.0, 1.1, 0.06), Vector3(0, FLOOR_Y + 0.55, z + 0.1), _mat(Color(0.05, 0.03, 0.03), 1.0))
	_box(Vector3(2.0, 0.08, 0.95), Vector3(0, FLOOR_Y + 0.04, z + 0.5), stones[1])
	_box(Vector3(2.1, 0.1, 0.62), Vector3(0, FLOOR_Y + 1.56, z + 0.3), _wood(true, 14.0))
	# Lenha e fogo
	var bark := _wood(true, 30.0)
	for i: int in 3:
		var l := _cyl(0.06, 0.06, 0.6, Vector3(-0.1 + i * 0.1, FLOOR_Y + 0.15 + (0.09 if i == 1 else 0.0), z + 0.36), bark, 9)
		l.rotation = Vector3(0, 0.25 - i * 0.25, PI * 0.5)
	_add_fire(Vector3(0, FLOOR_Y + 0.48, z + 0.38), 0.75, 0.75)
	# Em cima da lareira: luminária, livros e um quadro; lenha do lado
	_prop("lamp_table", Vector3(-0.8, FLOOR_Y + 1.61, z + 0.32), 0.0, 0.42)
	_prop("book_set", Vector3(0.75, FLOOR_Y + 1.61, z + 0.32), 0.2, 0.45)
	_prop("pictureframe_large_B", Vector3(0, FLOOR_Y + 2.2, z + 0.36), 0.0, 0.42)
	_nature("log_stackLarge", Vector3(1.6, FLOOR_Y, z + 0.5), 0.8)


func _build_windows() -> void:
	var frame := _wood(true, 20.0)
	var edge: float = ROOM_HALF - 0.12
	# [posição, giro]
	for w: Array in [
		[Vector3(-2.75, 0, -edge), 0.0], [Vector3(2.95, 0, -edge), 0.0],
		[Vector3(-edge, 0, 0.9), PI * 0.5], [Vector3(edge, 0, 0.9), -PI * 0.5],
	]:
		var root := Node3D.new()
		root.position = (w[0] as Vector3) + Vector3(0, FLOOR_Y + 1.85, 0)
		root.rotation.y = w[1]
		add_child(root)
		var glass := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.3, 1.05)
		var m := ShaderMaterial.new()
		m.shader = SH_NIGHT
		m.set_shader_parameter("seed", 1.0 + root.position.x * 1.3 + root.position.z)
		q.material = m
		glass.mesh = q
		glass.position.z = 0.04
		root.add_child(glass)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.1, 1.25, 0.14), Vector3(s * 0.69, 0, 0.05), frame, root)
			_box(Vector3(1.5, 0.1, 0.16), Vector3(0, s * 0.57, 0.05), frame, root)
		_box(Vector3(0.05, 1.05, 0.08), Vector3(0, 0, 0.05), frame, root)
		_box(Vector3(1.3, 0.05, 0.08), Vector3(0, 0, 0.05), frame, root)


func _build_cabin_props() -> void:
	var z: float = -ROOM_HALF
	_prop("couch_pillows", Vector3(-2.75, FLOOR_Y, z + 0.75))
	_prop("armchair_pillows", Vector3(2.95, FLOOR_Y, z + 0.95), -0.45)
	_prop("table_low", Vector3(-2.7, FLOOR_Y, z + 1.6))
	_prop("book_set", Vector3(-2.6, FLOOR_Y + 0.21, z + 1.6), 0.5, 0.45)
	_prop("shelf_B_large_decorated", Vector3(-ROOM_HALF + 0.35, FLOOR_Y, -1.6), PI * 0.5)
	_prop("cabinet_medium_decorated", Vector3(ROOM_HALF - 0.4, FLOOR_Y, -1.4), -PI * 0.5)
	_prop("pictureframe_large_A", Vector3(ROOM_HALF - 0.1, FLOOR_Y + 1.75, -1.4), -PI * 0.5, 0.42)
	_prop("armchair_pillows", Vector3(-ROOM_HALF + 0.85, FLOOR_Y, 2.9), PI * 0.65)
	_prop("chair_stool_wood", Vector3(ROOM_HALF - 0.8, FLOOR_Y, 2.5), 0.4)
	_prop("table_small", Vector3(ROOM_HALF - 0.55, FLOOR_Y, 3.2))
	for x: float in [-3.95, 3.95]:
		_prop("lamp_standing", Vector3(x, FLOOR_Y, z + 0.6))
		var l := OmniLight3D.new()
		l.light_color = WARM
		l.light_energy = 0.9
		l.omni_range = 2.4
		l.position = Vector3(x, FLOOR_Y + 1.15, z + 0.7)
		add_child(l)
