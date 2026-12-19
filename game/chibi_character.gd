class_name ChibiCharacter
extends Node3D
## Personagem chibi feito só com formas simples (esferas, cápsulas e caixas).
## É um placeholder leve até termos modelos 3D (.glb) de verdade.
## Olha para +Z. Altura total ~1,1 m (cabeça grande, corpo pequeno).

## Visual: {skin, hair, hair_style, top, accent, pants, shoes, accessory, logo}
var look: Dictionary = {}
var pose: String = "idle":
	set(v):
		pose = v
		_apply_pose()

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
		c.queue_free()
	_build()
	_apply_pose()


func _process(delta: float) -> void:
	_time += delta
	if _upper == null:
		return
	var breath: float = sin(_time * 2.2 + _phase)
	if pose == "idle":
		_upper.position.y = 0.30 + breath * 0.006
		_head.rotation.y = sin(_time * 0.6 + _phase) * 0.15
	else:
		_upper.position.y = 0.30
		_head.rotation.y = 0.0


# --- construção -------------------------------------------------------------

func _mat(color: Color, roughness: float = 0.75) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _sphere(parent: Node3D, radius: float, pos: Vector3, color: Color, scale_v: Vector3 = Vector3.ONE, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segs
	s.rings = maxi(segs / 2, 6)
	s.material = _mat(color)
	mi.mesh = s
	mi.position = pos
	mi.scale = scale_v
	parent.add_child(mi)
	return mi


func _capsule(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = height
	c.radial_segments = 14
	c.rings = 4
	c.material = _mat(color)
	mi.mesh = c
	mi.position = pos
	parent.add_child(mi)
	return mi


func _box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = _mat(color)
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


func _c(key: String, fallback: Color) -> Color:
	return look.get(key, fallback)


func _build() -> void:
	var skin := _c("skin", Color(0.96, 0.78, 0.64))
	var hair := _c("hair", Color(0.08, 0.06, 0.06))
	var top := _c("top", Color(0.1, 0.1, 0.12))
	var accent := _c("accent", Color(1.0, 0.6, 0.15))
	var pants := _c("pants", Color(0.1, 0.1, 0.12))
	var shoes := _c("shoes", Color(0.95, 0.95, 0.95))

	# Pernas e tênis
	for sx: float in [-1.0, 1.0]:
		_capsule(self, 0.058, 0.3, Vector3(sx * 0.075, 0.2, 0.0), pants)
		_sphere(self, 0.07, Vector3(sx * 0.08, 0.045, 0.035), shoes, Vector3(1.0, 0.65, 1.5), 12)
		_box(self, Vector3(0.1, 0.025, 0.17), Vector3(sx * 0.08, 0.012, 0.035), accent.darkened(0.2) if look.get("shoe_accent", true) else shoes)

	# Parte de cima (inclina na pose de mira)
	_upper = Node3D.new()
	_upper.position = Vector3(0, 0.30, 0)
	add_child(_upper)

	var torso := _capsule(_upper, 0.15, 0.42, Vector3(0, 0.2, 0), top)
	torso.scale = Vector3(1.0, 1.0, 0.82)
	# Capuz atrás do pescoço
	_sphere(_upper, 0.11, Vector3(0, 0.4, -0.08), top.darkened(0.1), Vector3(1.3, 0.7, 0.9), 12)
	# Logo no peito (coroa)
	if look.get("logo", true):
		var logo := Node3D.new()
		logo.position = Vector3(0, 0.24, 0.125)
		_upper.add_child(logo)
		_box(logo, Vector3(0.08, 0.025, 0.01), Vector3(0, 0, 0), accent)
		for i: int in 3:
			var spike := _box(logo, Vector3(0.016, 0.035, 0.01), Vector3((i - 1) * 0.032, 0.025, 0), accent)
			spike.rotation.z = (i - 1) * -0.3

	# Braços (pivô no ombro)
	_arm_l = _make_arm(Vector3(-0.17, 0.33, 0), top, skin)
	_arm_r = _make_arm(Vector3(0.17, 0.33, 0), top, skin)

	# Cabeça
	_head = Node3D.new()
	_head.position = Vector3(0, 0.62, 0)
	_upper.add_child(_head)
	_sphere(_head, 0.2, Vector3.ZERO, skin, Vector3(1.0, 0.95, 0.95), 22)
	# Orelhas
	for sx: float in [-1.0, 1.0]:
		_sphere(_head, 0.035, Vector3(sx * 0.195, -0.01, 0.0), skin, Vector3(0.6, 1.0, 1.0), 8)
	_build_face(skin)
	_build_hair(hair)
	_build_accessory()


func _make_arm(shoulder: Vector3, top: Color, skin: Color) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = shoulder
	_upper.add_child(pivot)
	_capsule(pivot, 0.052, 0.27, Vector3(0, -0.12, 0), top)
	_sphere(pivot, 0.045, Vector3(0, -0.27, 0), skin, Vector3.ONE, 10)
	pivot.rotation.z = 0.12 * signf(shoulder.x)
	return pivot


func _build_face(skin: Color) -> void:
	var eye_color := Color(0.06, 0.04, 0.04)
	for sx: float in [-1.0, 1.0]:
		_sphere(_head, 0.034, Vector3(sx * 0.075, -0.01, 0.172), eye_color, Vector3(0.9, 1.25, 0.5), 10)
		_sphere(_head, 0.011, Vector3(sx * 0.075 + 0.01, 0.012, 0.19), Color.WHITE, Vector3.ONE, 6)
		var brow := _box(_head, Vector3(0.065, 0.015, 0.012), Vector3(sx * 0.08, 0.055, 0.178), Color(0.08, 0.05, 0.04))
		brow.rotation.z = -sx * 0.25 * float(look.get("brow_angle", 1.0))
		# Bochecha
		_sphere(_head, 0.025, Vector3(sx * 0.12, -0.06, 0.14), skin.lerp(Color(1.0, 0.45, 0.45), 0.35), Vector3(1.2, 0.6, 0.4), 8)
	var mouth := _box(_head, Vector3(0.045, 0.01, 0.01), Vector3(0, -0.085, 0.172), Color(0.35, 0.12, 0.1))
	mouth.rotation.x = -0.4


func _build_hair(hair: Color) -> void:
	var style: String = look.get("hair_style", "curly")
	match style:
		"curly":
			# Cachos: várias esferas espalhadas no topo e atrás da cabeça
			var n: int = 46
			for i: int in n:
				var t: float = (i + 0.5) / n
				var y: float = 1.0 - t * 1.25
				var r: float = sqrt(maxf(0.0, 1.0 - y * y))
				var a: float = i * 2.39996
				var d := Vector3(cos(a) * r, y, sin(a) * r)
				if d.z > 0.35 and d.y < 0.45:
					continue # deixa o rosto livre
				if d.y < -0.3:
					continue
				_sphere(_head, 0.06 + 0.02 * fmod(i * 0.618, 1.0), d * 0.205, hair, Vector3.ONE, 8)
			# Franja caindo na testa
			for i: int in 5:
				_sphere(_head, 0.05, Vector3((i - 2) * 0.055, 0.12 - absf(i - 2) * 0.01, 0.15), hair, Vector3.ONE, 8)
		"long":
			_sphere(_head, 0.215, Vector3(0, 0.03, -0.02), hair, Vector3(1.0, 0.95, 1.0), 18)
			var back := _capsule(_head, 0.17, 0.5, Vector3(0, -0.18, -0.08), hair)
			back.scale = Vector3(1.15, 1.0, 0.6)
			for sx: float in [-1.0, 1.0]:
				_capsule(_head, 0.06, 0.38, Vector3(sx * 0.17, -0.15, 0.06), hair)
			for i: int in 4:
				_sphere(_head, 0.06, Vector3((i - 1.5) * 0.065, 0.13, 0.15), hair, Vector3(1.0, 0.8, 0.7), 8)
		"short":
			_sphere(_head, 0.21, Vector3(0, 0.035, -0.015), hair, Vector3(1.0, 0.9, 1.0), 18)
			for i: int in 4:
				_sphere(_head, 0.05, Vector3((i - 1.5) * 0.06, 0.13, 0.15), hair, Vector3(1.0, 0.7, 0.7), 8)


func _build_accessory() -> void:
	var acc: String = look.get("accessory", "none")
	var accent := _c("accent", Color(1.0, 0.6, 0.15))
	if acc == "sunglasses":
		for sx: float in [-1.0, 1.0]:
			_box(_head, Vector3(0.08, 0.05, 0.015), Vector3(sx * 0.075, 0.0, 0.19), Color(0.03, 0.03, 0.04))
		_box(_head, Vector3(0.06, 0.012, 0.012), Vector3(0, 0.015, 0.195), Color(0.03, 0.03, 0.04))
	if acc == "cap_headphones" or acc == "cap":
		var cap := _sphere(_head, 0.215, Vector3(0, 0.06, -0.01), Color(0.1, 0.1, 0.12), Vector3(1.0, 0.75, 1.0), 18)
		cap.name = "Cap"
		_box(_head, Vector3(0.24, 0.018, 0.14), Vector3(0, 0.1, 0.2), Color(0.1, 0.1, 0.12))
		_box(_head, Vector3(0.05, 0.04, 0.01), Vector3(0, 0.17, 0.2), accent)
	if acc == "cap_headphones" or acc == "headphones":
		var band := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.2
		torus.outer_radius = 0.225
		torus.material = _mat(Color(0.12, 0.12, 0.14))
		band.mesh = torus
		band.rotation.z = PI * 0.5
		band.position = Vector3(0, 0.02, -0.02)
		_head.add_child(band)
		for sx: float in [-1.0, 1.0]:
			var cup := _sphere(_head, 0.06, Vector3(sx * 0.2, -0.01, 0.0), Color(0.15, 0.15, 0.17), Vector3(0.6, 1.0, 1.0), 12)
			cup.name = "Cup"
			_sphere(_head, 0.035, Vector3(sx * 0.235, -0.01, 0.0), accent, Vector3(0.3, 1.0, 1.0), 8)


# --- poses ------------------------------------------------------------------

func _apply_pose() -> void:
	if _upper == null:
		return
	if pose == "aim":
		_upper.rotation.x = 0.75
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
