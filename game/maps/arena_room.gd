class_name ArenaRoom
extends RoomView
## A arena da Liga EUA, do Ato 2 da história, seguindo o mapa desenhado pelo dono
## (assets/story/act_2.png): a mesa no palco claro, carpete vinho, grades azuis, arquibancada
## azul e vermelha com torcida, telão no alto, câmeras de TV, bandeiras e a treliça de holofotes.
## É maior que os outros lugares: a câmera livre chega a 4 m da mesa, e tudo fica depois disso.

const FENCE: float = 4.35 # onde ficam as grades
const STEPS: int = 5 # degraus da arquibancada
const STEP_D: float = 0.72
const STEP_H: float = 0.36
const HALF: float = FENCE + 0.45 + STEPS * STEP_D # até a parede
const TALL: float = 5.2

const WINE := Color(0.36, 0.07, 0.11)
const NAVY := Color(0.07, 0.15, 0.38)
const CREAM := Color(0.8, 0.7, 0.52)
const SEAT_BLUE := Color(0.1, 0.27, 0.62)
const SEAT_RED := Color(0.6, 0.11, 0.14)

var _crowd: Array[MultiMeshInstance3D] = [] # duas metades, que se mexem em tempos diferentes
var _time: float = 0.0


func _build() -> void:
	_build_shell()
	_build_stage()
	_build_fence()
	_build_stands()
	_build_screens()
	_build_truss()
	_tv_camera(Vector3(-3.0, FLOOR_Y, -FENCE - 0.05), 0.55)
	_tv_camera(Vector3(FENCE - 0.1, FLOOR_Y, 2.9), -2.2)
	_build_table_light(Color(1.0, 0.95, 0.86))
	_build_corner_lights(Color(0.55, 0.7, 1.0), Color(1.0, 0.72, 0.62), 1.0)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _crowd.size():
		_crowd[i].position.y = absf(sin(_time * 2.1 + i * 1.7)) * 0.035


func _build_shell() -> void:
	var size: float = HALF * 2.0
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y - 0.05, 0), _mat(WINE, 0.95))
	var wall := _mat(Color(0.5, 0.45, 0.4), 0.95)
	var y: float = FLOOR_Y + TALL * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(size, TALL, 0.1), Vector3(0, y, s * (HALF + 0.05)), wall)
		_box(Vector3(0.1, TALL, size), Vector3(s * (HALF + 0.05), y, 0), wall)
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + TALL + 0.05, 0), _mat(Color(0.035, 0.05, 0.1), 1.0))
	var steel := _mat(Color(0.2, 0.23, 0.3), 0.6)
	for x: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
		_box(Vector3(0.14, 0.3, size), Vector3(x, FLOOR_Y + TALL - 0.15, 0), steel)
	# Bandeiras e flâmulas com o troféu, alternadas em volta
	var flag := _flag_material()
	for side: int in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		for i: int in 5:
			var at: Vector3 = turn * Vector3((i - 2) * 2.7, FLOOR_Y + 3.95, -HALF + 0.04)
			if i % 2 == 0:
				_hang(at, Vector2(1.5, 0.86), side * PI * 0.5, flag)
			else:
				_banner(at, side * PI * 0.5)


func _hang(pos: Vector3, size: Vector2, rot_y: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	q.material = mat
	mi.mesh = q
	mi.position = pos
	mi.rotation.y = -rot_y if absf(sin(rot_y)) < 0.5 else rot_y
	add_child(mi)


## Bandeira dos Estados Unidos, pintada numa textura pequena.
func _flag_material() -> StandardMaterial3D:
	const W: int = 190
	const H: int = 104
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var red := Color(0.7, 0.09, 0.15)
	var blue := Color(0.08, 0.13, 0.37)
	for py: int in H:
		for px: int in W:
			var c: Color = red if (py / 8) % 2 == 0 else Color(0.95, 0.95, 0.95)
			if px < 78 and py < 56:
				c = blue
				var row: int = py / 7
				var x: float = fposmod(px - (0.0 if row % 2 == 0 else 6.5), 13.0) - 6.5
				if row < 8 and Vector2(x, py % 7 - 3).length() < 2.1:
					c = Color(0.95, 0.95, 0.95)
			img.set_pixel(px, py, c)
	img.generate_mipmaps()
	var m := _mat(Color.WHITE, 0.95)
	m.albedo_texture = ImageTexture.create_from_image(img)
	return m


## Flâmula azul com um troféu dourado.
func _banner(pos: Vector3, rot_y: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	add_child(root)
	var gold := _mat(Color(0.95, 0.7, 0.2), 0.4, 0.15)
	_box(Vector3(0.62, 1.05, 0.02), Vector3.ZERO, _mat(NAVY, 0.9), root)
	_box(Vector3(0.68, 0.05, 0.04), Vector3(0, 0.53, 0), gold, root)
	_box(Vector3(0.24, 0.2, 0.02), Vector3(0, 0.12, 0.015), gold, root)
	_box(Vector3(0.38, 0.05, 0.02), Vector3(0, 0.17, 0.014), gold, root)
	_box(Vector3(0.05, 0.18, 0.02), Vector3(0, -0.05, 0.015), gold, root)
	_box(Vector3(0.2, 0.06, 0.02), Vector3(0, -0.16, 0.015), gold, root)


## O tablado claro da final, com borda azul e fio dourado.
func _build_stage() -> void:
	_box(Vector3(5.6, 0.012, 4.3), Vector3(0, FLOOR_Y + 0.006, 0), _mat(NAVY, 0.9))
	_box(Vector3(5.34, 0.016, 4.04), Vector3(0, FLOOR_Y + 0.008, 0), _mat(Color(0.85, 0.62, 0.22), 0.6))
	_box(Vector3(5.28, 0.02, 3.98), Vector3(0, FLOOR_Y + 0.01, 0), _mat(CREAM, 0.85))


## Grades azuis em volta, com o nome da liga.
func _build_fence() -> void:
	var panel := _mat(NAVY.lightened(0.06), 0.7)
	var rail := _mat(Color(0.75, 0.78, 0.85), 0.35)
	var words: Array[String] = ["LIGA EUA", "★  ★  ★", "AO VIVO", "★  ★  ★"]
	for side: int in 4:
		var root := Node3D.new()
		root.rotation.y = side * PI * 0.5
		add_child(root)
		for i: int in 4:
			var x: float = (i - 1.5) * 2.1
			_box(Vector3(2.0, 0.5, 0.05), Vector3(x, FLOOR_Y + 0.3, -FENCE), panel, root)
			_box(Vector3(2.0, 0.05, 0.07), Vector3(x, FLOOR_Y + 0.08, -FENCE), _mat(SEAT_RED, 0.7), root)
			var l := _label(words[(i + side) % 4], 90, Color(0.95, 0.96, 1.0), 0.003)
			l.position = Vector3(x, FLOOR_Y + 0.32, -FENCE + 0.03)
			root.add_child(l)
		_box(Vector3(FENCE * 2.0, 0.035, 0.035), Vector3(0, FLOOR_Y + 0.58, -FENCE), rail, root)


func _label(text: String, font_size: int, color: Color, pixel: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UiKit.font(800)
	l.font_size = font_size
	l.outline_size = 0
	l.pixel_size = pixel
	l.modulate = color
	l.double_sided = false
	return l


## Degraus nos quatro lados, cadeiras azuis embaixo e vermelhas em cima, e a torcida.
func _build_stands() -> void:
	var stone := _mat(Color(0.33, 0.33, 0.38), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1776
	var seats: Array[Transform3D] = []
	var colors: Array[Color] = []
	var people: Array[Transform3D] = []
	for side: int in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		for row: int in STEPS:
			var near: float = FENCE + 0.45 + row * STEP_D
			var top: float = FLOOR_Y + (row + 1) * STEP_H
			var wide: float = (near + STEP_D) * 2.0
			var step := _box(Vector3(wide, (row + 1) * STEP_H, STEP_D), turn * Vector3(0, FLOOR_Y + (row + 1) * STEP_H * 0.5, -near - STEP_D * 0.5), stone)
			step.rotation.y = side * PI * 0.5
			var n: int = int(near * 2.0 / 0.52)
			for i: int in n:
				var x: float = (i - (n - 1) * 0.5) * 0.52
				if absf(x) < 0.45 or absf(absf(x) - 3.4) < 0.3:
					continue # as escadas de acesso
				var at: Vector3 = turn * Vector3(x, top, -near - 0.36)
				seats.append(Transform3D(turn, at))
				colors.append((SEAT_BLUE if row < 3 else SEAT_RED).darkened(rng.randf() * 0.12))
				if rng.randf() < 0.55:
					people.append(Transform3D(turn.rotated(Vector3.UP, rng.randf_range(-0.25, 0.25)).scaled(Vector3.ONE * rng.randf_range(0.9, 1.1)), at + turn * Vector3(0, 0.2, 0.02)))
	var seat := BoxMesh.new()
	seat.size = Vector3(0.38, 0.07, 0.34)
	var back := BoxMesh.new()
	back.size = Vector3(0.38, 0.38, 0.06)
	_many(seat, seats, colors, Vector3(0, 0.2, 0.0))
	_many(back, seats, colors, Vector3(0, 0.36, -0.19))
	# Torcida: corpo e cabeça bem simples, em duas metades
	var body := CapsuleMesh.new()
	body.radius = 0.13
	body.height = 0.46
	body.radial_segments = 8
	body.rings = 2
	var head := BoxMesh.new()
	head.size = Vector3(0.22, 0.21, 0.2)
	var shirts: Array[Color] = [Color(0.78, 0.16, 0.18), Color(0.15, 0.32, 0.72), Color(0.92, 0.92, 0.95), Color(0.92, 0.7, 0.2), Color(0.2, 0.22, 0.3), Color(0.3, 0.6, 0.45)]
	var skins: Array[Color] = [Color(0.95, 0.76, 0.6), Color(0.78, 0.55, 0.38), Color(0.5, 0.32, 0.2), Color(0.88, 0.66, 0.48)]
	for half: int in 2:
		var some: Array[Transform3D] = []
		var tops: Array[Color] = []
		var faces: Array[Color] = []
		for i: int in range(half, people.size(), 2):
			some.append(people[i])
			tops.append(shirts[rng.randi() % shirts.size()])
			faces.append(skins[rng.randi() % skins.size()])
		_crowd.append(_many(body, some, tops, Vector3(0, 0.2, 0)))
		var heads := _many(head, some, faces, Vector3(0, 0.52, 0))
		heads.reparent(_crowd[-1], false)


## Muitas cópias da mesma peça em uma chamada de desenho só.
func _many(mesh: PrimitiveMesh, places: Array[Transform3D], colors: Array[Color], offset: Vector3) -> MultiMeshInstance3D:
	var m := _mat(Color.WHITE, 0.8)
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i: int in places.size():
		mm.set_instance_transform(i, places[i] * Transform3D(Basis.IDENTITY, offset))
		mm.set_instance_color(i, colors[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


## Telões: um de cada lado comprido da mesa (o que se vê na tacada) e um no fundo.
func _build_screens() -> void:
	for a: float in [0.0, PI * 0.5, -PI * 0.5]:
		var root := Node3D.new()
		root.rotation.y = a
		add_child(root)
		var z: float = -FENCE - 1.5
		var y: float = FLOOR_Y + 2.75
		var frame := _mat(Color(0.1, 0.11, 0.15), 0.5)
		_box(Vector3(2.9, 1.3, 0.16), Vector3(0, y, z), frame, root)
		_box(Vector3(2.74, 1.14, 0.02), Vector3(0, y, z + 0.09), _mat(Color(0.03, 0.09, 0.26), 0.4, 0.8), root)
		_box(Vector3(2.74, 0.24, 0.02), Vector3(0, y + 0.45, z + 0.1), _mat(Color(0.65, 0.08, 0.14), 0.4, 0.5), root)
		for x: float in [-1.1, 1.1]:
			_box(Vector3(0.05, TALL - 3.6, 0.05), Vector3(x, FLOOR_Y + 3.6 + (TALL - 3.6) * 0.5, z), frame, root)
		for line: Array in [["LIGA EUA  •  AO VIVO", 0.45, 74, Color.WHITE], ["BRASIL  ×  EUA", 0.08, 120, Color(1.0, 0.85, 0.35)], ["FINAL NACIONAL DE SINUCA", -0.33, 62, Color(0.7, 0.85, 1.0)]]:
			var l := _label(line[0], line[2], line[3], 0.0026)
			l.position = Vector3(0, y + float(line[1]), z + 0.12)
			root.add_child(l)


## Treliça quadrada com holofotes em cima da mesa. Some na vista de cima, como as luminárias.
func _build_truss() -> void:
	var steel := _mat(Color(0.13, 0.14, 0.18), 0.45)
	var lens := _mat(Color(1.0, 0.95, 0.82), 0.3, 5.0)
	var y: float = 1.95
	var hx: float = 1.6
	var hz: float = 1.05
	var parts: Array[MeshInstance3D] = []
	for s: float in [-1.0, 1.0]:
		for dy: float in [0.0, 0.16]:
			parts.append(_box(Vector3(hx * 2.0, 0.03, 0.03), Vector3(0, y + dy, s * hz), steel))
			parts.append(_box(Vector3(0.03, 0.03, hz * 2.0), Vector3(s * hx, y + dy, 0), steel))
		for i: int in 12:
			var bar := _box(Vector3(0.018, 0.22, 0.018), Vector3(-hx + (i + 0.5) * hx / 6.0, y + 0.08, s * hz), steel)
			bar.rotation.z = 0.75 if i % 2 == 0 else -0.75
			parts.append(bar)
		for i: int in 8:
			var bar := _box(Vector3(0.018, 0.22, 0.018), Vector3(s * hx, y + 0.08, -hz + (i + 0.5) * hz / 4.0), steel)
			bar.rotation.x = 0.75 if i % 2 == 0 else -0.75
			parts.append(bar)
		for x: float in [-hx, hx]:
			parts.append(_box(Vector3(0.02, FLOOR_Y + TALL - y, 0.02), Vector3(x, (y + FLOOR_Y + TALL) * 0.5, s * hz), steel))
		for i: int in 4:
			var at := Vector3(-1.2 + i * 0.8, y - 0.12, s * hz)
			var can := _cyl(0.05, 0.085, 0.17, at, steel, 12)
			can.rotation.x = s * 0.5
			var glass := _cyl(0.075, 0.075, 0.01, at + can.basis * Vector3(0, -0.086, 0), lens, 12)
			glass.rotation.x = s * 0.5
			parts.append_array([can, glass])
	for p: MeshInstance3D in parts:
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lamps.append(p)


## Câmera de TV no pedestal, com a luz vermelha de "no ar".
func _tv_camera(pos: Vector3, turn: float) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = turn
	add_child(root)
	var dark := _mat(Color(0.1, 0.11, 0.13), 0.5)
	var gray := _mat(Color(0.3, 0.32, 0.36), 0.5)
	for i: int in 3:
		var leg := _box(Vector3(0.05, 0.05, 0.5), Vector3.ZERO, gray, root)
		leg.basis = Basis(Vector3.UP, i * TAU / 3.0)
		leg.position = leg.basis * Vector3(0, 0.05, 0.22)
	_box(Vector3(0.09, 0.9, 0.09), Vector3(0, 0.5, 0), gray, root)
	_box(Vector3(0.24, 0.26, 0.5), Vector3(0, 1.08, 0), dark, root)
	_box(Vector3(0.15, 0.15, 0.24), Vector3(0, 1.08, 0.34), gray, root)
	_box(Vector3(0.11, 0.11, 0.02), Vector3(0, 1.08, 0.47), _mat(Color(0.2, 0.35, 0.6), 0.1, 0.3), root)
	_box(Vector3(0.05, 0.05, 0.05), Vector3(0, 1.25, 0.2), _mat(Color(1.0, 0.1, 0.08), 0.4, 4.0), root)
