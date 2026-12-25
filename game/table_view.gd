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

## Brilho de cada tipo de bola especial (SpecialBalls.KINDS).
const SPECIAL_COLORS: Dictionary = {"gold": Color(1.0, 0.76, 0.15), "tilt": Color(1.0, 0.5, 0.06), "ice": Color(0.25, 0.8, 1.0)}
## Desenho de cada uma no ball.gdshader (uniform kind).
const SPECIAL_KINDS: Dictionary = {"gold": 1, "tilt": 2, "ice": 3}
const CUE_LENGTH: float = 1.45
const GUIDE_PIECES: int = 1200
const MASTER_GOLD := Color(1.0, 0.76, 0.18) # caminho da branca na Mão de Mestre
const SHADE := Color(0.05, 0.03, 0.1, 0.55) # contorno das fitas, para aparecer em qualquer pano
const RAIL_W: float = 0.06
const FRAME_H: float = C.BALL_RADIUS * 1.4 + 0.025
const FRAME_W: float = 0.13
const EDGE_R: float = 0.028 # arredondado da borda de madeira
const WOOD: Array[Color] = [Color(0.6, 0.3, 0.13), Color(0.4, 0.18, 0.07)]
const WOOD_DARK: Array[Color] = [Color(0.34, 0.16, 0.07), Color(0.22, 0.1, 0.04)]
const TRIM := Color(0.85, 0.65, 0.3)

## Comprimento atual do taco (maior quando precisa do prolongador).
var cue_length: float = CUE_LENGTH
var cue_stick: Node3D
## Onde o taco bate na branca (-1..1): x = lado, y = altura. Só visual.
var cue_spin: Vector2 = Vector2.ZERO
## Inclinação do taco escolhida pelo jogador (radianos).
var cue_elevation: float = 0.0

var skin: String = "" # o desenho da loja em uso (vazio = a mesa do lugar)
var _balls: Dictionary = {} # id -> MeshInstance3D
var _shadows: Dictionary = {} # id -> MeshInstance3D (sombra de contato)
var _last_pos: Dictionary = {} # id -> Vector2
var _dropping: Dictionary = {} # id -> Tween da bola caindo na caçapa
var _numbers: Texture2D
var _felt_mat: ShaderMaterial
var _cushion_mat: ShaderMaterial
var _strip_mat: StandardMaterial3D
var _wood_mat: ShaderMaterial
var _wood_dark_mat: ShaderMaterial
var _trim_mat: StandardMaterial3D
var _trims: Array[MeshInstance3D] = []
var _cue_pivot: Node3D
var _cue_model: Node3D
var _cue_skin: String = ""
## Brilho da Barra de Poder no taco da mesa (de quem está na vez).
var cue_power_fx: CuePowerFx
var _lids: Array[Node3D] = []
var _greedy_rings: Array[MeshInstance3D] = []
var _guide: MultiMeshInstance3D
var _guide_ring: MeshInstance3D
var _guide_rings: MultiMesh # anéis da Mão de Mestre
var _specials: Dictionary = {} # id -> tipo, como em MatchState.specials
var _halos: Dictionary = {} # id -> MeshInstance3D (anel no pano)
var _fuses: Dictionary = {} # id -> Node3D (tampa, pavio e faísca da bola armada)
var _ownerless: Array[int] = [] # bolas sem dono (MatchState.ownerless)
var _spent: Dictionary = {} # especiais que já usaram o poder e seguem sem dono
var _cue_fx: Array[String] = [] # o que as cartas fazem na branca agora (set_cue_fx)
var _cue_fire: CPUParticles3D
var _magnet: Node3D
var _magnet_ball: int = -1
var _mouths: Dictionary = {} # caçapa -> Node3D (boca da Caçapa Gigante)
var _mouth_time: float = 0.0
var _meteor: Node3D # pedra em chamas da carta Meteoro, parada em cima da bola escolhida
var _meteor_ball: int = -1
var _meteor_mark: MeshInstance3D
var _hole_fx: Node3D # disco de luz e poeira girando em volta do Buraco Negro
var _rising: Dictionary = {} # id -> quanto a bola ainda está abaixo do pano (Volta dos Mortos)
var _hole: MeshInstance3D
var _tilt: MeshInstance3D
var _tipped: Vector2 = Vector2.ZERO # para que lado a mesa tombou
var _tip_tween: Tween
var _gliding: Dictionary = {} # id -> quanto falta (Vector2) para a bola chegar ao lugar dela (Redemoinho)
var _arm_rings: Dictionary = {} # id -> anel no pano
var _armed: Array[int] = [] # com a bomba da Bola Explosiva
var _ice_tween: Tween
var _ice: float = 0.0


func _ready() -> void:
	_build_numbers_atlas()
	_build_table()
	_build_cue()
	_build_card_props()


func _process(_delta: float) -> void:
	# Sombra de contato acompanha cada bola (some quando ela cai na caçapa)
	for id: int in _balls:
		var mi: MeshInstance3D = _balls[id]
		var sh: MeshInstance3D = _shadows[id]
		sh.visible = mi.visible and mi.position.y > 0.0
		sh.position = Vector3(mi.position.x, 0.0015, mi.position.z)
	for id: int in _halos:
		var ball: MeshInstance3D = _balls[id]
		_halos[id].visible = _specials.has(id) and ball.visible and ball.position.y > 0.0
		_halos[id].position = Vector3(ball.position.x, 0.002, ball.position.z)
	_chew(_delta)
	_hover_meteor(_delta)
	_follow_cue_fx()
	for id: int in _fuses:
		var ball: MeshInstance3D = _balls[id]
		var fuse: Node3D = _fuses[id]
		fuse.visible = ball.visible
		fuse.position = ball.position
		if _arm_rings.has(id):
			_arm_rings[id].visible = ball.visible
			_arm_rings[id].position = Vector3(ball.position.x, 0.002, ball.position.z)


## Cor da bola: as brancas extras (Chuva de Brancas) têm id a partir de EXTRA_CUE.
static func ball_color(id: int) -> Color:
	if id == 0 or id >= C.EXTRA_CUE:
		return BALL_COLORS[0]
	return BALL_COLORS[id if id <= 8 else id - 8]


## Acende as bolas especiais que ainda valem. As que já usaram o poder continuam sem dono
## (`ownerless`, como em MatchState): mantêm a cara, sem o anel no pano.
func set_specials(specials: Dictionary, ownerless: Array[int] = _ownerless) -> void:
	if specials == _specials and ownerless == _ownerless:
		return
	_ownerless = ownerless.duplicate()
	for id: int in _spent.keys():
		if not id in _ownerless and _balls.has(id):
			_ball_material(id).set_shader_parameter("kind", 0)
			_spent.erase(id)
	for id: int in _specials:
		if not specials.has(id) and _balls.has(id):
			if id in _ownerless:
				_spent[id] = true
			else:
				_ball_material(id).set_shader_parameter("kind", 0)
	_specials = specials.duplicate()
	for id: int in _specials:
		if not _balls.has(id):
			continue
		var color: Color = SPECIAL_COLORS[_specials[id]]
		# Sem dono: a bola vira por inteiro o que faz (ball.gdshader, kind)
		_ball_material(id).set_shader_parameter("kind", SPECIAL_KINDS[_specials[id]])
		_spent.erase(id)
		if not _halos.has(id):
			_halos[id] = _felt_quad(Vector2.ONE * C.BALL_RADIUS * 4.6, "special_ring")
		_quad_material(_halos[id]).set_shader_parameter("color", color)


## A bola usou o poder dela no meio da tacada: apaga já.
func spend_special(id: int) -> void:
	if _specials.has(id):
		var left: Dictionary = _specials.duplicate()
		left.erase(id)
		set_specials(left)


## Bola Explosiva: as bolas armadas ganham o pavio aceso e um anel vermelho no pano, para quem está na vez saber onde
## não tocar.
func show_armed(ids: Array[int]) -> void:
	if ids == _armed:
		return
	for id: int in _armed:
		if not id in ids and _fuses.has(id):
			_fuses[id].queue_free()
			_fuses.erase(id)
			_arm_rings[id].queue_free()
			_arm_rings.erase(id)
	for id: int in ids:
		if _balls.has(id) and not _fuses.has(id):
			_fuses[id] = _make_fuse()
			_arm_rings[id] = _felt_quad(Vector2.ONE * C.BALL_RADIUS * 4.6, "special_ring")
			_quad_material(_arm_rings[id]).set_shader_parameter("color", Color(1.0, 0.2, 0.1))
	_armed = ids.duplicate()


## Tampa de metal, pavio curvo e faísca da bombinha. Fica em pé em cima da bola (não gira
## com ela) e usa o mesmo shader das bolas, para não compilar shader novo na partida.
func _make_fuse() -> Node3D:
	var r: float = C.BALL_RADIUS
	var root := Node3D.new()
	add_child(root)
	var cap := _cyl(r * 0.3, r * 0.34, r * 0.24, Vector3(0, r * 0.98, 0), _fuse_mat(6), 12, root)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var at := Vector3(0, r * 1.08, 0)
	var dir := Vector3.UP
	var tip := at
	for i: int in 4:
		dir = (dir + Vector3(0.45, -0.05, 0.15)).normalized()
		var length: float = r * 0.24
		var seg := _cyl(r * 0.065, r * 0.075, length, Vector3.ZERO, _fuse_mat(4), 6, root)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		seg.basis = Basis(Quaternion(Vector3.UP, dir))
		seg.position = at + dir * length * 0.5
		at += dir * length * 0.92
		tip = at
	var spark := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = r * 0.14
	ball.height = r * 0.28
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = _fuse_mat(5)
	spark.mesh = ball
	spark.position = tip
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(spark)
	var sparks := CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = r * 0.04
	bit.height = r * 0.08
	bit.radial_segments = 4
	bit.rings = 2
	bit.material = _fuse_mat(5)
	sparks.mesh = bit
	sparks.amount = 10
	sparks.lifetime = 0.35
	sparks.direction = Vector3.UP
	sparks.spread = 70.0
	sparks.initial_velocity_min = 0.08
	sparks.initial_velocity_max = 0.2
	sparks.gravity = Vector3(0, -0.4, 0)
	sparks.scale_amount_curve = _shrink_curve()
	sparks.position = tip
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)
	return root


## Meteoro (lendária): a pedra em chamas espera no alto, em cima da bola escolhida, com um
## alvo vermelho no pano; na batida ela despenca (drop_meteor). -1 tira a pedra.
func show_meteor(ball: int) -> void:
	if ball == _meteor_ball:
		return
	_meteor_ball = ball
	if ball < 0 or not _balls.has(ball):
		if _meteor != null and _meteor.visible:
			var out := create_tween()
			out.tween_property(_meteor, "scale", Vector3.ONE * 0.01, 0.25)
			out.tween_callback(_meteor.hide)
		if _meteor_mark != null:
			_meteor_mark.visible = false
		return
	if _meteor == null:
		_meteor = _make_meteor()
		_meteor_mark = _felt_quad(Vector2.ONE * C.BALL_RADIUS * 5.0, "special_ring")
		_quad_material(_meteor_mark).set_shader_parameter("color", Color(1.0, 0.25, 0.08))
	_meteor.visible = true
	_meteor_mark.visible = true
	_meteor.scale = Vector3.ONE * 0.01
	create_tween().tween_property(_meteor, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## A pedra despenca em `at` e chama `landed` quando bate no pano.
func drop_meteor(at: Vector3, landed: Callable) -> void:
	_meteor_ball = -1
	if _meteor_mark != null:
		_meteor_mark.visible = false
	if _meteor == null or not _meteor.visible:
		landed.call()
		return
	var fall := create_tween()
	fall.tween_property(_meteor, "position", at, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(func() -> void:
		_meteor.hide()
		landed.call())


## Buraco Negro (lendária): além do redemoinho no pano, um disco de luz quente girando em
## volta, poeira roxa sendo puxada para dentro e uma luz roxa, como no desenho da carta.
func _show_hole_fx(at: Vector2) -> void:
	if not at.is_finite():
		if _hole_fx != null:
			_hole_fx.visible = false
		return
	if _hole_fx == null:
		_hole_fx = Node3D.new()
		add_child(_hole_fx)
		var disk := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.33
		torus.outer_radius = 0.42
		torus.rings = 40
		torus.ring_segments = 4
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/shaders/accretion_disk.gdshader")
		torus.material = m
		disk.mesh = torus
		var size: float = C.HOLE_CAPTURE * 1.35 / 0.42
		disk.scale = Vector3(size, size * 0.05, size)
		disk.position.y = 0.012
		disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disk.set_meta("spin", true)
		_hole_fx.add_child(disk)
		var dust := CPUParticles3D.new()
		var bit := SphereMesh.new()
		bit.radius = C.BALL_RADIUS * 0.12
		bit.height = C.BALL_RADIUS * 0.24
		bit.radial_segments = 4
		bit.rings = 2
		var dm := StandardMaterial3D.new()
		dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dm.albedo_color = Color(0.8, 0.55, 1.0)
		bit.material = dm
		dust.mesh = bit
		dust.amount = 40
		dust.lifetime = 1.2
		dust.local_coords = true
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		dust.emission_ring_axis = Vector3.UP
		dust.emission_ring_radius = C.HOLE_CAPTURE * 1.6
		dust.emission_ring_inner_radius = C.HOLE_CAPTURE * 1.2
		dust.emission_ring_height = 0.0
		dust.direction = Vector3.ZERO
		dust.spread = 0.0
		dust.initial_velocity_min = 0.0
		dust.initial_velocity_max = 0.0
		dust.gravity = Vector3.ZERO
		dust.radial_accel_min = -0.5
		dust.radial_accel_max = -0.3
		dust.tangential_accel_min = 0.6
		dust.tangential_accel_max = 0.9
		dust.scale_amount_curve = _shrink_curve()
		dust.position.y = 0.01
		dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hole_fx.add_child(dust)
		var light := OmniLight3D.new()
		light.light_color = Color(0.65, 0.3, 1.0)
		light.light_energy = 1.4
		light.omni_range = C.HOLE_CAPTURE * 5.0
		light.position.y = 0.08
		_hole_fx.add_child(light)
	_hole_fx.visible = true
	_hole_fx.position = Vector3(at.x, 0.0, at.y)

const METEOR_HEIGHT: float = 0.3


func _hover_meteor(delta: float) -> void:
	if _hole_fx != null and _hole_fx.visible:
		(_hole_fx.get_child(0) as Node3D).rotate_y(-delta * 2.5)
	if _meteor == null or not _meteor.visible or _meteor_ball < 0 or not _balls.has(_meteor_ball):
		return
	var ball: MeshInstance3D = _balls[_meteor_ball]
	var t: float = Time.get_ticks_msec() * 0.001
	_meteor.position = ball.position + Vector3(0.0, METEOR_HEIGHT + 0.03 * sin(t * 2.0), 0.0)
	(_meteor.get_child(0) as Node3D).rotate(Vector3(0.3, 1.0, 0.2).normalized(), delta * 1.5)
	_meteor_mark.position = Vector3(ball.position.x, 0.0022, ball.position.z)
	_meteor_mark.rotation.y = t * 0.8


func _make_meteor() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = C.BALL_RADIUS * 2.0
	mesh.height = C.BALL_RADIUS * 3.4
	mesh.radial_segments = 7
	mesh.rings = 4
	mesh.material = _fuse_mat(10)
	rock.mesh = mesh
	rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(rock)
	var fire := CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = C.BALL_RADIUS * 0.5
	bit.height = C.BALL_RADIUS
	bit.radial_segments = 5
	bit.rings = 3
	bit.material = _fuse_mat(5)
	fire.mesh = bit
	fire.amount = 18
	fire.lifetime = 0.5
	fire.local_coords = false
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = C.BALL_RADIUS * 1.6
	fire.direction = Vector3(-0.3, 1.0, 0.0)
	fire.spread = 25.0
	fire.initial_velocity_min = 0.12
	fire.initial_velocity_max = 0.3
	fire.gravity = Vector3.ZERO
	fire.scale_amount_curve = _shrink_curve()
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fire)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.45, 0.15)
	glow.light_energy = 1.2
	glow.omni_range = 0.9
	root.add_child(glow)
	return root

## Chuva de Brancas (lendária): cada branca a mais desce num feixe de luz azul, como no desenho.
func _beam(at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = C.BALL_RADIUS * 1.6
	cyl.bottom_radius = C.BALL_RADIUS * 1.1
	cyl.height = 1.2
	cyl.radial_segments = 12
	cyl.rings = 1
	cyl.cap_top = false
	cyl.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(0.45, 0.75, 1.0, 0.9)
	cyl.material = m
	mi.mesh = cyl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at + Vector3(0, 0.6, 0)
	mi.scale = Vector3(0.2, 1.0, 0.2)
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.12)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.55)
	tw.tween_callback(mi.queue_free)


## Volta dos Mortos (lendária): a bola sai da cova como um zumbi (pedido do dono). Primeiro as mãos furam o pano e se
## agarram na beira (`TableFX.zombie_hands`); depois ela sobe aos trancos, balançando de um lado para o outro.
const RISE_WAIT: float = 0.55
const RISE_TIME: float = 1.5


func rise(id: int) -> void:
	if not _balls.has(id):
		return
	var deep: float = C.BALL_RADIUS * 2.3
	_rising[id] = deep
	_balls[id].position.y -= deep
	var tw := create_tween()
	tw.tween_interval(RISE_WAIT)
	tw.tween_method(func(t: float) -> void:
		if not _balls.has(id):
			return
		var mi: MeshInstance3D = _balls[id]
		# Três puxões, cada um com uma escorregada para trás no fim
		var pull: float = (floorf(t * 3.0) + ease(minf(fmod(t * 3.0, 1.0) * 1.5, 1.0), 0.4) - 0.18 * sin(fmod(t * 3.0, 1.0) * PI)) / 3.0
		var v: float = deep * (1.0 - clampf(pull, 0.0, 1.0)) if t < 1.0 else 0.0
		mi.position.y += float(_rising.get(id, 0.0)) - v
		_rising[id] = v
		mi.rotate_z(cos(t * TAU * 3.0) * 0.045), 0.0, 1.0, RISE_TIME)
	tw.tween_callback(func() -> void: _rising.erase(id))


## Redemoinho: a bola já está no lugar novo na física; no desenho ela vai de `from` até lá numa curva, rolando.
const GLIDE_TIME: float = 1.1


func glide(id: int, from: Vector2, wait: float = 0.0) -> void:
	if not _balls.has(id):
		return
	var to: Vector2 = _last_pos[id]
	var way: Vector2 = to - from
	_gliding[id] = -way
	_balls[id].position = to_world(from)
	var tw := create_tween()
	tw.tween_interval(wait)
	tw.tween_method(func(t: float) -> void:
		var spot: Vector2 = to - way * (1.0 - t) + way.orthogonal() * 0.3 * sin(t * PI)
		var offset: Vector2 = spot.clamp(-Vector2(C.HALF_L, C.HALF_W), Vector2(C.HALF_L, C.HALF_W)) - to
		var step: Vector2 = offset - (_gliding[id] as Vector2)
		_gliding[id] = offset
		var mi: MeshInstance3D = _balls[id]
		mi.position += Vector3(step.x, 0.0, step.y)
		if step.length() > 0.00001:
			mi.basis = (Basis(Vector3.UP.cross(Vector3(step.x, 0.0, step.y)).normalized(), step.length() / C.BALL_RADIUS) * mi.basis).orthonormalized(),
		0.0, 1.0, GLIDE_TIME).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void: _gliding.erase(id))


## Onde a bola está no desenho.
func shown_pos(id: int) -> Vector2:
	return _last_pos.get(id, Vector2.ZERO)


## Corte do Samurai: a bola que a branca tocou sobe girando, a espada vem e rebate ela para a caçapa. Na física ela
## já caiu; aqui é só o desenho. `hit` roda na hora do golpe e `landed`, quando ela entra.
const SLICE_UP: float = 0.42
const SLICE_HANG: float = 0.16
const SLICE_FLY: float = 0.36
const SLICE_HEIGHT: float = 0.34
var _sliced: Dictionary = {} # id -> Tween da bola no ar


## Tem bola no ar esperando a espada?
func is_slicing() -> bool:
	return _sliced.values().any(func(tw: Tween) -> bool: return tw.is_valid())


func slice(id: int, from: Vector2, pocket: int, hit: Callable, landed: Callable) -> void:
	var mi: MeshInstance3D = _balls.get(id)
	if mi == null:
		return
	if _dropping.has(id):
		(_dropping[id] as Tween).kill()
	var start: Vector3 = to_world(from)
	var top: Vector3 = start + Vector3.UP * SLICE_HEIGHT
	var goal: Vector3 = to_world(SimTable.pockets()[pocket])
	var turn: Vector3 = Vector3.UP.cross(goal - start).normalized()
	mi.visible = true
	mi.position = start
	var tw := create_tween()
	_dropping[id] = tw
	_sliced[id] = tw
	tw.tween_method(func(t: float) -> void:
		mi.position = start.lerp(top, t)
		mi.rotate_object_local(Vector3.RIGHT, 0.12), 0.0, 1.0, SLICE_UP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(SLICE_HANG)
	tw.tween_callback(hit)
	tw.tween_method(func(t: float) -> void:
		mi.position = top.lerp(goal, t) + Vector3.UP * 0.12 * sin(t * PI)
		if turn != Vector3.ZERO:
			mi.rotate(turn, 0.35), 0.0, 1.0, SLICE_FLY).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_sliced.erase(id)
		_dropping.erase(id)
		landed.call()
		_drop_into_pocket(id, mi, SimTable.pockets()[pocket]))


## Cartas na branca e nas caçapas, como nos desenhos: "fire" (a branca pega fogo), "sticky"
## (chiclete rosa), "ghost" (fantasminha azul) e "magnet" (um ímã em cima da bola que chama a branca; veja `show_magnet`).
func set_cue_fx(fx: Array[String]) -> void:
	if fx == _cue_fx:
		return
	_cue_fx = fx.duplicate()
	for id: int in _balls:
		if id == 0 or id >= C.EXTRA_CUE:
			_ball_material(id).set_shader_parameter("kind", _cue_kind())
	if fx.has("fire") and _cue_fire == null:
		_cue_fire = CPUParticles3D.new()
		var bit := SphereMesh.new()
		bit.radius = C.BALL_RADIUS * 0.38
		bit.height = C.BALL_RADIUS * 0.76
		bit.radial_segments = 5
		bit.rings = 3
		bit.material = _fuse_mat(14)
		_cue_fire.mesh = bit
		_cue_fire.amount = 40
		_cue_fire.lifetime = 0.45
		_cue_fire.local_coords = false
		_cue_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_cue_fire.emission_sphere_radius = C.BALL_RADIUS * 0.9
		_cue_fire.direction = Vector3.UP
		_cue_fire.spread = 20.0
		_cue_fire.initial_velocity_min = 0.06
		_cue_fire.initial_velocity_max = 0.25
		_cue_fire.gravity = Vector3(0, 0.25, 0)
		_cue_fire.scale_amount_curve = _shrink_curve()
		_cue_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_cue_fire)
	if _cue_fire != null:
		_cue_fire.emitting = fx.has("fire")


## Ímã: ele flutua em cima da bola escolhida (-1 = nenhuma).
func show_magnet(ball: int) -> void:
	_magnet_ball = ball
	if ball >= 0 and _magnet == null:
		_magnet = _make_magnet()
	if _magnet != null:
		_magnet.visible = ball >= 0


func _cue_kind() -> int:
	if _cue_fx.has("sticky"):
		return 11
	if _cue_fx.has("ghost"):
		return 12
	return 13 if _cue_fx.has("fire") else 0


func _follow_cue_fx() -> void:
	if _cue_fire != null and _balls.has(0):
		_cue_fire.global_position = _balls[0].global_position
		_cue_fire.visible = _balls[0].visible
	if _magnet != null and _magnet_ball >= 0 and _balls.has(_magnet_ball):
		var t: float = Time.get_ticks_msec() * 0.001
		_magnet.visible = _balls[_magnet_ball].visible
		_magnet.position = _balls[_magnet_ball].position + Vector3.UP * (0.085 + 0.01 * sin(t * 2.5))
		_magnet.rotation.y = t * 0.8


## Ímã de ferradura vermelho com pontas de metal e faíscas azuis, de cabeça para baixo.
func _make_magnet() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var red := _std(Color(0.85, 0.12, 0.12), 0.35)
	var steel := _std(Color(0.8, 0.82, 0.86), 0.25, 0.6)
	var w: float = 0.012
	for s: float in [-1.0, 1.0]:
		_box(Vector3(w, 0.04, w), Vector3(s * 0.016, 0.0, 0), red, root)
		_box(Vector3(w * 1.05, 0.012, w * 1.05), Vector3(s * 0.016, -0.026, 0), steel, root)
	_box(Vector3(0.044, w, w), Vector3(0, 0.026, 0), red, root)
	for n: Node in root.get_children():
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sparks := CPUParticles3D.new()
	var bit := SphereMesh.new()
	bit.radius = 0.0025
	bit.height = 0.005
	bit.radial_segments = 4
	bit.rings = 2
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(0.5, 0.85, 1.0)
	bit.material = bm
	sparks.mesh = bit
	sparks.amount = 8
	sparks.lifetime = 0.5
	sparks.direction = Vector3.DOWN
	sparks.spread = 50.0
	sparks.initial_velocity_min = 0.05
	sparks.initial_velocity_max = 0.15
	sparks.gravity = Vector3.ZERO
	sparks.position.y = -0.03
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sparks)
	root.visible = false
	return root

## Caçapa Gigante (lendária): a caçapa vira uma boca de demônio, com gengiva vermelha e
## dentes em volta de onde ela alcança, que mastigam devagar. Só desenho: a regra é a mesma.
const MOUTH_TEETH: int = 22


## A cor de cada lugar da mesa, para o que tem dono (a boca). A mesma laranja e azul das plaquinhas de nome; na
## dupla, o segundo de cada lado tem a própria.
const OWNER_COLORS: Array[Color] = [Color("ff8a1f"), Color("2f8dff"), Color("ffd23f"), Color("a050ff")]


func _show_mouth(pocket: int, radius: float, owner: int = -1) -> void:
	var mouth: Node3D = _mouths.get(pocket)
	if radius <= 0.0:
		if mouth != null and mouth.visible:
			var out := create_tween()
			out.tween_property(mouth, "scale", Vector3.ONE * 0.01, 0.2).set_ease(Tween.EASE_IN)
			out.tween_callback(mouth.hide)
		return
	if mouth != null and mouth.visible and mouth.get_meta("radius", 0.0) == radius and mouth.get_meta("owner", -1) == owner:
		return
	if mouth != null:
		mouth.queue_free()
	mouth = _make_mouth(pocket, radius, owner)
	_mouths[pocket] = mouth
	mouth.set_meta("radius", radius)
	mouth.set_meta("owner", owner)
	mouth.visible = true
	mouth.scale = Vector3.ONE * 0.01
	create_tween().tween_property(mouth, "scale", Vector3.ONE * radius, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## A boca em tamanho 1 (o nó é escalado pelo alcance da caçapa).
func _make_mouth(pocket: int, radius: float, owner: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var p: Vector2 = SimTable.pockets()[pocket]
	root.position = Vector3(p.x, 0.0, p.y)
	# A garganta: escura no meio, em volta do buraco (que continua aberto)
	var throat := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = minf(0.6, pocket_hole_radius(pocket) / radius)
	ring.outer_radius = 0.9
	ring.rings = 40
	ring.ring_segments = 4
	ring.material = _mouth_mat(9, owner)
	throat.mesh = ring
	throat.scale = Vector3(1.0, 0.02, 1.0)
	throat.position.y = 0.0016 / radius
	throat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(throat)
	var gum := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.04
	torus.rings = 40
	torus.ring_segments = 8
	torus.material = _mouth_mat(7, owner)
	gum.mesh = torus
	gum.scale = Vector3(1.0, 0.45, 1.0)
	gum.position.y = 0.012
	gum.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(gum)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.075
	cone.height = 0.26
	cone.radial_segments = 6
	cone.rings = 1
	cone.material = _fuse_mat(8)
	for t: int in MOUTH_TEETH:
		var a: float = TAU * t / MOUTH_TEETH
		var pivot := Node3D.new()
		pivot.position = Vector3(cos(a), 0.05, sin(a)) * Vector3(0.95, 1.0, 0.95)
		# Dente que cai em cima da madeira sobe para ela
		var at: Vector2 = p + Vector2(cos(a), sin(a)) * 0.95 * radius
		if absf(at.x) > C.HALF_L or absf(at.y) > C.HALF_W:
			pivot.position.y = FRAME_H / radius
		pivot.rotation.y = -a
		root.add_child(pivot)
		var tooth := MeshInstance3D.new()
		tooth.mesh = cone
		# Dentes de tamanhos diferentes, as presas maiores
		var big: float = 1.45 if t % 5 == 0 else 0.8 + 0.25 * float((t * 7) % 3)
		tooth.scale = Vector3.ONE * big
		tooth.position.y = cone.height * 0.5 * big
		tooth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(tooth)
		pivot.set_meta("phase", float(t % 2) * PI)
	return root


## Os dentes abrem e fecham devagar, metade de cada vez, como se a boca mastigasse.
func _chew(delta: float) -> void:
	if _mouths.is_empty():
		return
	_mouth_time += delta
	for mouth: Node3D in _mouths.values():
		if not mouth.visible:
			continue
		for pivot: Node in mouth.get_children():
			if pivot.has_meta("phase"):
				var bite: float = 0.5 + 0.5 * sin(_mouth_time * 3.2 + float(pivot.get_meta("phase")))
				(pivot as Node3D).rotation.z = lerpf(0.15, 0.95, bite) # tomba para dentro


## Gengiva (7) e garganta (9) na cor de quem é a boca.
static func _mouth_mat(kind: int, owner: int) -> ShaderMaterial:
	if owner < 0:
		return _fuse_mat(kind)
	var m: ShaderMaterial = _fuse_mat(kind).duplicate()
	m.set_shader_parameter("owner_color", OWNER_COLORS[owner % OWNER_COLORS.size()])
	return m


static var _fuse_mats: Dictionary = {}


static func _fuse_mat(kind: int) -> ShaderMaterial:
	if not _fuse_mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = BALL_SHADER
		m.set_shader_parameter("kind", kind)
		_fuse_mats[kind] = m
	return _fuse_mats[kind]


static func _shrink_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	return c

func _ball_material(id: int) -> ShaderMaterial:
	return (_balls[id].mesh as SphereMesh).material as ShaderMaterial


func _quad_material(mi: MeshInstance3D) -> ShaderMaterial:
	return (mi.mesh as QuadMesh).material as ShaderMaterial


## Desenho deitado no pano, com um dos shaders de game/shaders.
func _felt_quad(area: Vector2, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = area
	quad.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = load("res://game/shaders/%s.gdshader" % shader)
	quad.material = m
	mi.mesh = quad
	mi.position.y = 0.0012
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi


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
	_felt_mat = felt
	var cushion := ShaderMaterial.new()
	cushion.shader = SH_FELT
	_cushion_mat = cushion
	_strip_mat = _std(Color.BLACK, 0.9)
	var wood := _wood(WOOD[0], WOOD[1], 34.0, 0.22)
	var wood_dark := _wood(WOOD_DARK[0], WOOD_DARK[1], 20.0, 0.35)
	_wood_mat = wood
	_wood_dark_mat = wood_dark
	var rail_w: float = RAIL_W
	var rail_h: float = C.BALL_RADIUS * 1.4
	var frame_h: float = FRAME_H
	var frame_w: float = FRAME_W
	var r: float = EDGE_R
	# Pano, com os buracos das caçapas recortados
	var fx: float = C.HALF_L + rail_w + 0.01
	var fz: float = C.HALF_W + rail_w + 0.01
	_prism(_cut_pockets(_rect_poly(-fx, -fz, fx, fz)), 0.0, -0.04, felt)
	# Tabelas de borracha forradas de pano: as pontas abrem em funil para dentro da caçapa
	var jaw_c: float = rail_w * 1.0 # quanto a ponta de fora avança para o canto
	var jaw_s: float = rail_w * 0.3 # e para a caçapa do meio
	var cushions: Array[PackedVector2Array] = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var zi: float = sy * C.HALF_W
			var zo: float = sy * (C.HALF_W + rail_w)
			cushions.append(PackedVector2Array([
				Vector2(sx * C.SIDE_MOUTH, zi), Vector2(sx * (C.HALF_L - C.CORNER_MOUTH), zi),
				Vector2(sx * (C.HALF_L - C.CORNER_MOUTH + jaw_c), zo), Vector2(sx * (C.SIDE_MOUTH - jaw_s), zo)]))
		var xi: float = sx * C.HALF_L
		var xo: float = sx * (C.HALF_L + rail_w)
		var h: float = C.HALF_W - C.CORNER_MOUTH
		cushions.append(PackedVector2Array([Vector2(xi, -h), Vector2(xi, h), Vector2(xo, h + jaw_c), Vector2(xo, -h - jaw_c)]))
	var cushion_parts: Array[PackedVector2Array] = []
	for cp: PackedVector2Array in cushions:
		cushion_parts.append_array(_cut_pockets(cp))
	_prism(cushion_parts, rail_h, 0.0, cushion).name = "cushion"
	# Moldura de madeira envernizada com a borda de fora arredondada
	var outer_l: float = C.TABLE_LENGTH + (rail_w + frame_w) * 2.0
	var outer_w: float = C.TABLE_WIDTH + (rail_w + frame_w) * 2.0
	for sy: float in [-1.0, 1.0]:
		var z: float = sy * (C.HALF_W + rail_w + (frame_w - r) * 0.5)
		_box(Vector3(outer_l - r * 2.0, frame_h - r, r), Vector3(0, (frame_h - r) * 0.5, sy * (outer_w * 0.5 - r * 0.5)), wood)
		var edge := _cyl(r, r, outer_l - r * 2.0, Vector3(0, frame_h - r, sy * (outer_w * 0.5 - r)), wood)
		edge.rotation.z = PI * 0.5
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * (C.HALF_L + rail_w + (frame_w - r) * 0.5)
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
	# Tampo da moldura (entre a tabela e a borda arredondada), com as caçapas recortadas
	var ix: float = C.HALF_L + rail_w
	var iz: float = C.HALF_W + rail_w
	var ox: float = outer_l * 0.5 - r
	var oz: float = outer_w * 0.5 - r
	var slabs: Array[PackedVector2Array] = []
	for s: PackedVector2Array in [_rect_poly(-ox, iz, ox, oz), _rect_poly(-ox, -oz, ox, -iz), _rect_poly(ix, -iz, ox, iz), _rect_poly(-ox, -iz, -ix, iz)]:
		slabs.append_array(_cut_pockets(s))
	_prism(slabs, frame_h, -0.05, wood)
	# Boca da caçapa: aro de couro escuro em volta do buraco, só em cima da madeira
	var lip := _std(Color(0.07, 0.045, 0.035), 0.35)
	var lips: Array[PackedVector2Array] = []
	var pk: Array[Vector2] = SimTable.pockets()
	for i: int in pk.size():
		var rr: float = pocket_hole_radius(i)
		for half: int in 2:
			var arc := PackedVector2Array()
			for k: int in 17:
				arc.append(pk[i] + Vector2.from_angle(PI * (half + k / 16.0)) * (rr + 0.011))
			for k: int in range(16, -1, -1):
				arc.append(pk[i] + Vector2.from_angle(PI * (half + k / 16.0)) * (rr - 0.001))
			for s: PackedVector2Array in slabs:
				for q: PackedVector2Array in Geometry2D.intersect_polygons(arc, s):
					if not Geometry2D.is_polygon_clockwise(q):
						lips.append(q)
	_prism(lips, frame_h + 0.003, frame_h - 0.01, lip)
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
	_trim_mat = _std(TRIM, 0.3, 0.8)
	for sy: float in [-1.0, 1.0]:
		_trims.append(_box(Vector3(outer_l - 0.06, 0.012, 0.012), Vector3(0, -0.06, sy * (outer_w * 0.5 - 0.035)), _trim_mat))
	for sx: float in [-1.0, 1.0]:
		_trims.append(_box(Vector3(0.012, 0.012, outer_w - 0.06), Vector3(sx * (outer_l * 0.5 - 0.035), -0.06, 0), _trim_mat))
	dress(Color(0.05, 0.42, 0.28))
	var floor_y: float = RoomView.FLOOR_Y
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var lx: float = sx * (outer_l * 0.5 - 0.16)
			var lz: float = sy * (outer_w * 0.5 - 0.15)
			_box(Vector3(0.2, 0.19, 0.2), Vector3(lx, -0.155, lz), wood_dark) # topo abaixo do fundo da caçapa
			# Pé torneado do fundo da caixa até o chão: bojo, cintura e sapata
			var top_y: float = -0.25
			var h: float = maxf(top_y - floor_y, 0.04)
			_cyl(0.075, 0.1, h * 0.45, Vector3(lx, top_y - h * 0.225, lz), wood, 16)
			_cyl(0.1, 0.07, h * 0.35, Vector3(lx, floor_y + h * 0.2 + h * 0.175, lz), wood, 16)
			_cyl(0.1, 0.1, h * 0.2, Vector3(lx, floor_y + h * 0.1, lz), _std(Color(0.12, 0.08, 0.06), 0.5), 16)
	# Caçapas: buraco recortado na mesa, parede de borracha escura e fundo preto
	var hole_wall := _std(Color(0.035, 0.025, 0.022), 0.8)
	hole_wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hole_floor := _std(Color(0.0, 0.0, 0.0), 1.0)
	hole_floor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		_pocket_hole(pockets[i], pocket_hole_radius(i) - 0.001, -0.045, hole_wall, hole_floor, [[frame_h, slabs], [rail_h, cushion_parts]])
	# Marca do foot spot
	_cyl(0.008, 0.008, 0.002, to_world(SimTable.foot_spot(), 0.001), _std(Color(0.7, 0.85, 0.75), 0.9), 12)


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
	_cue_pivot = Node3D.new()
	cue_stick.add_child(_cue_pivot)
	_cue_model = CueModels.build("", CUE_LENGTH)
	_cue_pivot.add_child(_cue_model)
	cue_power_fx = CuePowerFx.new(CUE_LENGTH, -1.0)
	_cue_pivot.add_child(cue_power_fx)
	cue_stick.visible = false


## Troca o taco da mesa pelo de quem vai jogar ("" = o comum).
func set_cue_skin(id: String) -> void:
	if id == _cue_skin:
		return
	_cue_skin = id
	_cue_model.queue_free()
	_cue_model = CueModels.build(id, CUE_LENGTH)
	_cue_pivot.add_child(_cue_model)


## Posiciona o taco. `power` 0..1 puxa para trás; negativo empurra para frente
## (acompanhamento depois da batida).
func update_cue(cue_pos: Vector2, angle: float, power: float, show: bool, reach: float = 0.0) -> void:
	cue_stick.visible = show
	if not show:
		return
	# Bola longe da borda: o taco ganha um prolongador para alcançar as mãos de quem joga
	cue_length = maxf(CUE_LENGTH, reach)
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var back: Vector3 = (-dir + Vector3(0, cue_slope(cue_pos, angle), 0)).normalized()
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
	for id: int in _balls:
		if id >= C.EXTRA_CUE and not balls.any(func(b: SimBall) -> bool: return b.id == id):
			_balls[id].visible = false # as brancas extras só existem durante a tacada
	for b: SimBall in balls:
		var mi: MeshInstance3D = _balls.get(b.id)
		var arrived: bool = b.id >= C.EXTRA_CUE and not b.pocketed and (mi == null or not mi.visible)
		if mi == null:
			mi = _create_ball(b.id)
		if arrived:
			_beam(to_world(b.pos))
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
		mi.position = to_world(b.pos + _gliding.get(b.id, Vector2.ZERO), C.BALL_RADIUS + b.z - float(_rising.get(b.id, 0.0)))
		_last_pos[b.id] = b.pos


## Esta bola está em outro lugar (ou fora) no desenho?
func ball_moved(b: SimBall) -> bool:
	return _balls.has(b.id) and (not _balls[b.id].visible or b.pos.distance_to(_last_pos.get(b.id, b.pos)) > 0.001)


## Bola escorrega para o centro da caçapa e afunda.
func _drop_into_pocket(id: int, mi: MeshInstance3D, pocket: Vector2) -> void:
	var tw := create_tween()
	var center: Vector3 = to_world(pocket)
	tw.tween_property(mi, "position", Vector3(center.x, C.BALL_RADIUS * 0.6, center.z), 0.09)
	# Cai no buraco com gravidade, quica no fundo e some lá embaixo
	var floor_y: float = -0.045 + C.BALL_RADIUS
	tw.tween_property(mi, "position", Vector3(center.x, floor_y, center.z), 0.15).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "position:y", floor_y + 0.012, 0.06).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(mi, "position:y", floor_y, 0.06).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.25)
	tw.tween_property(mi, "position:y", -C.BALL_RADIUS * 4.0, 0.3).set_ease(Tween.EASE_IN)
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
	var cue: bool = id == 0 or id >= C.EXTRA_CUE
	mat.set_shader_parameter("base_color", ball_color(id))
	mat.set_shader_parameter("striped", id >= 9 and not cue)
	mat.set_shader_parameter("show_dot", not cue)
	mat.set_shader_parameter("number", id)
	mat.set_shader_parameter("numbers_atlas", _numbers)
	if cue:
		mat.set_shader_parameter("kind", _cue_kind())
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
	# Mesas menores não usam todas as bolas
	for mi: MeshInstance3D in _balls.values():
		mi.visible = false


## Inclinação do taco: o normal é quase deitado, mas perto da tabela ele sobe
## o suficiente para passar por cima da borda (nunca atravessa a madeira).
## Inclinação do taco (subida por metro): o mínimo para passar por cima da
## tabela, ou mais, se o jogador inclinou o taco (`cue_elevation`).
func cue_slope(cue_pos: Vector2, angle: float) -> float:
	return maxf(_cue_slope(cue_pos, angle), tan(cue_elevation))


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


# --- Mapa e cartas ------------------------------------------------------------

## Veste a mesa: o pano do lugar ou, com `new_skin` (TableSkins), uma mesa da loja.
func dress(felt: Color, new_skin: String = "") -> void:
	skin = new_skin if TableSkins.SKINS.has(new_skin) else ""
	var d: Dictionary = TableSkins.SKINS.get(skin, {})
	var color: Color = d.get("felt", felt)
	_felt_mat.set_shader_parameter("color", color)
	_cushion_mat.set_shader_parameter("color", color.darkened(0.16))
	_strip_mat.albedo_color = color.darkened(0.6)
	_felt_mat.set_shader_parameter("pattern", d.get("pattern", 0))
	_felt_mat.set_shader_parameter("ink", d.get("ink", Color.WHITE))
	_felt_mat.set_shader_parameter("amount", d.get("amount", 0.0))
	for pair: Array in [[_wood_mat, d.get("wood", WOOD)], [_wood_dark_mat, d.get("dark", WOOD_DARK)]]:
		(pair[0] as ShaderMaterial).set_shader_parameter("color_a", pair[1][0])
		(pair[0] as ShaderMaterial).set_shader_parameter("color_b", pair[1][1])
	_trim_mat.albedo_color = d.get("trim", TRIM)
	for t: MeshInstance3D in _trims:
		t.material_override = CueModels.rainbow() if d.get("rainbow", false) else null


func _build_card_props() -> void:
	# Tampas de madeira das caçapas fechadas, com um X vermelho
	var lid_mat := _wood(Color(0.75, 0.45, 0.2), Color(0.5, 0.27, 0.1), 40.0, 0.4)
	var red := _std(Color(0.95, 0.2, 0.22), 0.5)
	red.emission_enabled = true
	red.emission = Color(0.95, 0.15, 0.18)
	red.emission_energy_multiplier = 0.7
	var gold := _std(Color(1.0, 0.75, 0.2), 0.4)
	gold.emission_enabled = true
	gold.emission = Color(1.0, 0.65, 0.15)
	gold.emission_energy_multiplier = 1.8
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		var lid := Node3D.new()
		lid.position = Vector3(pockets[i].x, 0.0, pockets[i].y)
		add_child(lid)
		var r: float = maxf(SimTable.pocket_capture(i) * 0.98, pocket_hole_radius(i) + 0.008)
		# Tampa fina por cima do buraco (não é um copo: fica no nível da madeira)
		_cyl(r, r, 0.012, Vector3(0, FRAME_H, 0), lid_mat, 28, lid)
		for a: float in [PI * 0.25, -PI * 0.25]:
			var bar := _box(Vector3(r * 1.5, 0.006, 0.014), Vector3(0, FRAME_H + 0.008, 0), red, lid)
			bar.rotation.y = a
		lid.visible = false
		_lids.append(lid)
		# Anel dourado das caçapas gulosas (mostra até onde elas alcançam)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.95
		torus.outer_radius = 1.0
		torus.rings = 40
		torus.ring_segments = 6
		torus.material = gold
		ring.mesh = torus
		ring.position = Vector3(pockets[i].x, 0.002, pockets[i].y)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		_greedy_rings.append(ring)
	_hole = _felt_quad(Vector2.ONE * C.HOLE_CAPTURE * 4.0, "black_hole")
	_tilt = _felt_quad(Vector2(C.TABLE_LENGTH, C.TABLE_WIDTH), "tilt_arrows")
	# Um desenho por cima do outro, sempre na mesma ordem: setas, buraco e bolas especiais, mira
	_quad_material(_tilt).render_priority = -1
	_quad_material(_tilt).set_shader_parameter("area", Vector2(C.TABLE_LENGTH, C.TABLE_WIDTH))
	# Tracejado da mira: tracinhos deitados no pano
	var dash := QuadMesh.new()
	dash.size = Vector2(1.0, 1.0)
	dash.orientation = PlaneMesh.FACE_Y
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.vertex_color_use_as_albedo = true
	dm.render_priority = 1
	dash.material = dm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = dash
	mm.instance_count = GUIDE_PIECES
	mm.visible_instance_count = 0
	_guide = MultiMeshInstance3D.new()
	_guide.multimesh = mm
	_guide.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A caixa de corte padrão nasce vazia: cobre a mesa inteira
	_guide.custom_aabb = AABB(Vector3(-1.5, -0.1, -1.0), Vector3(3.0, 0.3, 2.0))
	add_child(_guide)
	_guide_ring = MeshInstance3D.new()
	var gt := TorusMesh.new()
	gt.inner_radius = C.BALL_RADIUS * 0.86
	gt.outer_radius = C.BALL_RADIUS
	gt.rings = 28
	gt.ring_segments = 4
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1, 1, 1)
	gt.material = gm
	_guide_ring.mesh = gt
	_guide_ring.scale.y = 0.3
	_guide_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guide_ring.visible = false
	add_child(_guide_ring)
	var rt := gt.duplicate() as TorusMesh
	var rm := gm.duplicate() as StandardMaterial3D
	rm.vertex_color_use_as_albedo = true
	rt.inner_radius = 0.8
	rt.outer_radius = 1.0
	rt.material = rm
	_guide_rings = MultiMesh.new()
	_guide_rings.transform_format = MultiMesh.TRANSFORM_3D
	_guide_rings.use_colors = true
	_guide_rings.mesh = rt
	_guide_rings.instance_count = 40
	_guide_rings.visible_instance_count = 0
	var rings := MultiMeshInstance3D.new()
	rings.multimesh = _guide_rings
	rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rings.custom_aabb = _guide.custom_aabb
	add_child(rings)


## Mostra na mesa o que as cartas mudaram na física desta tacada.
func show_shot_params(params: ShotParams) -> void:
	for i: int in _lids.size():
		var closed: bool = params.is_blocked(i)
		if closed and not _lids[i].visible:
			# A tampa cai na caçapa
			_lids[i].position.y = 0.35
			create_tween().tween_property(_lids[i], "position:y", 0.0, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		_lids[i].visible = closed
		var giant: bool = float(params.pocket_scale.get(i, 1.0)) > 1.01 and not closed
		_greedy_rings[i].visible = params.capture_of(i) > 1.01 and not closed and not giant
		_show_mouth(i, SimTable.pocket_capture(i) * params.capture_of(i) if giant else 0.0, int(params.pocket_owner.get(i, -1)))
		_greedy_rings[i].scale = Vector3(1.0, 0.1, 1.0) * SimTable.pocket_capture(i) * params.capture_of(i)
	_hole.visible = params.hole.is_finite()
	if _hole.visible:
		_hole.position = Vector3(params.hole.x, 0.0014, params.hole.y)
	_show_hole_fx(params.hole if _hole.visible else Vector2.INF)
	show_armed(params.armed)
	var ice: float = 1.0 if params.friction_scale < 0.9 else 0.0
	if ice != _ice:
		if _ice_tween:
			_ice_tween.kill()
		_ice_tween = create_tween()
		_ice_tween.tween_method(func(v: float) -> void:
			_felt_mat.set_shader_parameter("ice", v)
			_cushion_mat.set_shader_parameter("ice", v * 0.7), _ice, ice, 0.6)
		_ice = ice


## Bola Torta: a mesa inteira cai para o lado `down`, com as setas no pano, e fica assim até a tacada acabar. ZERO volta
## ao plano. É só o desenho: na física quem anda são as bolas.
const TIP_ANGLE: float = 0.1


func tip(down: Vector2) -> void:
	if down == _tipped:
		return
	_tipped = down
	if _tip_tween:
		_tip_tween.kill()
	_tip_tween = create_tween()
	var goal := Vector3(down.y, 0.0, -down.x) * TIP_ANGLE
	_tip_tween.tween_property(self, "rotation", goal, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE if down != Vector2.ZERO else Tween.TRANS_BACK)
	_tilt.visible = down != Vector2.ZERO
	if _tilt.visible:
		_quad_material(_tilt).set_shader_parameter("direction", down)
	for m: ShaderMaterial in [_felt_mat, _cushion_mat]:
		m.set_shader_parameter("cracks", 0.0 if _tilt.visible else 1.0)


## Taco invertido: o cabo fica na frente.
func set_cue_flipped(v: bool) -> void:
	_cue_pivot.rotation.x = PI if v else 0.0


func hide_guide() -> void:
	_guide.multimesh.visible_instance_count = 0
	_guide_rings.visible_instance_count = 0
	_guide_ring.visible = false


## Desenha o traçado do ShotPreview.
func show_guide(trace: Dictionary) -> void:
	if trace.get("whole", false):
		_show_whole(trace)
		return
	_guide_rings.visible_instance_count = 0
	var n: int = _dash_path(trace["cue"], Color(1, 1, 1, 0.95), 0, trace.get("cue_z", PackedFloat32Array()))
	n = _dash_path(trace["target"], Color(1.0, 0.82, 0.3, 0.95), n)
	_guide.multimesh.visible_instance_count = n
	_guide_ring.visible = trace["hit"] != null
	if trace["hit"] != null:
		_guide_ring.position = to_world(trace["hit"], 0.004)


## Mão de Mestre: a tacada inteira em fitas contínuas, dourada com miolo claro para a branca e da cor de cada
## bola, com um anel onde cada uma para e um maior na caçapa em que ela cai.
func _show_whole(trace: Dictionary) -> void:
	_guide_ring.visible = false
	var cue: PackedVector2Array = trace["cue"]
	var balls: Array[Dictionary] = trace["balls"]
	var n: int = _ribbon(cue, SHADE, 0.032, 0, trace["cue_z"])
	for b: Dictionary in balls:
		n = _ribbon(b["path"], SHADE, 0.022, n)
	for b: Dictionary in balls:
		n = _ribbon(b["path"], _path_color(b["id"]), 0.013, n)
	n = _ribbon(cue, MASTER_GOLD, 0.022, n, trace["cue_z"])
	for p: Vector2 in trace["bounces"]:
		n = _piece(n, Basis(Vector3.UP, PI / 4.0).scaled_local(Vector3(0.036, 1.0, 0.036)), to_world(p, 0.006), MASTER_GOLD)
	n = _ribbon(cue, Color(1.0, 0.98, 0.9), 0.008, n, trace["cue_z"])
	_guide.multimesh.visible_instance_count = n
	var r: int = 0
	if trace["hit"] != null:
		r = _ring(r, trace["hit"], C.BALL_RADIUS, Color.WHITE)
	r = _ring(r, cue[-1], 0.06 if trace["cue_pocketed"] else C.BALL_RADIUS, UiKit.ERROR if trace["cue_pocketed"] else MASTER_GOLD)
	for b: Dictionary in balls:
		r = _ring(r, (b["path"] as PackedVector2Array)[-1], 0.06 if b["pocketed"] else C.BALL_RADIUS, _path_color(b["id"]))
	_guide_rings.visible_instance_count = r


## A cor da bola, clareada para aparecer no pano (a preta vira cinza-claro).
static func _path_color(id: int) -> Color:
	return Color(0.82, 0.82, 0.88) if id == 8 else ball_color(id).lightened(0.25)


func _ring(n: int, at: Vector2, radius: float, color: Color) -> int:
	if n >= _guide_rings.instance_count:
		return n
	_guide_rings.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(radius, 0.006, radius)), to_world(at, 0.005)))
	_guide_rings.set_instance_color(n, color)
	return n + 1


func _piece(n: int, basis: Basis, at: Vector3, color: Color) -> int:
	if n >= _guide.multimesh.instance_count:
		return n
	_guide.multimesh.set_instance_transform(n, Transform3D(basis, at))
	_guide.multimesh.set_instance_color(n, color)
	return n + 1


## Fita contínua pelo caminho, juntando em um pedaço só os trechos retos.
func _ribbon(path: PackedVector2Array, color: Color, width: float, n: int, heights: PackedFloat32Array = PackedFloat32Array()) -> int:
	const STRAIGHT: float = 0.9995 # cosseno: até uns 2 graus é a mesma reta
	var from: int = 0
	while from < path.size() - 1:
		var h: float = heights[from] if heights.size() == path.size() else 0.0
		var to: int = from + 1
		var dir: Vector2 = path[from].direction_to(path[to])
		while h <= 0.0 and to + 1 < path.size() and path[to].direction_to(path[to + 1]).dot(dir) > STRAIGHT:
			if heights.size() == path.size() and heights[to + 1] > 0.0:
				break
			to += 1
		var seg: Vector2 = path[to] - path[from]
		var basis := Basis(Vector3.UP, -seg.angle()).scaled_local(Vector3(seg.length() + width * 0.5, 1.0, width))
		n = _piece(n, basis, to_world((path[from] + path[to]) * 0.5, 0.004 if h <= 0.0 else C.BALL_RADIUS + h), color)
		from = to
	return n


## Tracinhos ao longo do caminho, a partir da instância `n`. Devolve a próxima livre.
## `heights` (opcional): altura da bola em cada ponto, para o tracejado subir no pulo.
func _dash_path(path: PackedVector2Array, color: Color, n: int, heights: PackedFloat32Array = PackedFloat32Array()) -> int:
	const DASH: float = 0.034
	const GAP: float = 0.022
	var mm: MultiMesh = _guide.multimesh
	var walked: float = 0.0
	var next_at: float = C.BALL_RADIUS * 1.3
	for i: int in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var seg: Vector2 = path[i] - a
		var len_seg: float = seg.length()
		while len_seg > 0.0 and walked + len_seg >= next_at and n < mm.instance_count:
			var f: float = (next_at - walked) / len_seg
			var p: Vector2 = a + seg * f
			var h: float = 0.0
			if heights.size() == path.size():
				h = lerpf(heights[i - 1], heights[i], f)
			var basis := Basis(Vector3.UP, -seg.angle()).scaled_local(Vector3(DASH, 1.0, 0.008))
			# No ar o tracinho fica na altura do centro da bola (dá para ver o arco do pulo)
			mm.set_instance_transform(n, Transform3D(basis, to_world(p, 0.004 if h <= 0.0 else C.BALL_RADIUS + h)))
			# Vai sumindo com a distância
			mm.set_instance_color(n, Color(color, color.a * clampf(1.15 - next_at / 3.5, 0.25, 1.0)))
			n += 1
			next_at += DASH + GAP
		walked += len_seg
	return n


# --- Geometria com as caçapas recortadas ----------------------------------------

## Raio do buraco de cada caçapa (o que se vê na mesa; a captura da física é outra).
static func pocket_hole_radius(index: int) -> float:
	return 0.052 if SimTable.is_side_pocket(index) else 0.062


static func _circle(c: Vector2, radius: float, n: int = 32) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in n:
		pts.append(c + Vector2.from_angle(TAU * i / n) * radius)
	return pts


static func _rect_poly(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)])


## Tira os círculos das caçapas de um polígono (visto de cima, x/z).
static func _cut_pockets(poly: PackedVector2Array, grow: float = 0.0) -> Array[PackedVector2Array]:
	var parts: Array[PackedVector2Array] = [poly]
	var pockets: Array[Vector2] = SimTable.pockets()
	for i: int in pockets.size():
		var hole: PackedVector2Array = _circle(pockets[i], pocket_hole_radius(i) + grow)
		var next: Array[PackedVector2Array] = []
		for p: PackedVector2Array in parts:
			for q: PackedVector2Array in Geometry2D.clip_polygons(p, hole):
				if not Geometry2D.is_polygon_clockwise(q):
					next.append(q)
		parts = next
	return parts


## Triângulo com a face da frente virada para `n` (a Godot desenha a frente em sentido horário).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	if (b - a).cross(c - a).dot(n) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
	for v: Vector3 in [a, b, c]:
		st.set_normal(n)
		st.add_vertex(v)


## Prisma: os polígonos (x/z) viram peças sólidas de `bottom` até `top`.
func _prism(polys: Array[PackedVector2Array], top: float, bottom: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for poly: PackedVector2Array in polys:
		var idx: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
		for k: int in range(0, idx.size(), 3):
			var a: Vector2 = poly[idx[k]]
			var b: Vector2 = poly[idx[k + 1]]
			var c: Vector2 = poly[idx[k + 2]]
			_tri(st, Vector3(a.x, top, a.y), Vector3(b.x, top, b.y), Vector3(c.x, top, c.y), Vector3.UP)
		var cw: bool = Geometry2D.is_polygon_clockwise(poly)
		for i: int in poly.size():
			var p: Vector2 = poly[i]
			var q: Vector2 = poly[(i + 1) % poly.size()]
			var e: Vector2 = q - p
			var out2 := Vector2(e.y, -e.x).normalized()
			if cw:
				out2 = -out2
			var n := Vector3(out2.x, 0.0, out2.y)
			var p0 := Vector3(p.x, top, p.y)
			var p1 := Vector3(q.x, top, q.y)
			var p2 := Vector3(q.x, bottom, q.y)
			var p3 := Vector3(p.x, bottom, p.y)
			_tri(st, p0, p1, p2, n)
			_tri(st, p0, p2, p3, n)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	add_child(mi)
	return mi


## Buraco da caçapa: parede de borracha escura por dentro e fundo preto.
func _pocket_hole(center: Vector2, radius: float, bottom: float, wall: Material, floor_mat: Material, walls: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 28
	for i: int in n:
		var a0: float = TAU * i / n
		var a1: float = TAU * (i + 1) / n
		var d0 := Vector3(cos(a0), 0.0, sin(a0))
		var d1 := Vector3(cos(a1), 0.0, sin(a1))
		var c := Vector3(center.x, 0.0, center.y)
		var inward: Vector3 = -(d0 + d1).normalized()
		# A parede sobe até a altura do que está em volta: madeira, tabela ou pano
		var mid2: Vector2 = center + Vector2(d0.x + d1.x, d0.z + d1.z).normalized() * (radius + 0.006)
		var top: float = 0.0
		for w: Array in walls:
			for poly: PackedVector2Array in w[1]:
				if Geometry2D.is_point_in_polygon(mid2, poly):
					top = maxf(top, float(w[0]))
		var p0: Vector3 = c + d0 * radius + Vector3(0, top, 0)
		var p1: Vector3 = c + d1 * radius + Vector3(0, top, 0)
		var p2: Vector3 = c + d1 * radius + Vector3(0, bottom, 0)
		var p3: Vector3 = c + d0 * radius + Vector3(0, bottom, 0)
		_tri(st, p0, p1, p2, inward)
		_tri(st, p0, p2, p3, inward)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = wall
	add_child(mi)
	_cyl(radius, radius, 0.002, Vector3(center.x, bottom, center.y), floor_mat, 28)
