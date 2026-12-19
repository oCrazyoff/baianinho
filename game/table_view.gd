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
	var felt := Color(0.03, 0.34, 0.24)
	var cushion := Color(0.025, 0.28, 0.19)
	var wood := Color(0.45, 0.24, 0.11)
	var wood_dark := Color(0.3, 0.15, 0.07)
	var rail_w: float = 0.06
	var rail_h: float = C.BALL_RADIUS * 1.4
	var frame_w: float = 0.13
	var frame_h: float = rail_h + 0.025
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
	# Moldura de madeira, com um friso mais escuro por fora
	var outer_l: float = C.TABLE_LENGTH + (rail_w + frame_w) * 2.0
	var outer_w: float = C.TABLE_WIDTH + (rail_w + frame_w) * 2.0
	for sy: float in [-1.0, 1.0]:
		_box(Vector3(outer_l, frame_h, frame_w), Vector3(0, frame_h * 0.5, sy * (C.HALF_W + rail_w + frame_w * 0.5)), wood, 0.45)
		_box(Vector3(outer_l + 0.02, 0.09, 0.03), Vector3(0, -0.03, sy * (outer_w * 0.5 - 0.005)), wood_dark, 0.5)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(frame_w, frame_h, outer_w), Vector3(sx * (C.HALF_L + rail_w + frame_w * 0.5), frame_h * 0.5, 0), wood, 0.45)
		_box(Vector3(0.03, 0.09, outer_w + 0.02), Vector3(sx * (outer_l * 0.5 - 0.005), -0.03, 0), wood_dark, 0.5)
	# Marcadores (diamantes) na moldura
	var pearl := Color(0.95, 0.92, 0.8)
	for i: int in range(1, 8):
		if i == 4:
			continue
		var x: float = -C.HALF_L + C.TABLE_LENGTH * i / 8.0
		for sy: float in [-1.0, 1.0]:
			_box(Vector3(0.018, 0.004, 0.018), Vector3(x, frame_h + 0.002, sy * (C.HALF_W + rail_w + frame_w * 0.5)), pearl, 0.3)
	for i: int in [1, 2, 3]:
		var y: float = -C.HALF_W + C.TABLE_WIDTH * i / 4.0
		for sx: float in [-1.0, 1.0]:
			_box(Vector3(0.018, 0.004, 0.018), Vector3(sx * (C.HALF_L + rail_w + frame_w * 0.5), frame_h + 0.002, y), pearl, 0.3)
	# Caixa da mesa e pés até o chão
	var foot_y: float = RoomView.FLOOR_Y + 0.06
	var leg_h: float = -0.27 - foot_y
	_box(Vector3(outer_l - 0.12, 0.22, outer_w - 0.12), Vector3(0, -0.16, 0), wood_dark, 0.6)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			_box(Vector3(0.16, leg_h, 0.16), Vector3(sx * (outer_l * 0.5 - 0.22), foot_y + leg_h * 0.5, sy * (outer_w * 0.5 - 0.2)), wood, 0.5)
			_box(Vector3(0.22, 0.06, 0.22), Vector3(sx * (outer_l * 0.5 - 0.22), RoomView.FLOOR_Y + 0.03, sy * (outer_w * 0.5 - 0.2)), wood_dark, 0.5)
	# Caçapas: buraco preto com borda de couro
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		var radius: float = SimTable.pocket_capture(i) * 0.8
		_disc(Vector3(pockets[i].x, frame_h + 0.003, pockets[i].y), radius + 0.012, 0.004, Color(0.16, 0.09, 0.05))
		_disc(Vector3(pockets[i].x, frame_h + 0.006, pockets[i].y), radius, 0.004, Color(0.02, 0.02, 0.02))
	# Marca do foot spot
	_disc(to_world(SimTable.foot_spot(), 0.001), 0.008, 0.002, felt.lightened(0.3))


func _disc(pos: Vector3, radius: float, height: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = height
	cyl.radial_segments = 24
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	cyl.material = mat
	mi.mesh = cyl
	mi.position = pos
	add_child(mi)


const CUE_LENGTH: float = 1.45

var _hands: Node3D
var _bridge_hand: Node3D
var _grip_hand: Node3D


func _cyl_mesh(top_r: float, bottom_r: float, height: float, color: Color, roughness: float = 0.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.height = height
	cyl.bottom_radius = bottom_r
	cyl.top_radius = top_r
	cyl.radial_segments = 14
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	cyl.material = mat
	mi.mesh = cyl
	return mi


func _build_cue() -> void:
	cue_stick = Node3D.new()
	add_child(cue_stick)
	# Taco em 3 partes: ponteira azul, madeira clara e cabo escuro
	var shaft := _cyl_mesh(0.0115, 0.0062, CUE_LENGTH * 0.62, Color(0.86, 0.68, 0.42))
	shaft.position.y = -CUE_LENGTH * 0.5 + CUE_LENGTH * 0.31
	cue_stick.add_child(shaft)
	var butt := _cyl_mesh(0.0145, 0.0115, CUE_LENGTH * 0.38, Color(0.18, 0.08, 0.05), 0.35)
	butt.position.y = CUE_LENGTH * 0.5 - CUE_LENGTH * 0.19
	cue_stick.add_child(butt)
	var tip := _cyl_mesh(0.0062, 0.0062, 0.012, Color(0.2, 0.45, 0.85))
	tip.position.y = -CUE_LENGTH * 0.5 + 0.006
	cue_stick.add_child(tip)
	var ring := _cyl_mesh(0.0118, 0.0118, 0.02, Color(0.95, 0.75, 0.3), 0.3)
	ring.position.y = CUE_LENGTH * 0.5 - CUE_LENGTH * 0.38
	cue_stick.add_child(ring)
	cue_stick.visible = false

	# Mãos (aparecem só na câmera da sua tacada)
	_hands = Node3D.new()
	add_child(_hands)
	_bridge_hand = Node3D.new()
	_hands.add_child(_bridge_hand)
	_grip_hand = Node3D.new()
	cue_stick.add_child(_grip_hand)
	_grip_hand.position.y = -CUE_LENGTH * 0.5 + 0.95
	_grip_hand.visible = false # fica atrás da câmera da tacada
	set_hands_look(Color(0.96, 0.78, 0.64), Color(0.1, 0.1, 0.12))
	_hands.visible = false


## Monta as mãos com a cor da pele e da manga do personagem.
func set_hands_look(skin: Color, sleeve: Color) -> void:
	for n: Node in _bridge_hand.get_children() + _grip_hand.get_children():
		n.queue_free()
	# Mão de apoio: espalmada na mesa, com o taco passando por cima
	var palm := _hand_sphere(skin, 0.042, Vector3(1.2, 0.55, 1.0))
	palm.position = Vector3(0.03, 0.02, 0)
	_bridge_hand.add_child(palm)
	for i: int in 4:
		var f := _hand_sphere(skin, 0.014, Vector3(1.0, 0.8, 2.2))
		f.position = Vector3((i - 1.5) * 0.02, 0.012, 0.045)
		_bridge_hand.add_child(f)
	# Braço vem de trás e da esquerda (sem tampar o taco)
	var arm_dir := Vector3(0.5, 0.2, -0.84).normalized()
	var sleeve_b := _cyl_mesh(0.03, 0.036, 0.22, sleeve, 0.9)
	var y_axis: Vector3 = arm_dir
	var x_axis: Vector3 = y_axis.cross(Vector3.FORWARD).normalized()
	sleeve_b.basis = Basis(x_axis, y_axis, x_axis.cross(y_axis))
	sleeve_b.position = Vector3(0.04, 0.025, 0) + arm_dir * 0.14
	_bridge_hand.add_child(sleeve_b)
	var wrist := _hand_sphere(skin, 0.03, Vector3.ONE)
	wrist.position = arm_dir * 0.03 + Vector3(0.04, 0.02, 0)
	_bridge_hand.add_child(wrist)
	# Mão do taco: fechada em volta do cabo
	var fist := _hand_sphere(skin, 0.035, Vector3(1.1, 1.3, 1.1))
	_grip_hand.add_child(fist)
	var sleeve_g := _cyl_mesh(0.042, 0.047, 0.34, sleeve, 0.9)
	sleeve_g.position = Vector3(0.0, 0.05, -0.17)
	sleeve_g.rotation.x = 1.3
	_grip_hand.add_child(sleeve_g)


func _hand_sphere(color: Color, radius: float, scale_v: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 12
	s.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	s.material = mat
	mi.mesh = s
	mi.scale = scale_v
	return mi


## Posiciona o taco atrás da branca, puxado para trás conforme a força.
## `hands` mostra as mãos do jogador (câmera da tacada).
## Onde o taco bate na branca (-1..1): x = lado, y = altura. Só visual.
var cue_spin: Vector2 = Vector2.ZERO
var _dropping: Dictionary = {} # id -> Tween da bola caindo na caçapa


## Posiciona o taco. `power` 0..1 puxa para trás; negativo empurra para frente
## (acompanhamento depois da batida).
func update_cue(cue_pos: Vector2, angle: float, power: float, show: bool, hands: bool = false) -> void:
	cue_stick.visible = show
	_hands.visible = show and hands
	if not show:
		return
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var back: Vector3 = (-dir + Vector3(0, 0.08, 0)).normalized()
	var x_axis: Vector3 = Vector3.UP.cross(back).normalized()
	var z_axis: Vector3 = x_axis.cross(back).normalized()
	var pull: float = 0.012 + power * 0.25
	# A ponta mira o ponto do efeito na branca (até metade do raio do centro)
	var right: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var hit: Vector3 = (right * cue_spin.x + Vector3.UP * cue_spin.y) * C.BALL_RADIUS * 0.5
	cue_stick.transform = Transform3D(Basis(x_axis, back, z_axis), to_world(cue_pos) + hit + back * (C.BALL_RADIUS + pull + CUE_LENGTH * 0.5))
	# Mão de apoio fica parada na mesa, um pouco atrás da bola
	_bridge_hand.position = to_world(cue_pos, 0.0) - dir * 0.2 + right * hit.dot(right)
	_bridge_hand.basis = Basis.looking_at(-dir, Vector3.UP)


## Desenha as bolas. Com `dt` > 0 (durante a jogada) o giro vem do `spin` da
## simulação, então dá para ver a bola deslizando, rolando e com efeito.
func sync_balls(balls: Array[SimBall], dt: float = 0.0) -> void:
	for b: SimBall in balls:
		var mi: MeshInstance3D = _balls.get(b.id)
		if mi == null:
			mi = _create_ball(b.id)
		if b.pocketed:
			if mi.visible and dt > 0.0 and not _dropping.has(b.id):
				_drop_into_pocket(b.id, mi, b.pos)
			elif not _dropping.has(b.id):
				mi.visible = false
			_last_pos[b.id] = b.pos
			continue
		if _dropping.has(b.id):
			(_dropping[b.id] as Tween).kill()
			_dropping.erase(b.id)
		mi.visible = true
		if dt > 0.0:
			var turn: float = b.spin.length() * dt / C.BALL_RADIUS
			if turn > 0.000001:
				var axis: Vector3 = Vector3.UP.cross(Vector3(b.spin.x, 0, b.spin.y)).normalized()
				mi.basis = Basis(axis, turn) * mi.basis
			if b.side != 0.0:
				mi.basis = Basis(Vector3.UP, -b.side * dt / C.BALL_RADIUS) * mi.basis
			mi.basis = mi.basis.orthonormalized()
		else:
			var delta: Vector2 = b.pos - _last_pos.get(b.id, b.pos)
			var dist: float = delta.length()
			if dist > 0.00001 and dist < 0.5:
				var axis2: Vector3 = Vector3.UP.cross(Vector3(delta.x, 0, delta.y)).normalized()
				mi.basis = (Basis(axis2, dist / C.BALL_RADIUS) * mi.basis).orthonormalized()
		mi.position = to_world(b.pos)
		_last_pos[b.id] = b.pos


## Bola escorrega para o centro da caçapa e afunda.
func _drop_into_pocket(id: int, mi: MeshInstance3D, pocket: Vector2) -> void:
	var tw := create_tween()
	var center: Vector3 = to_world(pocket)
	tw.tween_property(mi, "position", Vector3(center.x, C.BALL_RADIUS * 0.6, center.z), 0.09)
	tw.tween_property(mi, "position", Vector3(center.x, -C.BALL_RADIUS * 2.5, center.z), 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		mi.visible = false
		_dropping.erase(id))
	_dropping[id] = tw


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
	for tw: Tween in _dropping.values():
		tw.kill()
	_dropping.clear()
	_last_pos.clear()
