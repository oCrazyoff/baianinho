class_name BotecoRoom
extends RoomView
## O Boteco do Seu Zé, do Ato 1 da história, seguindo o mapa desenhado pelo dono
## (assets/story/act_1.png): parede creme com barrado verde, portas de enrolar abertas para a
## rua, balcão com salgados, geladeira, jukebox, bandeira, ventilador e cadeira de plástico.

const SH_GRID = preload("res://game/shaders/neon_grid.gdshader")
const CREAM := Color(0.88, 0.79, 0.6)
const GREEN := Color(0.16, 0.36, 0.24)
const CLAY := Color(0.62, 0.27, 0.17)
const YELLOW_PLASTIC := Color(0.95, 0.72, 0.1)
const RED_PLASTIC := Color(0.8, 0.13, 0.1)

var _fans: Array[Node3D] = []


func _build() -> void:
	_build_shell()
	_build_street_doors()
	_build_bar()
	_build_left_wall()
	_build_front()
	for x: float in [-2.3, 2.3]:
		_fan(Vector3(x, FLOOR_Y + WALL_H - 0.45, -1.9))
	_build_table_lamp(Color(0.12, 0.34, 0.2), Color(1.0, 0.86, 0.6))
	_build_corner_lights(Color(1.0, 0.78, 0.42), Color(1.0, 0.72, 0.38), 1.2)


func _process(delta: float) -> void:
	for f: Node3D in _fans:
		f.rotate_y(delta * 3.2)


func _build_shell() -> void:
	var size: float = ROOM_HALF * 2.0
	var tiles := ShaderMaterial.new()
	tiles.shader = SH_GRID
	tiles.set_shader_parameter("base", Color(0.56, 0.52, 0.47))
	tiles.set_shader_parameter("line", Color(0.3, 0.26, 0.22))
	tiles.set_shader_parameter("cell", 0.6)
	tiles.set_shader_parameter("glow", 0.0)
	tiles.set_shader_parameter("variation", 0.28)
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y - 0.05, 0), tiles)
	var wall := _mat(CREAM, 0.95)
	var low := _mat(GREEN, 0.7)
	var strip := _mat(CLAY, 0.8)
	var patch := _mat(CREAM.darkened(0.16), 1.0)
	var y: float = FLOOR_Y + WALL_H * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(size, WALL_H, 0.1), Vector3(0, y, s * (ROOM_HALF + 0.05)), wall)
		_box(Vector3(0.1, WALL_H, size), Vector3(s * (ROOM_HALF + 0.05), y, 0), wall)
		_box(Vector3(size, 0.95, 0.03), Vector3(0, FLOOR_Y + 0.475, s * (ROOM_HALF - 0.015)), low)
		_box(Vector3(0.03, 0.95, size), Vector3(s * (ROOM_HALF - 0.015), FLOOR_Y + 0.475, 0), low)
		_box(Vector3(size, 0.07, 0.04), Vector3(0, FLOOR_Y + 0.98, s * (ROOM_HALF - 0.02)), strip)
		_box(Vector3(0.04, 0.07, size), Vector3(s * (ROOM_HALF - 0.02), FLOOR_Y + 0.98, 0), strip)
	# Manchas de reboco gasto
	var rng := RandomNumberGenerator.new()
	rng.seed = 51
	for i: int in 14:
		var s := Vector2(rng.randf_range(0.2, 0.7), rng.randf_range(0.08, 0.3))
		var at: float = rng.randf_range(-4.0, 4.0)
		var up: float = FLOOR_Y + rng.randf_range(1.2, 2.9)
		if i % 2 == 0:
			_box(Vector3(0.012, s.y, s.x), Vector3((1.0 if i % 4 == 0 else -1.0) * (ROOM_HALF - 0.004), up, at), patch)
		else:
			_box(Vector3(s.x, s.y, 0.012), Vector3(at, up, (1.0 if i % 4 == 1 else -1.0) * (ROOM_HALF - 0.004)), patch)
	# Forro de madeira com caibros
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + WALL_H + 0.05, 0), _mat(Color(0.3, 0.17, 0.1), 1.0))
	var beam := _wood(true, 12.0)
	for x: float in [-3.4, -1.7, 0.0, 1.7, 3.4]:
		_box(Vector3(0.12, 0.14, size), Vector3(x, FLOOR_Y + WALL_H - 0.07, 0), beam)


## Duas portas de enrolar abertas para o fim de tarde na rua e, no meio, a bandeira e o letreiro.
func _build_street_doors() -> void:
	var z: float = -ROOM_HALF
	var steel := _mat(Color(0.42, 0.44, 0.45), 0.5)
	steel.metallic = 0.4
	var dark := _mat(Color(0.28, 0.3, 0.31), 0.6)
	for i: int in 2:
		var x: float = -2.75 if i == 0 else 2.75
		var street := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2.1, 2.0)
		var m := ShaderMaterial.new()
		m.shader = SH_WINDOW
		m.set_shader_parameter("seed", 4.0 + i * 1.7)
		q.material = m
		street.mesh = q
		street.position = Vector3(x, FLOOR_Y + 1.0, z + 0.05)
		add_child(street)
		for s: float in [-1.0, 1.0]:
			_box(Vector3(0.12, 2.3, 0.16), Vector3(x + s * 1.1, FLOOR_Y + 1.15, z + 0.08), dark)
		_cyl(0.2, 0.2, 2.3, Vector3(x, FLOOR_Y + 2.2, z + 0.16), steel, 18).rotation.z = PI * 0.5
		for k: int in 4:
			_box(Vector3(2.08, 0.05, 0.03), Vector3(x, FLOOR_Y + 2.0 - k * 0.065, z + 0.1), steel if k % 2 == 0 else dark)
	_flag(Vector3(0, FLOOR_Y + 1.55, z + 0.03), Vector2(1.35, 0.86))
	var board := _box(Vector3(2.5, 0.46, 0.05), Vector3(0, FLOOR_Y + 2.4, z + 0.05), _mat(Color(0.72, 0.12, 0.08), 0.6))
	board.rotation.z = 0.015
	_text("BOTECO DO SEU ZÉ", Vector3(0, FLOOR_Y + 2.4, z + 0.085), 0.0, 92, Color(1.0, 0.88, 0.35), 0.0028)
	_plastic_set(Vector3(-2.7, FLOOR_Y, z + 1.0), YELLOW_PLASTIC, 0.3)
	_plastic_set(Vector3(2.5, FLOOR_Y, z + 1.0), RED_PLASTIC, 1.1)


## Bandeira do Brasil pintada numa textura pequena.
func _flag(pos: Vector3, size: Vector2) -> void:
	var w: int = 160
	var h: int = 112
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for py: int in h:
		for px: int in w:
			var p := Vector2(px + 0.5 - w * 0.5, py + 0.5 - h * 0.5)
			var c := Color(0.0, 0.42, 0.2)
			if absf(p.x) / 67.0 + absf(p.y) / 43.0 < 1.0:
				c = Color(1.0, 0.8, 0.0)
			if p.length() < 27.0:
				c = Color(0.04, 0.12, 0.42)
				var band: float = p.distance_to(Vector2(-16, 64))
				if band > 60.0 and band < 66.0:
					c = Color(0.95, 0.95, 0.95)
			img.set_pixel(px, py, c)
	img.generate_mipmaps()
	var m := _mat(Color.WHITE, 0.95)
	m.albedo_texture = ImageTexture.create_from_image(img)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	q.material = m
	mi.mesh = q
	mi.position = pos
	add_child(mi)


func _text(text: String, pos: Vector3, rot_y: float, font_size: int, color: Color, pixel: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = UiKit.font(800)
	l.font_size = font_size
	l.outline_size = 14
	l.pixel_size = pixel
	l.modulate = color
	l.outline_modulate = Color(0.1, 0.05, 0.03, 0.8)
	l.double_sided = false
	l.position = pos
	l.rotation.y = rot_y
	add_child(l)


func _bottle(pos: Vector3, color: Color, h: float = 0.2) -> void:
	var m := _mat(color, 0.15, 0.15)
	_cyl(0.032, 0.034, h, pos + Vector3(0, h * 0.5, 0), m, 8)
	_cyl(0.011, 0.022, 0.08, pos + Vector3(0, h + 0.04, 0), m, 6)


## Balcão com a estufa de salgados, lousa de preços, garrafas e a geladeira.
func _build_bar() -> void:
	var x: float = ROOM_HALF
	_box(Vector3(0.6, 0.92, 3.0), Vector3(x - 0.95, FLOOR_Y + 0.46, 0.5), _wood(true, 14.0))
	_box(Vector3(0.74, 0.06, 3.15), Vector3(x - 0.97, FLOOR_Y + 0.95, 0.5), _mat(Color(0.78, 0.77, 0.74), 0.25))
	var red := _mat(Color(0.6, 0.14, 0.09), 0.5)
	var iron := _mat(Color(0.13, 0.11, 0.1), 0.5)
	for i: int in 4:
		var at := Vector3(x - 1.62, FLOOR_Y, -0.7 + i * 0.78)
		_cyl(0.14, 0.14, 0.07, at + Vector3(0, 0.56, 0), red, 16)
		_cyl(0.022, 0.022, 0.54, at + Vector3(0, 0.27, 0), iron, 8)
		_cyl(0.05, 0.14, 0.03, at + Vector3(0, 0.015, 0), iron, 14)
	# Estufa com salgados
	var glass := _mat(Color(0.75, 0.9, 1.0, 0.22), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(Vector3(0.42, 0.34, 0.95), Vector3(x - 0.95, FLOOR_Y + 1.15, 1.4), glass)
	_box(Vector3(0.44, 0.03, 0.97), Vector3(x - 0.95, FLOOR_Y + 1.33, 1.4), _mat(Color(0.8, 0.8, 0.8), 0.3))
	var pastry := _mat(Color(0.83, 0.5, 0.18), 0.8, 0.12)
	for i: int in 12:
		var ball := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.05
		s.height = 0.085
		s.radial_segments = 10
		s.rings = 5
		s.material = pastry
		ball.mesh = s
		ball.position = Vector3(x - 1.08 + (i % 2) * 0.2, FLOOR_Y + 1.03, 1.02 + (i / 2) * 0.15)
		add_child(ball)
	# Copos americanos e garrafas no balcão
	for i: int in 3:
		_cyl(0.034, 0.026, 0.09, Vector3(x - 1.1, FLOOR_Y + 1.025, 0.1 + i * 0.13), glass, 10)
	_bottle(Vector3(x - 0.9, FLOOR_Y + 0.98, 0.6), Color(0.75, 0.1, 0.06), 0.14)
	_bottle(Vector3(x - 0.84, FLOOR_Y + 0.98, 0.7), Color(0.95, 0.7, 0.1), 0.14)
	# Prateleiras
	var colors: Array[Color] = [Color(0.12, 0.4, 0.16), Color(0.55, 0.28, 0.08), Color(0.8, 0.62, 0.2), Color(0.15, 0.3, 0.5)]
	for row: int in 2:
		var sy: float = FLOOR_Y + 1.42 + row * 0.42
		_box(Vector3(0.24, 0.03, 2.3), Vector3(x - 0.13, sy, 0.75), _wood(true, 20.0))
		for i: int in 11:
			_bottle(Vector3(x - 0.13, sy + 0.015, -0.27 + i * 0.205), colors[(i * 3 + row) % 4], 0.17 + 0.03 * (i % 3))
	# Lousa de preços
	_box(Vector3(0.04, 0.62, 1.7), Vector3(x - 0.04, FLOOR_Y + 2.5, 0.75), _wood(false, 20.0))
	_box(Vector3(0.045, 0.52, 1.6), Vector3(x - 0.05, FLOOR_Y + 2.5, 0.75), _mat(Color(0.07, 0.1, 0.09), 0.95))
	_text("COXINHA  4\nPASTEL  6\nGUARANÁ  5", Vector3(x - 0.08, FLOOR_Y + 2.5, 1.15), -PI * 0.5, 44, Color(0.95, 0.95, 0.88), 0.0025)
	_text("FIADO\nSÓ AMANHÃ", Vector3(x - 0.08, FLOOR_Y + 2.5, 0.35), -PI * 0.5, 48, Color(1.0, 0.82, 0.35), 0.0025)
	# Geladeira acesa
	var fz: float = -1.75
	_box(Vector3(0.62, 1.85, 0.8), Vector3(x - 0.36, FLOOR_Y + 0.925, fz), _mat(Color(0.08, 0.27, 0.6), 0.35))
	_box(Vector3(0.03, 1.4, 0.64), Vector3(x - 0.68, FLOOR_Y + 0.88, fz), _mat(Color(0.7, 0.88, 1.0), 0.2, 0.7))
	for row: int in 4:
		for i: int in 5:
			_cyl(0.035, 0.035, 0.15, Vector3(x - 0.71, FLOOR_Y + 0.36 + row * 0.34, fz - 0.24 + i * 0.12), _mat(colors[(i + row) % 4].lightened(0.1), 0.3), 8)
	_text("GELADA", Vector3(x - 0.69, FLOOR_Y + 1.7, fz), -PI * 0.5, 60, Color.WHITE, 0.0024)
	var cold := OmniLight3D.new()
	cold.light_color = Color(0.6, 0.82, 1.0)
	cold.light_energy = 0.6
	cold.omni_range = 1.6
	cold.position = Vector3(x - 1.1, FLOOR_Y + 1.1, fz)
	add_child(cold)
	_crates(Vector3(x - 0.45, FLOOR_Y, -2.9), 3)


## Engradados de garrafa empilhados.
func _crates(pos: Vector3, count: int) -> void:
	var colors: Array[Color] = [Color(0.85, 0.63, 0.08), Color(0.12, 0.3, 0.65), Color(0.68, 0.12, 0.1), Color(0.14, 0.42, 0.2)]
	for i: int in count:
		var at: Vector3 = pos + Vector3(0, 0.13 + i * 0.27, 0)
		var body := _box(Vector3(0.46, 0.24, 0.34), at, _mat(colors[i % 4], 0.6))
		body.rotation.y = 0.08 * (i % 3 - 1)
		_box(Vector3(0.4, 0.02, 0.28), Vector3(0, 0.115, 0), _mat(Color(0.05, 0.04, 0.04), 1.0), body)
		if i == count - 1:
			for k: int in 6:
				_bottle(at + Vector3(-0.13 + (k % 3) * 0.13, 0.03, -0.07 + (k / 3) * 0.14), Color(0.3, 0.16, 0.05), 0.13)


## Suporte de tacos, jukebox acesa, relógio e quadro.
func _build_left_wall() -> void:
	var x: float = -ROOM_HALF
	var rack := _wood(true, 20.0)
	_box(Vector3(0.06, 0.08, 1.0), Vector3(x + 0.06, FLOOR_Y + 0.3, -1.6), rack)
	_box(Vector3(0.1, 0.06, 1.0), Vector3(x + 0.08, FLOOR_Y + 1.5, -1.6), rack)
	for i: int in 6:
		_cyl(0.007, 0.015, 1.42, Vector3(x + 0.12, FLOOR_Y + 1.03, -2.0 + i * 0.16), _wood(i % 2 == 0, 60.0), 8).rotation.x = 0.05 * (i % 3 - 1)
	# Jukebox: corpo de madeira com topo redondo e arcos acesos
	var jz: float = 0.3
	var body := _wood(false, 16.0)
	_box(Vector3(0.5, 1.0, 0.8), Vector3(x + 0.28, FLOOR_Y + 0.5, jz), body)
	_cyl(0.4, 0.4, 0.5, Vector3(x + 0.28, FLOOR_Y + 1.0, jz), body, 28).rotation.z = PI * 0.5
	for ring: Array in [[0.36, Color(1.0, 0.45, 0.1)], [0.29, Color(1.0, 0.85, 0.25)], [0.22, Color(0.3, 0.9, 0.7)]]:
		_cyl(ring[0], ring[0], 0.02, Vector3(x + 0.535 + 0.005 * (0.4 - float(ring[0])) * 10.0, FLOOR_Y + 1.0, jz), _mat(ring[1], 0.4, 0.35), 28).rotation.z = PI * 0.5
	_box(Vector3(0.03, 0.4, 0.5), Vector3(x + 0.54, FLOOR_Y + 0.42, jz), _mat(Color(0.12, 0.07, 0.05), 0.9))
	for k: int in 5:
		_box(Vector3(0.02, 0.38, 0.025), Vector3(x + 0.56, FLOOR_Y + 0.42, jz - 0.2 + k * 0.1), _mat(Color(0.85, 0.65, 0.3), 0.3))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.light_energy = 0.6
	glow.omni_range = 1.8
	glow.position = Vector3(x + 0.95, FLOOR_Y + 1.0, jz)
	add_child(glow)
	# Relógio parado e quadro
	_cyl(0.24, 0.24, 0.04, Vector3(x + 0.03, FLOOR_Y + 2.1, -0.6), _wood(true, 20.0), 24).rotation.z = PI * 0.5
	_cyl(0.2, 0.2, 0.045, Vector3(x + 0.032, FLOOR_Y + 2.1, -0.6), _mat(Color(0.95, 0.93, 0.85), 0.8), 24).rotation.z = PI * 0.5
	var hand := _mat(Color(0.1, 0.08, 0.08), 0.8)
	_box(Vector3(0.01, 0.15, 0.018), Vector3(x + 0.06, FLOOR_Y + 2.17, -0.6), hand)
	_box(Vector3(0.01, 0.018, 0.1), Vector3(x + 0.06, FLOOR_Y + 2.1, -0.645), hand)
	_prop("pictureframe_large_A", Vector3(x + 0.01, FLOOR_Y + 1.7, 1.9), PI * 0.5, 0.45)
	_crates(Vector3(x + 0.45, FLOOR_Y, -2.75), 2)
	_plastic_set(Vector3(x + 1.0, FLOOR_Y, 2.6), RED_PLASTIC, 0.6)


func _build_front() -> void:
	_plastic_set(Vector3(1.9, FLOOR_Y, ROOM_HALF - 1.0), YELLOW_PLASTIC, 0.9)
	_crates(Vector3(ROOM_HALF - 0.5, FLOOR_Y, ROOM_HALF - 0.6), 4)
	_prop("cactus_medium_A", Vector3(-ROOM_HALF + 0.4, FLOOR_Y, ROOM_HALF - 0.45))
	_text("PROIBIDO\nFIADO E CHORO", Vector3(-0.8, FLOOR_Y + 1.9, ROOM_HALF - 0.03), PI, 70, Color(0.75, 0.12, 0.08), 0.0028)


## Mesa e duas cadeiras de plástico, com um porta-guardanapo.
func _plastic_set(pos: Vector3, color: Color, turn: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = turn
	add_child(root)
	var m := _mat(color, 0.45)
	_box(Vector3(0.62, 0.035, 0.62), Vector3(0, 0.55, 0), m, root)
	for sx: float in [-0.25, 0.25]:
		for sz: float in [-0.25, 0.25]:
			_box(Vector3(0.05, 0.54, 0.05), Vector3(sx, 0.27, sz), m, root)
	_box(Vector3(0.08, 0.09, 0.06), Vector3(0.05, 0.61, 0.03), _mat(Color(0.75, 0.78, 0.8), 0.25), root)
	for side: float in [-1.0, 1.0]:
		var c := Node3D.new()
		c.position = Vector3(side * 0.62, 0, 0.05)
		c.rotation.y = -side * PI * 0.5 + 0.12
		root.add_child(c)
		_box(Vector3(0.36, 0.03, 0.34), Vector3(0, 0.33, 0), m, c)
		for lx: float in [-0.15, 0.15]:
			for lz: float in [-0.14, 0.14]:
				_box(Vector3(0.035, 0.33, 0.035), Vector3(lx, 0.165, lz), m, c)
			_box(Vector3(0.03, 0.03, 0.3), Vector3(lx * 1.15, 0.48, 0), m, c)
			_box(Vector3(0.03, 0.16, 0.03), Vector3(lx * 1.15, 0.41, 0.13), m, c)
		for k: int in 4:
			_box(Vector3(0.045, 0.34, 0.025), Vector3(-0.12 + k * 0.08, 0.51, -0.17), m, c)
		_box(Vector3(0.36, 0.06, 0.03), Vector3(0, 0.7, -0.17), m, c)


## Ventilador de teto girando.
func _fan(pos: Vector3) -> void:
	var iron := _mat(Color(0.25, 0.24, 0.24), 0.5)
	_cyl(0.015, 0.015, 0.4, pos + Vector3(0, 0.22, 0), iron, 6)
	var hub := Node3D.new()
	hub.position = pos
	add_child(hub)
	_box(Vector3(0.16, 0.1, 0.16), Vector3.ZERO, iron, hub)
	var blade := _wood(true, 20.0)
	for i: int in 4:
		var arm := Node3D.new()
		arm.rotation.y = i * PI * 0.5
		hub.add_child(arm)
		_box(Vector3(0.6, 0.015, 0.14), Vector3(0.4, 0, 0), blade, arm).rotation.x = 0.18
	_fans.append(hub)
