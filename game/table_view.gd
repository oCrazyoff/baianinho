class_name TableView
extends Node3D
## Desenha em 3D o estado 2D da simulação. Não tem lógica de jogo.
## Mapeamento: sim (x, y) -> mundo (x, BALL_RADIUS, y).

const C = preload("res://simulation/constants.gd")
const BALL_SHADER = preload("res://game/ball.gdshader")

const BALL_COLORS: Array[Color] = [
	Color(0.97, 0.96, 0.9), # 0 branca
	Color(0.98, 0.78, 0.1), # 1 amarela
	Color(0.1, 0.3, 0.85), # 2 azul
	Color(0.85, 0.12, 0.1), # 3 vermelha
	Color(0.45, 0.15, 0.6), # 4 roxa
	Color(0.98, 0.45, 0.08), # 5 laranja
	Color(0.08, 0.55, 0.25), # 6 verde
	Color(0.5, 0.1, 0.12), # 7 vinho
	Color(0.05, 0.05, 0.05), # 8 preta
]

var _balls: Dictionary = {} # id -> MeshInstance3D
var _last_pos: Dictionary = {} # id -> Vector2
var cue_stick: Node3D


func _ready() -> void:
	_build_table()
	_build_cue()


static func to_world(p: Vector2, height: float = C.BALL_RADIUS) -> Vector3:
	return Vector3(p.x, height, p.y)


func _box(size: Vector3, pos: Vector3, color: Color, roughness: float = 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	add_child(mi)
	return mi


func _build_table() -> void:
	var felt := Color(0.07, 0.45, 0.28)
	var cushion := Color(0.05, 0.36, 0.22)
	var wood := Color(0.36, 0.2, 0.1)
	var rail_w: float = 0.07
	var rail_h: float = C.BALL_RADIUS * 1.4
	var frame_w: float = 0.14
	# Pano
	_box(Vector3(C.TABLE_LENGTH + 0.2, 0.04, C.TABLE_WIDTH + 0.2), Vector3(0, -0.02, 0), felt, 1.0)
	# Tabelas compridas (4 pedaços, com abertura no meio)
	var seg_len: float = C.HALF_L - C.CORNER_MOUTH - C.SIDE_MOUTH
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx: float = sx * (C.SIDE_MOUTH + seg_len * 0.5)
			_box(Vector3(seg_len, rail_h, rail_w), Vector3(cx, rail_h * 0.5, sy * (C.HALF_W + rail_w * 0.5)), cushion)
	# Tabelas curtas
	var short_len: float = C.TABLE_WIDTH - C.CORNER_MOUTH * 2.0
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(rail_w, rail_h, short_len), Vector3(sx * (C.HALF_L + rail_w * 0.5), rail_h * 0.5, 0), cushion)
	# Moldura de madeira
	var outer_l: float = C.TABLE_LENGTH + (rail_w + frame_w) * 2.0
	var outer_w: float = C.TABLE_WIDTH + (rail_w + frame_w) * 2.0
	for sy: float in [-1.0, 1.0]:
		_box(Vector3(outer_l, rail_h + 0.02, frame_w), Vector3(0, (rail_h + 0.02) * 0.5, sy * (C.HALF_W + rail_w + frame_w * 0.5)), wood, 0.6)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(frame_w, rail_h + 0.02, outer_w), Vector3(sx * (C.HALF_L + rail_w + frame_w * 0.5), (rail_h + 0.02) * 0.5, 0), wood, 0.6)
	# Base / pés
	_box(Vector3(outer_l - 0.1, 0.5, outer_w - 0.1), Vector3(0, -0.3, 0), wood.darkened(0.3), 0.7)
	# Caçapas
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		var radius: float = SimTable.pocket_capture(i) + 0.012
		cyl.top_radius = radius
		cyl.bottom_radius = radius
		cyl.height = 0.004
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.02, 0.02, 0.02)
		cyl.material = mat
		mi.mesh = cyl
		mi.position = Vector3(pockets[i].x, rail_h + 0.022, pockets[i].y)
		add_child(mi)
	# Marcação do head spot
	var dot := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.008
	dm.bottom_radius = 0.008
	dm.height = 0.002
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = felt.lightened(0.3)
	dm.material = dmat
	dot.mesh = dm
	dot.position = to_world(SimTable.foot_spot(), 0.001)
	add_child(dot)


func _build_cue() -> void:
	cue_stick = Node3D.new()
	add_child(cue_stick)
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.height = 1.45
	cyl.bottom_radius = 0.0065 # ponta (perto da bola)
	cyl.top_radius = 0.014 # cabo
	cyl.radial_segments = 12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.7, 0.45)
	cyl.material = mat
	mi.mesh = cyl
	mi.name = "Mesh"
	cue_stick.add_child(mi)
	cue_stick.visible = false


## Posiciona o taco atrás da branca, puxado para trás conforme a força.
func update_cue(cue_pos: Vector2, angle: float, power: float, show: bool) -> void:
	cue_stick.visible = show
	if not show:
		return
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var back: Vector3 = (-dir + Vector3(0, 0.08, 0)).normalized()
	var x_axis: Vector3 = Vector3.UP.cross(back).normalized()
	var z_axis: Vector3 = x_axis.cross(back).normalized()
	var mesh: MeshInstance3D = cue_stick.get_node("Mesh")
	var length: float = (mesh.mesh as CylinderMesh).height
	var pull: float = 0.015 + power * 0.25
	cue_stick.transform = Transform3D(Basis(x_axis, back, z_axis), to_world(cue_pos) + back * (C.BALL_RADIUS + pull + length * 0.5))


func sync_balls(balls: Array[SimBall]) -> void:
	for b: SimBall in balls:
		var mi: MeshInstance3D = _balls.get(b.id)
		if mi == null:
			mi = _create_ball(b.id)
		mi.visible = not b.pocketed
		if b.pocketed:
			_last_pos[b.id] = b.pos
			continue
		var prev: Vector2 = _last_pos.get(b.id, b.pos)
		var delta: Vector2 = b.pos - prev
		var dist: float = delta.length()
		if dist > 0.00001 and dist < 0.5:
			var axis: Vector3 = Vector3.UP.cross(Vector3(delta.x, 0, delta.y)).normalized()
			mi.basis = (Basis(axis, dist / C.BALL_RADIUS) * mi.basis).orthonormalized()
		mi.position = to_world(b.pos)
		_last_pos[b.id] = b.pos


func _create_ball(id: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = C.BALL_RADIUS
	sphere.height = C.BALL_RADIUS * 2.0
	sphere.radial_segments = 20
	sphere.rings = 10
	var mat := ShaderMaterial.new()
	mat.shader = BALL_SHADER
	var color_index: int = id if id <= 8 else id - 8
	mat.set_shader_parameter("base_color", BALL_COLORS[color_index])
	mat.set_shader_parameter("striped", id >= 9)
	mat.set_shader_parameter("show_dot", id != 0)
	sphere.material = mat
	mi.mesh = sphere
	# Rotação inicial para o círculo aparecer de lado
	mi.basis = Basis(Vector3.RIGHT, -PI * 0.5)
	add_child(mi)
	_balls[id] = mi
	return mi


func reset_balls() -> void:
	_last_pos.clear()
