class_name TableView
extends Node3D
## Desenha em 3D o estado 2D da simulação. Não tem lógica de jogo.
## Mapeamento: sim (x, y) -> mundo (x, BALL_RADIUS, y).

const C = preload("res://simulation/constants.gd")
const BALL_SHADER = preload("res://game/ball.gdshader")
const SH_FELT = preload("res://game/shaders/felt.gdshader")
const SH_WOOD = preload("res://game/shaders/wood_polished.gdshader")
const SH_BLOB = preload("res://game/shaders/blob_shadow.gdshader")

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

const CUE_LENGTH: float = 1.45
const RAIL_W: float = 0.06
const FRAME_H: float = C.BALL_RADIUS * 1.4 + 0.025
const FRAME_W: float = 0.13
const EDGE_R: float = 0.028 # arredondado da borda de madeira

## Comprimento atual do taco (maior quando precisa do prolongador).
var cue_length: float = CUE_LENGTH
var cue_stick: Node3D
## Onde o taco bate na branca (-1..1): x = lado, y = altura. Só visual.
var cue_spin: Vector2 = Vector2.ZERO

var _balls: Dictionary = {} # id -> MeshInstance3D
var _shadows: Dictionary = {} # id -> MeshInstance3D (sombra de contato)
var _last_pos: Dictionary = {} # id -> Vector2
var _dropping: Dictionary = {} # id -> Tween da bola caindo na caçapa
var _numbers: Texture2D


func _ready() -> void:
	_build_numbers_atlas()
	_build_table()
	_build_cue()


func _process(_delta: float) -> void:
	# Sombra de contato acompanha cada bola (some quando ela cai na caçapa)
	for id: int in _balls:
		var mi: MeshInstance3D = _balls[id]
		var sh: MeshInstance3D = _shadows[id]
		sh.visible = mi.visible and mi.position.y > 0.0
		sh.position = Vector3(mi.position.x, 0.0015, mi.position.z)


static func to_world(p: Vector2, height: float = C.BALL_RADIUS) -> Vector3:
	return Vector3(p.x, height, p.y)


# --- Materiais e formas -----------------------------------------------------

static func _std(color: Color, roughness: float = 0.6, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _wood(a: Color, b: Color, grain: float = 30.0, rough: float = 0.28) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_WOOD
	m.set_shader_parameter("color_a", a)
	m.set_shader_parameter("color_b", b)
	m.set_shader_parameter("grain_scale", grain)
	m.set_shader_parameter("roughness", rough)
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(top_r: float, bottom_r: float, height: float, pos: Vector3, mat: Material, segs: int = 20, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.height = height
	cyl.bottom_radius = bottom_r
	cyl.top_radius = top_r
	cyl.radial_segments = segs
	cyl.rings = 1
	cyl.material = mat
	mi.mesh = cyl
	mi.position = pos
	parent.add_child(mi)
	return mi


# --- Mesa -------------------------------------------------------------------

func _build_table() -> void:
	var felt := ShaderMaterial.new()
	felt.shader = SH_FELT
	var cushion := ShaderMaterial.new()
	cushion.shader = SH_FELT
	cushion.set_shader_parameter("color", Color(0.04, 0.35, 0.235))
	var wood := _wood(Color(0.6, 0.3, 0.13), Color(0.4, 0.18, 0.07), 34.0, 0.22)
	var wood_dark := _wood(Color(0.34, 0.16, 0.07), Color(0.22, 0.1, 0.04), 20.0, 0.35)
	var rail_w: float = RAIL_W
	var rail_h: float = C.BALL_RADIUS * 1.4
	var frame_h: float = FRAME_H
	var frame_w: float = FRAME_W
	var r: float = EDGE_R
	# Pano
	_box(Vector3(C.TABLE_LENGTH + 0.2, 0.04, C.TABLE_WIDTH + 0.2), Vector3(0, -0.02, 0), felt)
	# Tabelas de borracha (forradas de pano): 4 compridas e 2 curtas, chanfradas nas caçapas
	var seg_len: float = C.HALF_L - C.CORNER_MOUTH - C.SIDE_MOUTH
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cx: float = sx * (C.SIDE_MOUTH + seg_len * 0.5)
			_cushion(Vector3(seg_len, rail_h, rail_w), Vector3(cx, rail_h * 0.5, sy * (C.HALF_W + rail_w * 0.5)), cushion, Vector3(0, 0, sy))
	var short_len: float = C.TABLE_WIDTH - C.CORNER_MOUTH * 2.0
	for sx: float in [-1.0, 1.0]:
		_cushion(Vector3(rail_w, rail_h, short_len), Vector3(sx * (C.HALF_L + rail_w * 0.5), rail_h * 0.5, 0), cushion, Vector3(sx, 0, 0))
	# Moldura de madeira envernizada com a borda de fora arredondada
	var outer_l: float = C.TABLE_LENGTH + (rail_w + frame_w) * 2.0
	var outer_w: float = C.TABLE_WIDTH + (rail_w + frame_w) * 2.0
	for sy: float in [-1.0, 1.0]:
		var z: float = sy * (C.HALF_W + rail_w + (frame_w - r) * 0.5)
		_box(Vector3(outer_l - r * 2.0, frame_h, frame_w - r), Vector3(0, frame_h * 0.5, z), wood)
		_box(Vector3(outer_l - r * 2.0, frame_h - r, r), Vector3(0, (frame_h - r) * 0.5, sy * (outer_w * 0.5 - r * 0.5)), wood)
		var edge := _cyl(r, r, outer_l - r * 2.0, Vector3(0, frame_h - r, sy * (outer_w * 0.5 - r)), wood)
		edge.rotation.z = PI * 0.5
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * (C.HALF_L + rail_w + (frame_w - r) * 0.5)
		_box(Vector3(frame_w - r, frame_h, outer_w - r * 2.0), Vector3(x, frame_h * 0.5, 0), wood)
		_box(Vector3(r, frame_h - r, outer_w - r * 2.0), Vector3(sx * (outer_l * 0.5 - r * 0.5), (frame_h - r) * 0.5, 0), wood)
		var edge2 := _cyl(r, r, outer_w - r * 2.0, Vector3(sx * (outer_l * 0.5 - r), frame_h - r, 0), wood)
		edge2.rotation.x = PI * 0.5
	# Cantos arredondados (quarto de cilindro em pé + bolinha em cima)
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var cxz := Vector2(sx * (outer_l * 0.5 - r), sy * (outer_w * 0.5 - r))
			_cyl(r, r, frame_h - r, Vector3(cxz.x, (frame_h - r) * 0.5, cxz.y), wood)
			var cap := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = r
			sm.height = r * 2.0
			sm.radial_segments = 16
			sm.rings = 8
			sm.material = wood
			cap.mesh = sm
			cap.position = Vector3(cxz.x, frame_h - r, cxz.y)
			add_child(cap)
			# Preenche o miolo do canto entre as duas peças
			_box(Vector3(frame_w - r, frame_h, frame_w - r), Vector3(sx * (outer_l * 0.5 - r - (frame_w - r) * 0.5), frame_h * 0.5, sy * (outer_w * 0.5 - r - (frame_w - r) * 0.5)), wood)
	# Diamantes de madrepérola na moldura
	var pearl := _std(Color(0.96, 0.93, 0.85), 0.15)
	pearl.emission_enabled = true
	pearl.emission = Color(0.9, 0.85, 1.0)
	pearl.emission_energy_multiplier = 0.15
	var mid_z: float = C.HALF_W + rail_w + frame_w * 0.45
	var mid_x: float = C.HALF_L + rail_w + frame_w * 0.45
	for i: int in range(1, 8):
		if i == 4:
			continue
		var x: float = -C.HALF_L + C.TABLE_LENGTH * i / 8.0
		for sy: float in [-1.0, 1.0]:
			_diamond(Vector3(x, frame_h + 0.001, sy * mid_z), pearl)
	for i: int in [1, 2, 3]:
		var y: float = -C.HALF_W + C.TABLE_WIDTH * i / 4.0
		for sx: float in [-1.0, 1.0]:
			_diamond(Vector3(sx * mid_x, frame_h + 0.001, y), pearl)
	# Saia da mesa (mais escura) com friso, e pés torneados até o chão
	_box(Vector3(outer_l - 0.08, 0.2, outer_w - 0.08), Vector3(0, -0.15, 0), wood_dark)
	var trim := _std(Color(0.85, 0.65, 0.3), 0.3, 0.8)
	for sy: float in [-1.0, 1.0]:
		_box(Vector3(outer_l - 0.06, 0.012, 0.012), Vector3(0, -0.06, sy * (outer_w * 0.5 - 0.035)), trim)
	for sx: float in [-1.0, 1.0]:
		_box(Vector3(0.012, 0.012, outer_w - 0.06), Vector3(sx * (outer_l * 0.5 - 0.035), -0.06, 0), trim)
	var floor_y: float = RoomView.FLOOR_Y
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var lx: float = sx * (outer_l * 0.5 - 0.16)
			var lz: float = sy * (outer_w * 0.5 - 0.15)
			_box(Vector3(0.2, 0.22, 0.2), Vector3(lx, -0.14, lz), wood_dark)
			# Perfil torneado: gola, bojo, cintura e base
			_cyl(0.075, 0.09, 0.03, Vector3(lx, -0.265, lz), wood, 16)
			_cyl(0.09, 0.06, 0.05, Vector3(lx, floor_y + 0.065 + 0.04, lz), wood, 16)
			_cyl(0.06, 0.06, maxf(-0.28 - (floor_y + 0.13), 0.005), Vector3(lx, (-0.28 + floor_y + 0.13) * 0.5, lz), wood, 16)
			_cyl(0.1, 0.11, 0.04, Vector3(lx, floor_y + 0.06, lz), wood_dark, 16)
			_cyl(0.09, 0.09, 0.04, Vector3(lx, floor_y + 0.02, lz), _std(Color(0.12, 0.08, 0.06), 0.5), 16)
	# Caçapas: copo de couro com a boca preta funda
	var leather := _std(Color(0.2, 0.11, 0.06), 0.45)
	var hole := _std(Color(0.01, 0.01, 0.012), 1.0)
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		var radius: float = SimTable.pocket_capture(i) * 0.72
		var pp := Vector3(pockets[i].x, 0.0, pockets[i].y)
		# Copo de couro encaixado na tabela, com a boca preta funda
		_cyl(radius + 0.004, radius + 0.004, frame_h + 0.06, pp + Vector3(0, frame_h * 0.5 - 0.03, 0), leather, 20)
		_cyl(radius - 0.004, radius - 0.004, 0.004, pp + Vector3(0, frame_h, 0), hole, 20)
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radius
		torus.outer_radius = radius + 0.016
		torus.rings = 24
		torus.ring_segments = 8
		torus.material = leather
		rim.mesh = torus
		rim.position = pp + Vector3(0, frame_h + 0.002, 0)
		rim.scale = Vector3(1.0, 0.6, 1.0)
		add_child(rim)
	# Marca do foot spot
	_cyl(0.008, 0.008, 0.002, to_world(SimTable.foot_spot(), 0.001), _std(Color(0.7, 0.85, 0.75), 0.9), 12)


## Tabela de borracha: caixa com a quina de cima chanfrada para dentro (perfil de verdade).
func _cushion(size: Vector3, pos: Vector3, mat: Material, outward: Vector3) -> void:
	var mi := _box(size, pos, mat)
	mi.name = "cushion"
	# Friso escuro onde a borracha encontra a madeira
	var along_x: bool = absf(outward.z) > 0.0
	var strip := Vector3(size.x, 0.004, 0.006) if along_x else Vector3(0.006, 0.004, size.z)
	_box(strip, pos + Vector3(0, size.y * 0.5, 0) + outward * (size.x if not along_x else size.z) * 0.5, _std(Color(0.02, 0.18, 0.12), 0.9))


func _diamond(pos: Vector3, mat: Material) -> void:
	var d := _box(Vector3(0.016, 0.003, 0.016), pos, mat)
	d.rotation.y = PI * 0.25
	d.scale = Vector3(0.7, 1.0, 1.3)


# --- Números das bolas (desenhados uma vez numa textura) ---------------------

func _build_numbers_atlas() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = Vector2(512, 512)
	vp.add_child(bg)
	for n: int in range(1, 16):
		var l := Label.new()
		l.text = str(n)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2((n % 4) * 128, (n / 4) * 128)
		l.size = Vector2(128, 128)
		l.add_theme_font_size_override("font_size", 88 if n < 10 else 70)
		l.add_theme_color_override("font_color", Color.WHITE)
		l.add_theme_color_override("font_outline_color", Color.WHITE)
		l.add_theme_constant_override("outline_size", 8)
		vp.add_child(l)
	add_child(vp)
	_numbers = vp.get_texture()


# --- Taco -------------------------------------------------------------------

func _build_cue() -> void:
	cue_stick = Node3D.new()
	add_child(cue_stick)
	var L: float = CUE_LENGTH
	var y0: float = -L * 0.5 # ponta
	# Haste de maple clara, junta de latão, cabo de madeira escura com empunhadura de couro
	var maple := _wood(Color(0.93, 0.8, 0.58), Color(0.82, 0.64, 0.4), 90.0, 0.25)
	var ebony := _wood(Color(0.25, 0.1, 0.06), Color(0.12, 0.05, 0.03), 60.0, 0.2)
	var parts: Array = [
		# [comprimento, raio da ponta, raio de trás, material]
		[0.012, 0.0062, 0.0062, _std(Color(0.2, 0.45, 0.9), 0.9)], # sola com giz azul
		[0.022, 0.0063, 0.0064, _std(Color(0.97, 0.96, 0.92), 0.25)], # anilha branca
		[L * 0.56, 0.0064, 0.0105, maple],
		[0.025, 0.0108, 0.0108, _std(Color(0.92, 0.75, 0.38), 0.2, 0.9)], # junta de latão
		[L * 0.14, 0.0108, 0.0122, ebony],
		[L * 0.18, 0.0124, 0.0136, _std(Color(0.08, 0.07, 0.08), 0.75)], # couro
		[0.012, 0.0137, 0.0137, _std(Color(0.92, 0.75, 0.38), 0.2, 0.9)],
		[0.0, 0.0138, 0.0145, ebony], # resto do cabo (calculado abaixo)
		[0.02, 0.0145, 0.0135, _std(Color(0.05, 0.05, 0.05), 0.9)], # borracha do fim
	]
	var used: float = 0.0
	for p: Array in parts:
		used += float(p[0])
	parts[7][0] = L - used
	var y: float = y0
	for p: Array in parts:
		var h: float = float(p[0])
		# CylinderMesh: top_radius fica em +y (lado do cabo)
		var mi := _cyl(float(p[2]), float(p[1]), h, Vector3(0, y + h * 0.5, 0), p[3], 14, cue_stick)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		y += h
	cue_stick.visible = false


## Posiciona o taco. `power` 0..1 puxa para trás; negativo empurra para frente
## (acompanhamento depois da batida).
func update_cue(cue_pos: Vector2, angle: float, power: float, show: bool, reach: float = 0.0) -> void:
	cue_stick.visible = show
	if not show:
		return
	# Bola longe da borda: o taco ganha um prolongador para alcançar as mãos de quem joga
	cue_length = maxf(CUE_LENGTH, reach)
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var back: Vector3 = (-dir + Vector3(0, _cue_slope(cue_pos, angle), 0)).normalized()
	var x_axis: Vector3 = Vector3.UP.cross(back).normalized()
	var z_axis: Vector3 = x_axis.cross(back).normalized()
	var pull: float = 0.012 + power * 0.25
	# A ponta mira o ponto do efeito na branca (até metade do raio do centro)
	var right: Vector3 = Vector3(-dir.z, 0.0, dir.x)
	var hit: Vector3 = (right * cue_spin.x + Vector3.UP * cue_spin.y) * C.BALL_RADIUS * 0.5
	cue_stick.transform = Transform3D(Basis(x_axis, back * (cue_length / CUE_LENGTH), z_axis), to_world(cue_pos) + hit + back * (C.BALL_RADIUS + pull + cue_length * 0.5))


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
	sphere.radial_segments = 28
	sphere.rings = 14
	var mat := ShaderMaterial.new()
	mat.shader = BALL_SHADER
	var color_index: int = id if id <= 8 else id - 8
	mat.set_shader_parameter("base_color", BALL_COLORS[color_index])
	mat.set_shader_parameter("striped", id >= 9)
	mat.set_shader_parameter("show_dot", id != 0)
	mat.set_shader_parameter("number", id)
	mat.set_shader_parameter("numbers_atlas", _numbers)
	sphere.material = mat
	mi.mesh = sphere
	# Rotação inicial para o número aparecer de lado
	mi.basis = Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.UP, id * 1.7)
	add_child(mi)
	_balls[id] = mi
	# Sombra de contato macia (as bolas "pousam" no pano)
	var sh := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(C.BALL_RADIUS * 3.0, C.BALL_RADIUS * 3.0)
	quad.orientation = PlaneMesh.FACE_Y
	var sm := ShaderMaterial.new()
	sm.shader = SH_BLOB
	sm.set_shader_parameter("strength", 0.5)
	quad.material = sm
	sh.mesh = quad
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)
	_shadows[id] = sh
	return mi


func reset_balls() -> void:
	for tw: Tween in _dropping.values():
		tw.kill()
	_dropping.clear()
	_last_pos.clear()


## Inclinação do taco: o normal é quase deitado, mas perto da tabela ele sobe
## o suficiente para passar por cima da borda (nunca atravessa a madeira).
func _cue_slope(cue_pos: Vector2, angle: float) -> float:
	var back := Vector2.from_angle(angle + PI)
	var s_frame: float = INF
	if not is_zero_approx(back.x):
		s_frame = minf(s_frame, ((C.HALF_L + RAIL_W) * signf(back.x) - cue_pos.x) / back.x)
	if not is_zero_approx(back.y):
		s_frame = minf(s_frame, ((C.HALF_W + RAIL_W) * signf(back.y) - cue_pos.y) / back.y)
	var tip_y: float = C.BALL_RADIUS * (1.0 + cue_spin.y * 0.5)
	var clear_y: float = FRAME_H + 0.018 # raio do taco + folga
	var need: float = (clear_y - tip_y) / maxf(s_frame, 0.02)
	# A tabela de borracha (mais baixa) começa RAIL_W antes da madeira
	need = maxf(need, (C.BALL_RADIUS * 1.4 + 0.016 - tip_y) / maxf(s_frame - RAIL_W, 0.02))
	return clampf(need, 0.08, 0.6)
