class_name ChibiCharacter
extends Node3D
## Personagem chibi feito só com formas simples (esferas, cápsulas e caixas),
## com sombreado de desenho animado (toon) e contorno preto (casco invertido).
## Olha para +Z. Altura total ~1,1 m (cabeça grande, corpo pequeno).
## Meta visual: .claude/skills/visao-1-0 (arte de referência da 1.0).

## Visual: {skin, hair, hair_style, top, accent, pants, shoes, accessory, logo, eyes, brow_angle}
var look: Dictionary = {}
var pose: String = "idle":
	set(v):
		pose = v
		_apply_pose()

const OUTLINE_COLOR := Color(0.07, 0.04, 0.09)
const OUTLINE_SIZE: float = 0.0065
const UPPER_Y: float = 0.25

static var _outline_mat: StandardMaterial3D
static var _mat_cache: Dictionary = {}

var _upper: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _time: float = 0.0
var _phase: float = 0.0


func _init(p_look: Dictionary = {}) -> void:
	look = p_look


func _ready() -> void:
	_phase = float(get_instance_id() % 100) * 0.37
	rebuild()


func rebuild() -> void:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_build()
	_apply_pose()


func _process(delta: float) -> void:
	_time += delta
	if _upper == null:
		return
	var breath: float = sin(_time * 2.2 + _phase)
	if pose == "idle":
		_upper.position.y = UPPER_Y + breath * 0.006
		_head.rotation.y = sin(_time * 0.6 + _phase) * 0.15
	else:
		_upper.position.y = UPPER_Y
		_head.rotation.y = 0.0


# --- materiais --------------------------------------------------------------

static func _outline() -> StandardMaterial3D:
	if _outline_mat == null:
		_outline_mat = StandardMaterial3D.new()
		_outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_outline_mat.albedo_color = OUTLINE_COLOR
		_outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT
		_outline_mat.grow = true
		_outline_mat.grow_amount = OUTLINE_SIZE
	return _outline_mat


## Material toon (sombra em degraus). Com contorno por padrão.
static func toon(color: Color, outline: bool = true) -> StandardMaterial3D:
	var key := "%s|%s" % [color.to_html(), outline]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.85
	m.rim_enabled = true
	m.rim = 0.25
	m.rim_tint = 0.6
	if outline:
		m.next_pass = _outline()
	_mat_cache[key] = m
	return m


# --- formas -----------------------------------------------------------------

func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, scale_v: Vector3 = Vector3.ONE, segs: int = 16, outline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segs
	s.rings = maxi(segs / 2, 6)
	s.material = toon(color, outline)
	mi.mesh = s
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, outline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 16
	c.rings = 6
	c.material = toon(color, outline)
	mi.mesh = c
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color, outline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 16
	c.material = toon(color, outline)
	mi.mesh = c
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, outline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = toon(color, outline)
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


func _c(key: String, fallback: Color) -> Color:
	return look.get(key, fallback)


# --- construção -------------------------------------------------------------

func _build() -> void:
	var skin := _c("skin", Color(0.96, 0.78, 0.64))
	var hair := _c("hair", Color(0.08, 0.06, 0.06))
	var top := _c("top", Color(0.1, 0.1, 0.12))
	var accent := _c("accent", Color(1.0, 0.6, 0.15))
	var pants := _c("pants", Color(0.1, 0.1, 0.12))
	var shoes := _c("shoes", Color(0.95, 0.95, 0.95))
	var shoe_upper: Color = _c("shoe_upper", accent if accent.v > 0.3 else Color(0.85, 0.2, 0.15))

	# Tênis: sola branca grossa + parte de cima colorida
	for sx: float in [-1.0, 1.0]:
		var sole := _box(self, Vector3(0.11, 0.035, 0.19), Vector3(sx * 0.08, 0.018, 0.035), shoes)
		sole.name = "Sole"
		_sphere(self, 0.065, Vector3(sx * 0.08, 0.06, 0.03), shoe_upper, Vector3(0.85, 0.6, 1.35), 14)
		_box(self, Vector3(0.05, 0.012, 0.06), Vector3(sx * 0.08, 0.095, 0.06), shoes, false) # cadarço
		# Calça de moletom com punho
		_capsule(self, 0.072, 0.24, Vector3(sx * 0.078, 0.2, 0.0), pants)
		_cyl(self, 0.062, 0.045, Vector3(sx * 0.078, 0.105, 0.0), pants.darkened(0.25))

	# Parte de cima (inclina na pose de mira)
	_upper = Node3D.new()
	_upper.position = Vector3(0, UPPER_Y, 0)
	add_child(_upper)

	var torso := _capsule(_upper, 0.175, 0.44, Vector3(0, 0.2, 0), top)
	torso.scale = Vector3(1.0, 1.0, 0.88)
	_cyl(_upper, 0.15, 0.045, Vector3(0, 0.02, 0), top.darkened(0.2)) # barra do moletom
	_box(_upper, Vector3(0.19, 0.075, 0.03), Vector3(0, 0.1, 0.145), top.darkened(0.12)) # bolso canguru
	# Gola de capuz em volta do pescoço + capuz nas costas
	var collar := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.06
	torus.outer_radius = 0.125
	torus.rings = 16
	torus.ring_segments = 10
	torus.material = toon(top.darkened(0.08))
	collar.mesh = torus
	collar.position = Vector3(0, 0.4, -0.005)
	collar.scale = Vector3(1.0, 0.7, 0.9)
	_upper.add_child(collar)
	_sphere(_upper, 0.12, Vector3(0, 0.38, -0.11), top.darkened(0.1), Vector3(1.25, 0.8, 0.7), 14)
	# Cordões do capuz
	var string_col := Color(0.92, 0.9, 0.88) if top.v < 0.5 else Color(0.2, 0.2, 0.22)
	for sx: float in [-1.0, 1.0]:
		_capsule(_upper, 0.008, 0.1, Vector3(sx * 0.035, 0.33, 0.152), string_col, false)
	# Logo no peito (coroa)
	if look.get("logo", true):
		var logo := Node3D.new()
		logo.position = Vector3(0, 0.26, 0.158)
		_upper.add_child(logo)
		_box(logo, Vector3(0.085, 0.022, 0.01), Vector3(0, 0, 0), accent, false)
		for i: int in 3:
			var spike := _box(logo, Vector3(0.018, 0.04, 0.01), Vector3((i - 1) * 0.033, 0.026, 0), accent, false)
			spike.rotation.z = (i - 1) * -0.35

	# Braços (pivô no ombro)
	_arm_l = _make_arm(Vector3(-0.175, 0.33, 0), top, skin)
	_arm_r = _make_arm(Vector3(0.175, 0.33, 0), top, skin)

	# Cabeça
	_head = Node3D.new()
	_head.position = Vector3(0, 0.63, 0)
	_upper.add_child(_head)
	_sphere(_head, 0.2, Vector3.ZERO, skin, Vector3(1.05, 0.96, 0.96), 24)
	_sphere(_head, 0.08, Vector3(0, -0.15, 0.02), skin, Vector3(1.4, 0.8, 1.2), 12, false) # queixo/bochechas
	for sx: float in [-1.0, 1.0]:
		_sphere(_head, 0.036, Vector3(sx * 0.205, -0.02, 0.0), skin, Vector3(0.55, 1.0, 0.9), 10)
	_build_face(skin)
	_build_hair(hair)
	_build_accessory()


func _make_arm(shoulder: Vector3, top: Color, skin: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = shoulder
	_upper.add_child(pivot)
	_capsule(pivot, 0.058, 0.27, Vector3(0, -0.12, 0), top)
	_cyl(pivot, 0.05, 0.035, Vector3(0, -0.245, 0), top.darkened(0.2))
	_sphere(pivot, 0.047, Vector3(0, -0.285, 0), skin, Vector3.ONE, 12)
	pivot.rotation.z = 0.12 * signf(shoulder.x)
	return pivot


func _build_face(skin: Color) -> void:
	var dark := Color(0.08, 0.05, 0.06)
	var iris: Color = _c("eyes", Color(0.38, 0.22, 0.12))
	var brow_angle: float = float(look.get("brow_angle", 1.0))
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 0.08
		# Olho grande estilo anime: fundo escuro, íris clara embaixo e dois brilhos
		_sphere(_head, 0.044, Vector3(ex, -0.03, 0.168), dark, Vector3(0.82, 1.28, 0.32), 14, false)
		_sphere(_head, 0.03, Vector3(ex, -0.05, 0.178), iris, Vector3(0.85, 0.7, 0.25), 12, false)
		_sphere(_head, 0.014, Vector3(ex + sx * 0.012, -0.005, 0.185), Color.WHITE, Vector3(1.0, 1.15, 0.5), 8, false)
		_sphere(_head, 0.007, Vector3(ex - sx * 0.012, -0.06, 0.186), Color.WHITE, Vector3.ONE, 6, false)
		# Linha da pálpebra
		var lid := _box(_head, Vector3(0.082, 0.012, 0.012), Vector3(ex, 0.025, 0.176), dark, false)
		lid.rotation.z = -sx * 0.12
		# Sobrancelha grossa (ângulo define a expressão)
		var brow := _box(_head, Vector3(0.075, 0.02, 0.014), Vector3(sx * 0.085, 0.07, 0.172), Color(0.07, 0.04, 0.03), false)
		brow.rotation.z = sx * 0.28 * brow_angle
		# Bochecha rosada
		_sphere(_head, 0.026, Vector3(sx * 0.125, -0.085, 0.142), skin.lerp(Color(1.0, 0.42, 0.45), 0.45), Vector3(1.3, 0.55, 0.35), 8, false)
	# Narizinho e boca
	_sphere(_head, 0.01, Vector3(0, -0.075, 0.19), skin.darkened(0.15), Vector3.ONE, 6, false)
	var mouth := _box(_head, Vector3(0.042, 0.011, 0.01), Vector3(0, -0.115, 0.172), Color(0.4, 0.13, 0.12), false)
	mouth.rotation.x = -0.5


func _build_hair(hair: Color) -> void:
	var style: String = look.get("hair_style", "curly")
	match style:
		"curly":
			# Base que cobre o couro cabeludo
			_sphere(_head, 0.212, Vector3(0, 0.035, -0.02), hair, Vector3(1.04, 0.96, 1.0), 18)
			# Cachos grandes por cima (o contorno de cada um desenha os cachos)
			var n: int = 40
			for i: int in n:
				var t: float = (i + 0.5) / n
				var y: float = 1.0 - t * 1.3
				var r: float = sqrt(maxf(0.0, 1.0 - y * y))
				var a: float = i * 2.39996
				var d := Vector3(cos(a) * r, y, sin(a) * r)
				if d.z > 0.3 and d.y < 0.5:
					continue # deixa o rosto livre
				if d.y < -0.35:
					continue
				var size: float = 0.07 + 0.025 * fmod(i * 0.618, 1.0)
				var tone: Color = hair.lightened(0.14) if i % 3 == 0 else (hair.lightened(0.06) if i % 3 == 1 else hair)
				_sphere(_head, size, d * 0.215 + Vector3(0, 0.035, 0), tone, Vector3.ONE, 10)
			# Franja de cachos caindo na testa
			for i: int in 6:
				var fx: float = (i - 2.5) * 0.058
				_sphere(_head, 0.056, Vector3(fx, 0.125 - absf(fx) * 0.35, 0.155 - absf(fx) * 0.25), hair, Vector3.ONE, 10)
		"long":
			_sphere(_head, 0.218, Vector3(0, 0.03, -0.02), hair, Vector3(1.04, 0.97, 1.0), 20)
			var back := _capsule(_head, 0.17, 0.52, Vector3(0, -0.18, -0.08), hair)
			back.scale = Vector3(1.2, 1.0, 0.6)
			for sx: float in [-1.0, 1.0]:
				var lock := _capsule(_head, 0.065, 0.4, Vector3(sx * 0.18, -0.16, 0.07), hair)
				lock.rotation.z = sx * 0.08
			for i: int in 5:
				var fx: float = (i - 2.0) * 0.058
				_sphere(_head, 0.058, Vector3(fx, 0.13 - absf(fx) * 0.3, 0.15 - absf(fx) * 0.2), hair, Vector3(1.0, 0.85, 0.7), 10)
		"short":
			_sphere(_head, 0.212, Vector3(0, 0.04, -0.015), hair, Vector3(1.04, 0.9, 1.0), 18)
			for i: int in 5:
				var fx: float = (i - 2.0) * 0.055
				_sphere(_head, 0.05, Vector3(fx, 0.135 - absf(fx) * 0.3, 0.15 - absf(fx) * 0.2), hair, Vector3(1.0, 0.7, 0.7), 10)


func _build_accessory() -> void:
	var acc: String = look.get("accessory", "none")
	var accent := _c("accent", Color(1.0, 0.6, 0.15))
	var black := Color(0.06, 0.06, 0.08)
	if acc == "sunglasses":
		for sx: float in [-1.0, 1.0]:
			_box(_head, Vector3(0.09, 0.055, 0.02), Vector3(sx * 0.08, -0.02, 0.19), black)
		_box(_head, Vector3(0.06, 0.014, 0.014), Vector3(0, 0.0, 0.198), black, false)
	if acc == "cap_headphones" or acc == "cap":
		var cap := _sphere(_head, 0.218, Vector3(0, 0.06, -0.01), Color(0.92, 0.92, 0.92), Vector3(1.04, 0.75, 1.0), 18)
		cap.name = "Cap"
		var brim := _box(_head, Vector3(0.25, 0.02, 0.15), Vector3(0, 0.1, 0.2), black)
		brim.rotation.x = -0.12
		_box(_head, Vector3(0.06, 0.045, 0.012), Vector3(0, 0.17, 0.205), accent, false)
	if acc == "cap_headphones" or acc == "headphones":
		# Arco do fone passando por cima da cabeça, de orelha a orelha
		for k: int in 15:
			var a: float = deg_to_rad(8.0 + k * (164.0 / 14.0))
			_sphere(_head, 0.019, Vector3(cos(a) * 0.235, sin(a) * 0.235 + 0.0, -0.03), Color(0.12, 0.12, 0.14), Vector3.ONE, 8)
		for sx: float in [-1.0, 1.0]:
			var cup := _sphere(_head, 0.065, Vector3(sx * 0.205, -0.02, 0.0), Color(0.15, 0.15, 0.17), Vector3(0.6, 1.0, 1.0), 14)
			cup.name = "Cup"
			_sphere(_head, 0.038, Vector3(sx * 0.243, -0.02, 0.0), accent, Vector3(0.3, 1.0, 1.0), 10, false)


# --- poses ------------------------------------------------------------------

func _apply_pose() -> void:
	if _upper == null:
		return
	if pose == "aim":
		_upper.rotation.x = 0.5
		_arm_l.rotation = Vector3(-1.35, 0.0, 0.25)
		_arm_r.rotation = Vector3(-0.6, 0.0, -0.1)
		_head.rotation.x = -0.55
	else:
		_upper.rotation.x = 0.0
		_arm_l.rotation = Vector3(0.0, 0.0, -0.12)
		_arm_r.rotation = Vector3(0.0, 0.0, 0.12)
		_head.rotation.x = 0.0


## Faz o personagem olhar para uma direção no plano (x, z).
func face(dir: Vector3) -> void:
	rotation.y = atan2(dir.x, dir.z)
