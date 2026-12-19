class_name ChibiCharacter
extends Node3D
## Personagem chibi animado.
##
## O esqueleto e as animações vêm da Universal Animation Library 1 e 2 (Quaternius,
## CC0), com os ossos encurtados para a proporção chibi. O corpo é feito de formas
## simples presas aos ossos, com sombreado toon e contorno preto, então dá para
## trocar cores, cabelo e acessórios na personalização.
##
## Olha para +Z. Altura ~1,05 m (cabeça grande, corpo pequeno).
## Na pose de tacada ("aim") o corpo inclina e as duas mãos seguram o taco com IK.
## Meta visual: .claude/skills/visao-1-0 (arte de referência da 1.0).

signal arrived

const RIG: PackedScene = preload("res://assets/characters/ual_rig.tscn")
const ANIMS: AnimationLibrary = preload("res://assets/characters/ual_animations.res")
const K_LEG: float = 0.327 # altura do quadril chibi / altura original
const HEAD_CENTER := Vector3(0.0, 0.85, 0.01)
const RUN_SPEED: float = 1.7

const OUTLINE_COLOR := Color(0.07, 0.04, 0.09)
const OUTLINE_SIZE: float = 0.0065

## Visual: {skin, hair, hair_style, top, accent, pants, shoes, accessory, logo, eyes, brow_angle}
var look: Dictionary = {}
## "idle" (em pé, com a animação de espera) ou "aim" (pose de tacada segurando o taco).
var pose: String = "idle":
	set(v):
		pose = v
		if pose == "idle":
			_play(idle_anim)
## Animação de espera em loop (Idle, Idle_FoldArms, Idle_Talking...).
var idle_anim: String = "Idle":
	set(v):
		idle_anim = v
		if pose == "idle" and _action == "" and _path.is_empty():
			_play(idle_anim)

static var _outline_mat: StandardMaterial3D
static var _mat_cache: Dictionary = {}
static var _library: AnimationLibrary

var _skeleton: Skeleton3D
var _anim: AnimationPlayer
var _shot_pose: ShotPose
var _ik: TwoBoneIK3D
var _bridge_target: Node3D
var _grip_target: Node3D
var _bridge_pole: Node3D
var _grip_pole: Node3D
var _head: Node3D
var _aim_blend: float = 0.0
var _action: String = ""
var _path: PackedVector3Array = PackedVector3Array()
var _built: bool = false


func _init(p_look: Dictionary = {}) -> void:
	look = p_look


func _ready() -> void:
	rebuild()


func rebuild() -> void:
	var keep_anim: String = _anim.current_animation if _anim != null else ""
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_build_rig()
	_build_body()
	_built = true
	_play(keep_anim if keep_anim != "" else idle_anim, 0.0)
	if _anim.current_animation != "":
		# Cada personagem começa num ponto diferente da animação (não ficam sincronizados)
		_anim.seek(fmod(float(get_instance_id() % 997) * 0.173, _anim.current_animation_length), true)


func _process(delta: float) -> void:
	if not _built:
		return
	# Andando até um ponto
	if not _path.is_empty():
		var target: Vector3 = _path[0]
		var to: Vector3 = target - position
		to.y = 0.0
		var step: float = RUN_SPEED * delta
		if to.length() <= step:
			position = Vector3(target.x, position.y, target.z)
			_path.remove_at(0)
			if _path.is_empty():
				_play(idle_anim if pose == "idle" else "Idle")
				arrived.emit()
		else:
			position += to.normalized() * step
			var want: float = atan2(to.x, to.z)
			rotation.y = lerp_angle(rotation.y, want, 1.0 - exp(-delta * 12.0))
	# Liga e desliga a pose de tacada suavemente
	var goal: float = 1.0 if pose == "aim" and _path.is_empty() else 0.0
	_aim_blend = move_toward(_aim_blend, goal, delta * 5.0)
	var w: float = ease(_aim_blend, -1.8)
	_shot_pose.influence = w
	_ik.influence = w
	_shot_pose.active = w > 0.001
	_ik.active = w > 0.001


# --- animação ---------------------------------------------------------------

## Biblioteca com o quadril abaixado para as pernas curtas (feita uma vez só).
static func _get_library() -> AnimationLibrary:
	if _library != null:
		return _library
	_library = AnimationLibrary.new()
	for anim_name: StringName in ANIMS.get_animation_list():
		var a: Animation = ANIMS.get_animation(anim_name).duplicate(true)
		for t: int in a.get_track_count():
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k: int in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * K_LEG)
		_library.add_animation(anim_name, a)
	return _library


func _play(anim_name: String, blend: float = 0.25) -> void:
	if _anim == null or not _anim.has_animation(anim_name):
		return
	if _anim.current_animation == anim_name:
		return
	_anim.play(anim_name, blend)


## Toca uma animação uma vez (comemorar, reclamar...) e volta para a espera.
func react(anim_name: String, speed: float = 1.0) -> void:
	if _anim == null or not _anim.has_animation(anim_name) or not _path.is_empty() or pose == "aim":
		return
	_action = anim_name
	_anim.play(anim_name, 0.2, speed)
	var a: Animation = _anim.get_animation(anim_name)
	if a.loop_mode != Animation.LOOP_NONE:
		# Loop (dança): repete por um tempo e para
		get_tree().create_timer(2.6).timeout.connect(_end_action.bind(anim_name))


func _on_animation_finished(anim_name: StringName) -> void:
	_end_action(String(anim_name))


func _end_action(anim_name: String) -> void:
	if _action != anim_name:
		return
	_action = ""
	if _path.is_empty() and pose == "idle":
		_play(idle_anim, 0.35)


## Anda (correndinho) pelos pontos do caminho e avisa com `arrived` no fim.
func walk_to(path: PackedVector3Array) -> void:
	_path = path
	_action = ""
	if _path.is_empty():
		arrived.emit()
		return
	_anim.play("Jog_Fwd", 0.2, 1.45)


func is_walking() -> bool:
	return not _path.is_empty()


## Troca o fim do caminho (o lugar da tacada muda enquanto você mira).
func set_destination(p: Vector3) -> void:
	if not _path.is_empty():
		_path[_path.size() - 1] = p


## Faz o personagem olhar para uma direção no plano (x, z).
func face(dir: Vector3) -> void:
	rotation.y = atan2(dir.x, dir.z)


# --- pose de tacada ---------------------------------------------------------

## Coloca as mãos no taco. `ball` é o centro da branca, `stick` o nó do taco
## (eixo Y local apontando para o cabo, comprimento `cue_length`). `bridge_dist`
## e `grip_dist` são as distâncias da branca até a mão de apoio e a mão do taco.
func hold_cue(ball: Vector3, stick: Node3D, cue_length: float, ball_radius: float, bridge_dist: float, grip_dist: float) -> void:
	if not _built:
		return
	var back: Vector3 = stick.global_basis.y.normalized()
	var tip: Vector3 = stick.global_position - back * cue_length * 0.5
	var pull: float = (tip - ball).dot(back) - ball_radius
	var tip_rest: Vector3 = tip - back * pull
	# Mão de apoio parada embaixo do taco; mão do taco anda junto com ele
	var bridge: Vector3 = tip_rest + back * (bridge_dist - ball_radius) - Vector3.UP * 0.03
	var grip: Vector3 = tip + back * (grip_dist - ball_radius)
	var fwd: Vector3 = Vector3(-back.x, 0.0, -back.z).normalized()
	var left: Vector3 = Vector3(fwd.z, 0.0, -fwd.x)
	_bridge_target.global_position = bridge - fwd * 0.035
	_grip_target.global_position = grip + Vector3.DOWN * 0.01 + left * 0.02
	_bridge_pole.global_position = bridge + left * 0.35 - fwd * 0.1 + Vector3.DOWN * 0.25
	_grip_pole.global_position = grip - left * 0.3 - fwd * 0.25 + Vector3.UP * 0.05


# --- montagem do esqueleto --------------------------------------------------

func _bone_scale(n: String) -> float:
	if n == "pelvis" or n.begins_with("calf") or n.begins_with("foot"):
		return K_LEG
	if n.begins_with("spine") or n.begins_with("neck"):
		return 0.52
	if n == "Head" or n.begins_with("clavicle"):
		return 0.5
	if n.begins_with("upperarm"):
		return 0.62
	if n.begins_with("lowerarm"):
		return 0.55
	if n.begins_with("hand"):
		return 0.5
	if n.begins_with("thigh"):
		return 0.8
	if n.begins_with("ball"):
		return 0.45
	return 0.42


func _build_rig() -> void:
	var armature := Node3D.new()
	armature.name = "Armature"
	add_child(armature)
	_skeleton = RIG.instantiate()
	_skeleton.name = "Skeleton3D"
	armature.add_child(_skeleton)
	for i: int in _skeleton.get_bone_count():
		var r: Transform3D = _skeleton.get_bone_rest(i)
		r.origin *= _bone_scale(_skeleton.get_bone_name(i))
		_skeleton.set_bone_rest(i, r)
		_skeleton.set_bone_pose(i, r)

	_anim = AnimationPlayer.new()
	_anim.name = "AnimationPlayer"
	add_child(_anim)
	_anim.root_node = NodePath("..")
	_anim.add_animation_library("", _get_library())
	_anim.animation_finished.connect(_on_animation_finished)

	# Postura: cabeça um pouco mais erguida que na animação original (cabeça chibi pesa)
	var posture := Posture.new()
	_skeleton.add_child(posture)

	# Pose de tacada: inclina o tronco e depois as mãos vão até o taco
	_shot_pose = ShotPose.new()
	_shot_pose.influence = 0.0
	_skeleton.add_child(_shot_pose)

	_bridge_target = _marker("BridgeTarget")
	_grip_target = _marker("GripTarget")
	_bridge_pole = _marker("BridgePole")
	_grip_pole = _marker("GripPole")
	_ik = TwoBoneIK3D.new()
	_ik.influence = 0.0
	_skeleton.add_child(_ik)
	_ik.setting_count = 2
	var arms: Array = [["l", _bridge_target, _bridge_pole], ["r", _grip_target, _grip_pole]]
	for i: int in 2:
		var side: String = arms[i][0]
		_ik.set_root_bone_name(i, "upperarm_" + side)
		_ik.set_middle_bone_name(i, "lowerarm_" + side)
		_ik.set_end_bone_name(i, "hand_" + side)
		_ik.set_target_node(i, _ik.get_path_to(arms[i][1]))
		_ik.set_pole_node(i, _ik.get_path_to(arms[i][2]))


func _marker(n: String) -> Node3D:
	var m := Node3D.new()
	m.name = n
	add_child(m)
	return m


## Nó preso a um osso cujo sistema de coordenadas é o do modelo em repouso
## (Y para cima, +Z para frente), para montar as peças com medidas simples.
func _part(bone: String) -> Node3D:
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	_skeleton.add_child(att)
	var p := Node3D.new()
	p.transform = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).affine_inverse()
	att.add_child(p)
	return p


func _joint(bone: String) -> Vector3:
	return _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).origin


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


## Cápsula ligando dois pontos (membros).
func _limb(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, extend: float = 0.0) -> MeshInstance3D:
	var d: Vector3 = b - a
	var mi := _capsule(parent, radius, d.length() + radius * 2.0 + extend, (a + b) * 0.5, color)
	var y: Vector3 = d.normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


## Cilindro curto ao longo de uma direção (punhos e barras).
func _ring(parent: Node3D, center: Vector3, axis: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := _cyl(parent, radius, height, center, color)
	var y: Vector3 = axis.normalized()
	var x: Vector3 = y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	return mi


func _c(key: String, fallback: Color) -> Color:
	return look.get(key, fallback)


# --- corpo ------------------------------------------------------------------

func _build_body() -> void:
	var skin := _c("skin", Color(0.96, 0.78, 0.64))
	var hair := _c("hair", Color(0.08, 0.06, 0.06))
	var top := _c("top", Color(0.1, 0.1, 0.12))
	var accent := _c("accent", Color(1.0, 0.6, 0.15))
	var pants := _c("pants", Color(0.1, 0.1, 0.12))
	var shoes := _c("shoes", Color(0.95, 0.95, 0.95))
	var shoe_upper: Color = _c("shoe_upper", accent if accent.v > 0.3 else Color(0.85, 0.2, 0.15))

	# Pernas: calça de moletom com punho e tênis de sola grossa
	for side: String in ["l", "r"]:
		var hip: Vector3 = _joint("thigh_" + side)
		var knee: Vector3 = _joint("calf_" + side)
		var ankle: Vector3 = _joint("foot_" + side)
		var thigh := _part("thigh_" + side)
		_limb(thigh, hip + Vector3(0, 0.02, 0), knee, 0.074, pants)
		var calf := _part("calf_" + side)
		_limb(calf, knee, ankle + Vector3(0, 0.03, 0), 0.066, pants)
		_cyl(calf, 0.06, 0.04, ankle + Vector3(0, 0.05, 0), pants.darkened(0.25))
		var foot := _part("foot_" + side)
		var fx: float = ankle.x
		_box(foot, Vector3(0.11, 0.035, 0.19), Vector3(fx, 0.018, 0.04), shoes)
		_sphere(foot, 0.065, Vector3(fx, 0.06, 0.035), shoe_upper, Vector3(0.85, 0.6, 1.35), 14)
		_box(foot, Vector3(0.05, 0.012, 0.06), Vector3(fx, 0.095, 0.065), shoes, false) # cadarço

	# Quadril
	var pelvis := _part("pelvis")
	_sphere(pelvis, 0.13, Vector3(0, 0.31, 0), pants, Vector3(1.2, 0.75, 0.95), 16)

	# Moletom: barra e bolso na parte de baixo, corpo no meio, gola e capuz em cima
	var low := _part("spine_01")
	_cyl(low, 0.15, 0.045, Vector3(0, 0.275, 0), top.darkened(0.2))
	_box(low, Vector3(0.19, 0.075, 0.03), Vector3(0, 0.355, 0.145), top.darkened(0.12))
	var mid := _part("spine_02")
	var torso := _capsule(mid, 0.175, 0.44, Vector3(0, 0.45, 0), top)
	torso.scale = Vector3(1.0, 1.0, 0.88)
	if look.get("logo", true):
		var logo := Node3D.new()
		logo.position = Vector3(0, 0.51, 0.158)
		mid.add_child(logo)
		_box(logo, Vector3(0.085, 0.022, 0.01), Vector3.ZERO, accent, false)
		for i: int in 3:
			var spike := _box(logo, Vector3(0.018, 0.04, 0.01), Vector3((i - 1) * 0.033, 0.026, 0), accent, false)
			spike.rotation.z = (i - 1) * -0.35
	var chest := _part("spine_03")
	var collar := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.06
	torus.outer_radius = 0.125
	torus.rings = 16
	torus.ring_segments = 10
	torus.material = toon(top.darkened(0.08))
	collar.mesh = torus
	collar.position = Vector3(0, 0.65, -0.005)
	collar.scale = Vector3(1.0, 0.7, 0.9)
	chest.add_child(collar)
	_sphere(chest, 0.12, Vector3(0, 0.63, -0.11), top.darkened(0.1), Vector3(1.25, 0.8, 0.7), 14)
	var string_col := Color(0.92, 0.9, 0.88) if top.v < 0.5 else Color(0.2, 0.2, 0.22)
	for sx: float in [-1.0, 1.0]:
		_capsule(chest, 0.008, 0.1, Vector3(sx * 0.035, 0.58, 0.152), string_col, false)
	var neck := _part("neck_01")
	_cyl(neck, 0.05, 0.1, Vector3(0, 0.64, 0.0), skin)

	# Braços: manga, punho e mão (em repouso os braços estão abertos em T)
	for side: String in ["l", "r"]:
		var sh: Vector3 = _joint("upperarm_" + side)
		var el: Vector3 = _joint("lowerarm_" + side)
		var wr: Vector3 = _joint("hand_" + side)
		var dir: Vector3 = (wr - el).normalized()
		var upper := _part("upperarm_" + side)
		_limb(upper, sh, el, 0.058, top)
		var lower := _part("lowerarm_" + side)
		_limb(lower, el, wr - dir * 0.02, 0.052, top)
		_ring(lower, wr - dir * 0.025, dir, 0.05, 0.035, top.darkened(0.2))
		var hand := _part("hand_" + side)
		_sphere(hand, 0.046, wr + dir * 0.035, skin, Vector3(1.15, 0.9, 1.0), 12)
		_sphere(hand, 0.018, wr + dir * 0.02 + Vector3(0, 0, 0.035), skin, Vector3(1.4, 1.0, 1.0), 8) # polegar

	# Cabeça
	_head = Node3D.new()
	_head.position = HEAD_CENTER
	_part("Head").add_child(_head)
	_sphere(_head, 0.2, Vector3.ZERO, skin, Vector3(1.05, 0.96, 0.96), 24)
	_sphere(_head, 0.08, Vector3(0, -0.15, 0.02), skin, Vector3(1.4, 0.8, 1.2), 12, false) # queixo/bochechas
	for sx: float in [-1.0, 1.0]:
		_sphere(_head, 0.036, Vector3(sx * 0.205, -0.02, 0.0), skin, Vector3(0.55, 1.0, 0.9), 10)
	_build_face(skin)
	_build_hair(hair)
	_build_accessory()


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
		var lid := _box(_head, Vector3(0.082, 0.012, 0.012), Vector3(ex, 0.025, 0.176), dark, false)
		lid.rotation.z = -sx * 0.12
		var brow := _box(_head, Vector3(0.075, 0.02, 0.014), Vector3(sx * 0.085, 0.07, 0.172), Color(0.07, 0.04, 0.03), false)
		brow.rotation.z = sx * 0.28 * brow_angle
		_sphere(_head, 0.026, Vector3(sx * 0.125, -0.085, 0.142), skin.lerp(Color(1.0, 0.42, 0.45), 0.45), Vector3(1.3, 0.55, 0.35), 8, false)
	_sphere(_head, 0.01, Vector3(0, -0.075, 0.19), skin.darkened(0.15), Vector3.ONE, 6, false)
	var mouth := _box(_head, Vector3(0.042, 0.011, 0.01), Vector3(0, -0.115, 0.172), Color(0.4, 0.13, 0.12), false)
	mouth.rotation.x = -0.5


func _build_hair(hair: Color) -> void:
	var style: String = look.get("hair_style", "curly")
	match style:
		"curly":
			_sphere(_head, 0.212, Vector3(0, 0.035, -0.02), hair, Vector3(1.04, 0.96, 1.0), 18)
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
		for k: int in 15:
			var a: float = deg_to_rad(8.0 + k * (164.0 / 14.0))
			_sphere(_head, 0.019, Vector3(cos(a) * 0.235, sin(a) * 0.235, -0.03), Color(0.12, 0.12, 0.14), Vector3.ONE, 8)
		for sx: float in [-1.0, 1.0]:
			var cup := _sphere(_head, 0.065, Vector3(sx * 0.205, -0.02, 0.0), Color(0.15, 0.15, 0.17), Vector3(0.6, 1.0, 1.0), 14)
			cup.name = "Cup"
			_sphere(_head, 0.038, Vector3(sx * 0.243, -0.02, 0.0), accent, Vector3(0.3, 1.0, 1.0), 10, false)


## Corrige a postura das animações para a cabeça grande: tronco e cabeça mais
## erguidos (sem isso o chibi parece olhar para o chão).
class Posture extends SkeletonModifier3D:
	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		for pair: Array in [["spine_03", -0.08], ["neck_01", -0.12], ["Head", -0.22]]:
			var b: int = sk.find_bone(pair[0])
			var g: Transform3D = sk.get_bone_global_pose(b)
			g.basis = Basis(Vector3.RIGHT, pair[1]) * g.basis
			sk.set_bone_global_pose(b, g)


## Inclina o tronco sobre a mesa, abre a base das pernas e faz a cabeça mirar
## ao longo do taco. Roda antes do IK dos braços.
class ShotPose extends SkeletonModifier3D:
	const LEAN: float = 0.42
	const TWIST: float = -0.45

	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		# Quadril um pouco para trás para equilibrar a inclinação
		var pelvis: int = sk.find_bone("pelvis")
		var gp: Transform3D = sk.get_bone_global_pose(pelvis)
		gp.origin += Vector3(0.0, -0.015, -0.035)
		sk.set_bone_global_pose(pelvis, gp)
		for bone: String in ["spine_01", "spine_02", "spine_03"]:
			_rotate_global(sk, bone, Basis(Vector3.UP, TWIST / 3.0) * Basis(Vector3.RIGHT, LEAN / 3.0))
		# Cabeça volta a olhar para frente e um pouco para baixo, por cima do taco
		_rotate_global(sk, "neck_01", Basis(Vector3.UP, -TWIST * 0.6) * Basis(Vector3.RIGHT, -LEAN * 0.45) * Basis(Vector3.FORWARD, 0.12))
		# Pernas um pouco abertas
		_rotate_global(sk, "thigh_l", Basis(Vector3.FORWARD, -0.12) * Basis(Vector3.RIGHT, -0.18))
		_rotate_global(sk, "thigh_r", Basis(Vector3.FORWARD, 0.1) * Basis(Vector3.RIGHT, 0.1))

	func _rotate_global(sk: Skeleton3D, bone_name: String, rot: Basis) -> void:
		var b: int = sk.find_bone(bone_name)
		var g: Transform3D = sk.get_bone_global_pose(b)
		g.basis = rot * g.basis
		sk.set_bone_global_pose(b, g)
