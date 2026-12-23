class_name FutureRoom
extends RoomView
## Salão futurista: placas escuras com linhas de neon azul, janelão para a
## cidade à noite e detalhes em ciano e magenta.

const SH_GRID = preload("res://game/shaders/neon_grid.gdshader")
const SH_CITY = preload("res://game/shaders/neon_city.gdshader")
const CYAN := Color(0.15, 0.85, 1.0)
const BLUE := Color(0.25, 0.4, 1.0)
const MAGENTA := Color(1.0, 0.25, 0.8)


func _build() -> void:
	_build_shell()
	_build_city_window()
	_build_lounge()
	_build_table_lamp(Color(0.06, 0.09, 0.2), Color(0.86, 0.94, 1.0))
	_build_corner_lights(Color(0.2, 0.5, 1.0), Color(0.15, 0.8, 1.0), 1.5)


func _grid(base: Color, line: Color, cell: float, glow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_GRID
	m.set_shader_parameter("base", base)
	m.set_shader_parameter("line", line)
	m.set_shader_parameter("cell", cell)
	m.set_shader_parameter("glow", glow)
	return m


func _metal() -> StandardMaterial3D:
	var m := _mat(Color(0.16, 0.19, 0.34), 0.35)
	m.metallic = 0.5
	return m


func _build_shell() -> void:
	var size: float = ROOM_HALF * 2.0
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y - 0.05, 0), _grid(Color(0.05, 0.07, 0.16), CYAN, 0.9, 0.9))
	# Plataforma da mesa com borda acesa
	_box(Vector3(4.7, 0.014, 3.4), Vector3(0, FLOOR_Y + 0.007, 0), _mat(CYAN, 0.4, 2.2))
	_box(Vector3(4.62, 0.018, 3.32), Vector3(0, FLOOR_Y + 0.009, 0), _mat(Color(0.06, 0.07, 0.16), 0.8))
	var wall := _grid(Color(0.09, 0.11, 0.26), BLUE, 0.8, 0.5)
	var y: float = FLOOR_Y + WALL_H * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(size, WALL_H, 0.1), Vector3(0, y, s * (ROOM_HALF + 0.05)), wall)
		_box(Vector3(0.1, WALL_H, size), Vector3(s * (ROOM_HALF + 0.05), y, 0), wall)
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + WALL_H + 0.05, 0), _mat(Color(0.02, 0.03, 0.08), 0.9))
	# Costelas metálicas com fio de luz nas paredes e no teto
	var metal := _metal()
	for z: float in [-2.7, 0.0, 2.7]:
		_box(Vector3(size, 0.16, 0.22), Vector3(0, FLOOR_Y + WALL_H - 0.08, z), metal)
		_neon_bar(Vector3(size, 0.025, 0.04), Vector3(0, FLOOR_Y + WALL_H - 0.17, z), CYAN)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.16, WALL_H, 0.22), Vector3(s * (ROOM_HALF - 0.08), y, z), metal)
			_neon_bar(Vector3(0.025, WALL_H, 0.04), Vector3(s * (ROOM_HALF - 0.17), y, z), CYAN if s < 0.0 else MAGENTA)
	for s: float in [-1.0, 1.0]:
		_neon_bar(Vector3(size, 0.03, 0.03), Vector3(0, FLOOR_Y + 0.06, s * (ROOM_HALF - 0.03)), BLUE)
		_neon_bar(Vector3(0.03, 0.03, size), Vector3(s * (ROOM_HALF - 0.03), FLOOR_Y + 0.06, 0), BLUE)


func _build_city_window() -> void:
	var z: float = -ROOM_HALF
	var cy: float = FLOOR_Y + 1.85
	var glass := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(6.6, 1.75)
	var m := ShaderMaterial.new()
	m.shader = SH_CITY
	q.material = m
	glass.mesh = q
	glass.position = Vector3(0, cy, z + 0.03)
	add_child(glass)
	var metal := _metal()
	for x: float in [-3.35, -1.12, 1.12, 3.35]:
		_box(Vector3(0.1, 1.95, 0.12), Vector3(x, cy, z + 0.06), metal)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(6.8, 0.1, 0.14), Vector3(0, cy + s * 0.92, z + 0.07), metal)
		_neon_bar(Vector3(6.8, 0.025, 0.025), Vector3(0, cy + s * 0.86, z + 0.15), CYAN if s > 0.0 else MAGENTA)


func _build_lounge() -> void:
	# Bancos com a base acesa embaixo do janelão
	var seat := _mat(Color(0.2, 0.22, 0.42), 0.6)
	var cushion := _mat(Color(0.32, 0.36, 0.75), 0.8)
	for x: float in [-2.3, 2.3]:
		_box(Vector3(2.2, 0.2, 0.6), Vector3(x, FLOOR_Y + 0.2, -ROOM_HALF + 0.42), seat)
		_box(Vector3(2.1, 0.09, 0.54), Vector3(x, FLOOR_Y + 0.34, -ROOM_HALF + 0.42), cushion)
		_neon_bar(Vector3(2.2, 0.03, 0.03), Vector3(x, FLOOR_Y + 0.09, -ROOM_HALF + 0.72), MAGENTA)
	# Balcão luminoso na direita, com banquetas
	var x_r: float = ROOM_HALF
	_box(Vector3(0.55, 0.92, 2.2), Vector3(x_r - 0.9, FLOOR_Y + 0.46, 0.2), seat)
	_box(Vector3(0.68, 0.05, 2.35), Vector3(x_r - 0.92, FLOOR_Y + 0.95, 0.2), _mat(Color(0.75, 0.9, 1.0), 0.2, 0.5))
	for i: int in 3:
		_neon_bar(Vector3(0.02, 0.025, 2.1), Vector3(x_r - 1.185, FLOOR_Y + 0.25 + i * 0.22, 0.2), CYAN if i != 1 else MAGENTA)
	for i: int in 3:
		var z: float = -0.5 + i * 0.7
		_cyl(0.13, 0.13, 0.07, Vector3(x_r - 1.6, FLOOR_Y + 0.55, z), cushion, 18)
		_cyl(0.025, 0.025, 0.52, Vector3(x_r - 1.6, FLOOR_Y + 0.27, z), seat, 8)
		_cyl(0.13, 0.15, 0.03, Vector3(x_r - 1.6, FLOOR_Y + 0.015, z), _mat(CYAN, 0.4, 1.6), 18)
	# Tacos expostos na esquerda
	var x_l: float = -ROOM_HALF
	_box(Vector3(0.06, 1.7, 1.3), Vector3(x_l + 0.04, FLOOR_Y + 1.35, 1.35), _mat(Color(0.03, 0.05, 0.13), 0.3))
	var cue_colors: Array[Color] = [CYAN, MAGENTA, BLUE]
	for i: int in 5:
		var c := _cyl(0.008, 0.016, 1.4, Vector3(x_l + 0.14, FLOOR_Y + 1.35, 0.85 + i * 0.25), _mat(cue_colors[i % 3].darkened(0.2), 0.3, 0.5), 8)
		c.rotation.x = 0.03
	# Letreiro
	for item: Array in [["SINUCA", 2.05, CYAN], ["2099", 1.65, MAGENTA]]:
		var color: Color = item[2]
		var l := Label3D.new()
		l.text = item[0]
		l.font_size = 130
		l.outline_size = 24
		l.pixel_size = 0.0026
		l.modulate = color.lightened(0.6)
		l.outline_modulate = Color(color, 0.85)
		l.position = Vector3(x_l + 0.12, FLOOR_Y + float(item[1]), -1.35)
		l.rotation.y = PI * 0.5
		add_child(l)
