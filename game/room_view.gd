class_name RoomView
extends Node3D
## Salão de sinuca: chão de madeira, paredes roxas, neon, luminária e decoração.
## Tudo com formas simples para rodar bem no celular e na Web.

const FLOOR_Y: float = -0.42 # mesa baixa: na altura do quadril/barriga dos personagens chibi (o taco passa abaixo do queixo)
const ROOM_HALF: float = 4.5
const WALL_H: float = 3.2

var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	_build_floor_and_walls()
	_build_lights()
	_build_decor()


func _mat(color: Color, roughness: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(radius_top: float, radius_bottom: float, height: float, pos: Vector3, mat: Material, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius_top
	c.bottom_radius = radius_bottom
	c.height = height
	c.radial_segments = segs
	c.material = mat
	mi.mesh = c
	mi.position = pos
	add_child(mi)
	return mi


func _sphere(radius: float, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	s.material = mat
	mi.mesh = s
	mi.position = pos
	add_child(mi)
	return mi


func _build_floor_and_walls() -> void:
	var size: float = ROOM_HALF * 2.0
	# Chão em tábuas (faixas alternando o tom)
	var plank_a := _mat(Color(0.42, 0.25, 0.16), 0.7)
	var plank_b := _mat(Color(0.37, 0.22, 0.14), 0.7)
	var plank_w: float = 0.3
	var count: int = int(size / plank_w)
	for i: int in count:
		var x: float = -ROOM_HALF + plank_w * (i + 0.5)
		_box(Vector3(plank_w - 0.006, 0.05, size), Vector3(x, FLOOR_Y - 0.025, 0), plank_a if i % 2 == 0 else plank_b)
	# Tapete roxo embaixo da mesa
	_box(Vector3(4.2, 0.01, 3.0), Vector3(0, FLOOR_Y + 0.005, 0), _mat(Color(0.3, 0.16, 0.42), 0.95))

	# Paredes
	var wall := _mat(Color(0.24, 0.15, 0.36), 0.9)
	var wall_low := _mat(Color(0.32, 0.19, 0.13), 0.7) # lambri de madeira
	var y_mid: float = FLOOR_Y + WALL_H * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(size, WALL_H, 0.1), Vector3(0, y_mid, s * ROOM_HALF), wall)
		_box(Vector3(0.1, WALL_H, size), Vector3(s * ROOM_HALF, y_mid, 0), wall)
		_box(Vector3(size, 0.9, 0.12), Vector3(0, FLOOR_Y + 0.45, s * (ROOM_HALF - 0.02)), wall_low)
		_box(Vector3(0.12, 0.9, size), Vector3(s * (ROOM_HALF - 0.02), FLOOR_Y + 0.45, 0), wall_low)
	# Teto
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + WALL_H, 0), _mat(Color(0.12, 0.08, 0.16), 1.0))

	# Faixas de neon no alto das paredes
	var neon_purple := _mat(Color(0.7, 0.35, 1.0), 0.5, 3.0)
	var neon_pink := _mat(Color(1.0, 0.3, 0.7), 0.5, 3.0)
	var neon_y: float = FLOOR_Y + WALL_H - 0.25
	_box(Vector3(size - 0.4, 0.04, 0.04), Vector3(0, neon_y, -ROOM_HALF + 0.08), neon_purple)
	_box(Vector3(0.04, 0.04, size - 0.4), Vector3(-ROOM_HALF + 0.08, neon_y, 0), neon_pink)
	_box(Vector3(0.04, 0.04, size - 0.4), Vector3(ROOM_HALF - 0.08, neon_y, 0), neon_purple)
	_box(Vector3(size - 0.4, 0.04, 0.04), Vector3(0, neon_y, ROOM_HALF - 0.08), neon_pink)

	# Janelas com luz de fim de tarde
	var window := _mat(Color(0.55, 0.75, 1.0), 0.3, 1.4)
	var frame := _mat(Color(0.25, 0.14, 0.09), 0.7)
	for x: float in [-2.2, 0.0, 2.2]:
		_box(Vector3(1.3, 1.2, 0.04), Vector3(x, FLOOR_Y + 1.85, -ROOM_HALF + 0.07), frame)
		_box(Vector3(1.15, 1.05, 0.02), Vector3(x, FLOOR_Y + 1.85, -ROOM_HALF + 0.1), window)
		_box(Vector3(0.05, 1.05, 0.03), Vector3(x, FLOOR_Y + 1.85, -ROOM_HALF + 0.11), frame)
		_box(Vector3(1.15, 0.05, 0.03), Vector3(x, FLOOR_Y + 1.85, -ROOM_HALF + 0.11), frame)

	# Letreiro neon com um "8" na parede lateral
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.2
	torus.outer_radius = 0.24
	torus.material = _mat(Color(0.3, 1.0, 0.7), 0.5, 4.0)
	ring.mesh = torus
	ring.rotation.z = PI * 0.5
	ring.position = Vector3(-ROOM_HALF + 0.1, FLOOR_Y + 2.1, 0.0)
	add_child(ring)
	var ring2 := ring.duplicate() as MeshInstance3D
	ring2.position.y += 0.42
	ring2.scale = Vector3(0.8, 0.8, 0.8)
	add_child(ring2)


func _build_lights() -> void:
	# Luminária em cima da mesa
	var shade := _mat(Color(0.12, 0.1, 0.14), 0.5)
	var bulb := _mat(Color(1.0, 0.85, 0.55), 0.3, 4.0)
	for x: float in [-0.75, 0.75]:
		var cord: float = FLOOR_Y + WALL_H - 0.95
		_lamps.append(_cyl(0.0, 0.006, cord, Vector3(x, 0.95 + cord * 0.5, 0), shade, 6))
		_lamps.append(_cyl(0.07, 0.28, 0.2, Vector3(x, 0.85, 0), shade, 20))
		_lamps.append(_cyl(0.25, 0.25, 0.01, Vector3(x, 0.745, 0), bulb, 20))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 0.7, 0)
	lamp.light_color = Color(1.0, 0.88, 0.7)
	lamp.light_energy = 2.2
	lamp.omni_range = 3.2
	lamp.shadow_enabled = true
	add_child(lamp)
	# Luzes roxas/rosa do salão
	for p: Vector3 in [Vector3(-3.2, 1.5, -3.2), Vector3(3.2, 1.5, -3.2), Vector3(-3.2, 1.5, 3.2), Vector3(3.2, 1.5, 3.2)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(0.75, 0.4, 1.0) if p.x < 0.0 else Color(1.0, 0.4, 0.75)
		l.light_energy = 1.4
		l.omni_range = 4.0
		add_child(l)


func _build_decor() -> void:
	# Plantas nos cantos
	var pot := _mat(Color(0.55, 0.3, 0.2), 0.8)
	var leaf := _mat(Color(0.2, 0.55, 0.25), 0.8)
	for p: Vector2 in [Vector2(-3.9, -3.9), Vector2(3.9, -3.9), Vector2(-3.9, 3.0), Vector2(3.9, 3.0)]:
		_cyl(0.2, 0.15, 0.4, Vector3(p.x, FLOOR_Y + 0.2, p.y), pot)
		for i: int in 7:
			var a: float = i * 0.9
			var h: float = 0.55 + (i % 3) * 0.18
			_sphere(0.18, Vector3(p.x + cos(a) * 0.14, FLOOR_Y + h, p.y + sin(a) * 0.14), leaf)

	# Sofás roxos encostados na parede de trás
	var sofa := _mat(Color(0.38, 0.2, 0.5), 0.9)
	for x: float in [-2.6, 2.6]:
		_box(Vector3(1.6, 0.4, 0.7), Vector3(x, FLOOR_Y + 0.2, -ROOM_HALF + 0.55), sofa)
		_box(Vector3(1.6, 0.5, 0.2), Vector3(x, FLOOR_Y + 0.55, -ROOM_HALF + 0.25), sofa)

	# Balcão com garrafas na parede da direita
	var counter := _mat(Color(0.3, 0.17, 0.1), 0.6)
	_box(Vector3(0.6, 1.0, 2.4), Vector3(ROOM_HALF - 0.4, FLOOR_Y + 0.5, 0.6), counter)
	_box(Vector3(0.2, 0.04, 2.4), Vector3(ROOM_HALF - 0.12, FLOOR_Y + 1.6, 0.6), counter)
	var colors: Array[Color] = [Color(0.2, 0.7, 0.3), Color(0.8, 0.3, 0.2), Color(0.9, 0.7, 0.2), Color(0.3, 0.4, 0.9)]
	for i: int in 9:
		var m := _mat(colors[i % colors.size()], 0.2, 0.6)
		_cyl(0.035, 0.035, 0.22, Vector3(ROOM_HALF - 0.12, FLOOR_Y + 1.73, -0.4 + i * 0.25), m, 8)

	# Suporte de tacos na parede da esquerda
	var wood := _mat(Color(0.75, 0.55, 0.3), 0.5)
	for i: int in 5:
		var cue := _cyl(0.008, 0.016, 1.45, Vector3(-ROOM_HALF + 0.12, FLOOR_Y + 0.75, -2.0 + i * 0.12), wood, 8)
		cue.rotation.x = 0.08


## Esconde as cúpulas das luminárias (atrapalham a visão de cima).
func set_lamps_visible(v: bool) -> void:
	for m: MeshInstance3D in _lamps:
		m.visible = v
