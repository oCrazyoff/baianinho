class_name ChibiCharacter
extends Node3D
## Personagem animado, usando os modelos prontos da Kenney "Mini Characters"
## (CC0, com esqueleto e 32 animações). Créditos em assets/characters/CREDITS.md.
##
## Olha para +Z, a esquerda dele é +X. Altura ~1,1 m (escala SCALE).
## Na pose de tacada ("aim") o corpo fica de lado para a mesa, inclinado, e os dois
## braços apontam para o taco: a mão da frente apoia e a de trás segura o cabo.
## Fora da vez, ele carrega o próprio taco em pé na mão direita.

signal arrived

const MODEL_DIR := "res://assets/characters/mini/character-%s.glb"
const SCALE: float = 1.65
const CARRIED_CUE: float = 1.43 # comprimento do taco que ele carrega em pé
const HEAD_MIDDLE: float = 0.16 # do pescoço ao meio da cabeça, na escala do modelo
const HEAD_SCALE: float = 0.74 # a cabeça da Kenney é grande demais para o dono: fica 74%
const HEAD_RADIUS: float = 0.27 * HEAD_SCALE # metade da cabeça, em metros
const RUN_SPEED: float = 1.6
## Ombro esquerdo no espaço do modelo (sem escala); o direito é o espelho em X.
const SHOULDER := Vector3(0.0999, 0.28775, -0.01725)
## Distância do ombro até o meio da mão (sem escala).
const HAND: float = 0.235
## Na tacada o corpo gira para a direita (ombro esquerdo vai para a frente).
const SHOT_TWIST: float = 1.0
## Quanto a linha do taco passa à direita do ombro direito (m).
const SHOT_SIDE: float = 0.12
const SHOT_LEAN: float = 0.14
const OUTLINE_COLOR := Color(0.07, 0.04, 0.09)

## Animações pedidas pelo jogo -> [animação do modelo, velocidade].
const ANIM_MAP: Dictionary = {
	"Idle": ["idle", 1.0],
	"Idle_Talking": ["idle", 1.25],
	"Idle_TalkingPhone": ["idle", 0.85],
	"Idle_FoldArms": ["idle", 0.7],
	"Yes": ["emote-yes", 1.0],
	"Dance": ["dance", 1.2],
	"Jump": ["jump", 1.0],
	"Idle_No": ["emote-no", 1.0],
	"Hit_Knockback": ["emote-no", 0.8],
	"Hit_Chest": ["emote-no", 1.2],
	"Jog_Fwd": ["sprint", 1.0],
}
const LOOPING: Array[String] = ["idle", "walk", "sprint", "dance", "holding-both"]

## Visual: {model: "male-a"...}
var look: Dictionary = {}
## "idle" (em pé, com a animação de espera) ou "aim" (pose de tacada segurando o taco).
var pose: String = "idle":
	set(v):
		pose = v
		_show_hand_props(pose != "aim")
		if pose == "idle":
			_play(idle_anim)
		else:
			_play("Idle")
## Animação de espera em loop.
var idle_anim: String = "Idle":
	set(v):
		idle_anim = v
		if pose == "idle" and _action == "" and _path.is_empty():
			_play(idle_anim)
## Carrega o próprio taco em pé quando não está tacando.
var carry_cue: bool = false
## Área da mesa vista de cima (x, z) e a altura mínima das mãos em cima dela: a mão de
## apoio fica em cima da madeira, nunca enfiada na tabela.
var table_rect: Rect2 = Rect2()
var table_hand_y: float = -INF
## Peças que ficam sempre em pé (copo na mão), atualizadas a cada quadro.
var _upright: Array[Node3D] = []

static var _outline_mat: ShaderMaterial
static var _outlined: Dictionary = {} # material original -> cópia com contorno
static var _ghost_shaders: Dictionary = {} # shader -> cópia que some (ghost_shader)
static var _depth_mat: StandardMaterial3D
## Os bonecos meio transparentes vão por último entre os transparentes (depois dos desenhos no pano)
const GHOST_PRIORITY: int = 100

var _model: Node3D
var _skeleton: Skeleton3D
var _head: BoneAttachment3D # acompanha a cabeça na pose final (animação + tacada)
var _anim: AnimationPlayer
var _aim_mod: ShotPose
var _avoid: TableAvoid
var _power_fx: CuePowerFx
var _power_level: float = 0.0
var _power_id: String = ""
var _carried: Node3D
var _arm_l: int = -1
var _arm_r: int = -1
var _aim_blend: float = 0.0
var _action: String = ""
var _path: PackedVector3Array = PackedVector3Array()
var _built: bool = false
## Transparência de cada peça (GeometryInstance3D -> 0 a 1) e quanto a mais apagada está.
const FADE_MAX: float = 0.8
const FADE_TIME: float = 0.3
var fade: float = 0.0
var _fade: Dictionary = {}
var _fade_scan: float = 0.0
var _ghosts: Dictionary = {} # MeshInstance3D -> materiais originais e as cópias que somem


func _init(p_look: Dictionary = {}) -> void:
	look = p_look


func _ready() -> void:
	add_to_group("chibi")
	rebuild()


func rebuild() -> void:
	var keep: String = ""
	if _anim != null:
		keep = _anim.current_animation
	if _model != null:
		_model.queue_free()
	if _carried != null:
		_carried.queue_free()
	var path: String = MODEL_DIR % String(look.get("model", "male-a"))
	if not ResourceLoader.exists(path):
		path = MODEL_DIR % "male-a"
	_model = (load(path) as PackedScene).instantiate()
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	_skeleton = _model.find_child("Skeleton3D", true, false)
	_anim = _model.find_child("AnimationPlayer", true, false)
	_arm_l = _skeleton.find_bone("arm-left")
	_arm_r = _skeleton.find_bone("arm-right")
	_setup_animations()
	_add_outline()
	var head_size := HeadSize.new()
	head_size.head = _skeleton.find_bone("head")
	_skeleton.add_child(head_size)
	_aim_mod = ShotPose.new()
	_aim_mod.arm_l = _arm_l
	_aim_mod.arm_r = _arm_r
	_aim_mod.torso = _skeleton.find_bone("torso")
	_aim_mod.head = _skeleton.find_bone("head")
	_aim_mod.influence = 0.0
	_aim_mod.active = false
	_skeleton.add_child(_aim_mod)
	_avoid = TableAvoid.new()
	_avoid.arm_l = _arm_l
	_avoid.arm_r = _arm_r
	_skeleton.add_child(_avoid)
	_head = BoneAttachment3D.new()
	_skeleton.add_child(_head)
	_head.bone_name = "head"
	# Roupa e peças do jogador (game/character_kit.gd)
	if look.get("outfit", {}) is Dictionary and not (look.get("outfit", {}) as Dictionary).is_empty():
		CharacterKit.apply(self, CharacterKit.recipe(look["outfit"]))
		_upright.assign(_skeleton.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("upright")))
	_carried = _build_carried_cue()
	add_child(_carried)
	_carried.visible = false
	_built = true
	_anim.stop()
	_play(keep if keep != "" else idle_anim, 0.0)
	if _anim.current_animation != "":
		# Cada personagem começa num ponto diferente da animação (não ficam sincronizados)
		_anim.seek(fmod(float(get_instance_id() % 997) * 0.173, _anim.current_animation_length), true)


func _setup_animations() -> void:
	var lib: AnimationLibrary = _anim.get_animation_library("")
	for n: String in LOOPING:
		if lib.has_animation(n):
			lib.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	if not lib.has_animation("dance") and lib.has_animation("emote-yes"):
		var d: Animation = lib.get_animation("emote-yes").duplicate(true)
		d.loop_mode = Animation.LOOP_PINGPONG
		lib.add_animation("dance", d)
	_anim.animation_finished.connect(_on_animation_finished)


## Cada peça que fica entre a câmera e a mesa vai ficando transparente aos poucos, até dar
## para ver as bolas e as tabelas através dela, e volta aos poucos quando sai da frente.
## Com `hide_all` (primeira pessoa) o boneco todo some aos poucos. `area` é a mesa na tela
## e `surface_y` a altura do pano: o que está acima dele e cai dentro da mesa na tela está na
## frente dela.
func update_fade(cam: Camera3D, area: PackedVector2Array, surface_y: float, hide_all: bool, delta: float) -> void:
	_fade_scan -= delta
	if _fade_scan <= 0.0 or (_fade.is_empty() and is_inside_tree()):
		_fade_scan = 0.5 # peças entram e saem (roupa nova, taco carregado)
		var now: Dictionary = {}
		for n: Node in find_children("*", "GeometryInstance3D", true, false):
			now[n] = _fade.get(n, 0.0)
		_fade = now
	if not hide_all:
		visible = true
	var step: float = delta / FADE_TIME
	var most: float = 0.0
	var gone: bool = true
	for n: Variant in _fade.keys():
		if not is_instance_valid(n):
			_fade.erase(n)
			_ghosts.erase(n)
			continue
		var part: GeometryInstance3D = n
		var target: float = 1.0 if hide_all else _cover(part, cam, area, surface_y) * FADE_MAX
		var f: float = move_toward(float(_fade[n]), target, step)
		_fade[n] = f
		_ghost(part, f)
		if part.visible:
			most = maxf(most, f)
			gone = gone and f >= 0.999
	fade = most
	if hide_all and gone:
		visible = false


## Troca os materiais da peça por cópias meio transparentes (com depth prepass, para não
## aparecer o lado de dentro) e devolve os originais quando ela volta ao normal.
func _ghost(part: GeometryInstance3D, f: float) -> void:
	var mi := part as MeshInstance3D
	if mi == null or mi.mesh == null:
		return # partículas do taco: somem junto com o boneco todo
	var g: Dictionary = _ghosts.get(mi, {})
	if f <= 0.001:
		if not g.is_empty() and g["on"]:
			if g["override"] != null:
				mi.material_override = g["override"]
			else:
				for s: int in mi.get_surface_override_material_count():
					mi.set_surface_override_material(s, g["surfaces"][s])
			g["on"] = false
			g["f"] = 0.0
		return
	if g.is_empty():
		g = {"on": false, "override": mi.material_override, "surfaces": [], "copies": []}
		if mi.material_override != null:
			g["copies"].append(_with_depth(_ghost_copy(mi.material_override)))
		else:
			for s: int in mi.get_surface_override_material_count():
				g["surfaces"].append(mi.get_surface_override_material(s))
				var active: Material = mi.get_active_material(s)
				g["copies"].append(_with_depth(_ghost_copy(active)) if active != null else null)
		_ghosts[mi] = g
	if not g["on"]:
		if g["override"] != null:
			mi.material_override = g["copies"][0]
		else:
			for s: int in g["copies"].size():
				mi.set_surface_override_material(s, g["copies"][s])
		g["on"] = true
	if is_equal_approx(float(g.get("f", -1.0)), f):
		return
	g["f"] = f
	for m: Variant in g["copies"]:
		var c := m as Material
		while c != null:
			if c.has_meta("depth"):
				c = c.next_pass
				continue
			if c is BaseMaterial3D:
				(c as BaseMaterial3D).albedo_color.a = float(c.get_meta("alpha", 1.0)) * (1.0 - f)
			elif c is ShaderMaterial:
				(c as ShaderMaterial).set_shader_parameter("ghost", f)
			c = c.next_pass


static func _ghost_copy(m: Material) -> Material:
	var c: Material = m.duplicate()
	c.render_priority = GHOST_PRIORITY + 1
	if c is BaseMaterial3D:
		var b := c as BaseMaterial3D
		b.set_meta("alpha", b.albedo_color.a)
		if b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
			b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	elif c is ShaderMaterial:
		(c as ShaderMaterial).shader = ghost_shader((c as ShaderMaterial).shader)
	if m.next_pass != null:
		c.next_pass = _ghost_copy(m.next_pass)
	return c


## Passe que só grava a profundidade do boneco inteiro antes das cores. Sem ele, as peças
## meio transparentes eram desenhadas na ordem da distância, que troca quando a câmera ou o
## boneco se mexe: uma peça aparecia por trás da outra e sumia de novo (o boneco piscava).
static func _with_depth(color: Material) -> Material:
	if _depth_mat == null:
		_depth_mat = StandardMaterial3D.new()
		_depth_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_depth_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_depth_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
		_depth_mat.albedo_color = Color(0, 0, 0, 0)
		_depth_mat.render_priority = GHOST_PRIORITY
		_depth_mat.set_meta("depth", true)
	var d: Material = _depth_mat.duplicate()
	d.next_pass = color
	return d

## Cópia do shader que mistura com o fundo (ALPHA = 1 - ghost), com depth prepass para só a
## frente de cada peça aparecer. A Godot no modo Compatibility não faz alpha hash nem
## pontilhado, então quem some é a cópia misturada.
static func ghost_shader(s: Shader) -> Shader:
	if s == null or not s.code.contains("// GHOST"):
		return s # já é transparente (brilho do taco) ou não sabe sumir
	var g: Shader = _ghost_shaders.get(s)
	if g != null:
		return g
	var code: String = s.code
	var mode := RegEx.create_from_string("render_mode([^;]*);")
	if mode.search(code) != null:
		code = mode.sub(code, "render_mode$1, depth_prepass_alpha;")
	else:
		code = code.replace("shader_type spatial;", "shader_type spatial;\nrender_mode depth_prepass_alpha;")
	g = Shader.new()
	g.code = code.replace("// GHOST", "ALPHA = 1.0 - ghost; //")
	_ghost_shaders[s] = g
	return g


## Só para preparar os shaders (ShaderWarmup e MapTour): liga as cópias que somem num valor
## que não se vê, em todos os bonecos da árvore, e desliga com `on` = false.
static func warm_ghosts(tree: SceneTree, on: bool) -> void:
	for n: Node in tree.get_nodes_in_group("chibi"):
		var ch := n as ChibiCharacter
		if ch == null:
			continue
		for part: Node in ch.find_children("*", "MeshInstance3D", true, false):
			ch._ghost(part, 0.002 if on else 0.0)


## Quanto da peça cai em cima da mesa na tela (0 a 1, com folga nas bordas).
func _cover(part: GeometryInstance3D, cam: Camera3D, area: PackedVector2Array, surface_y: float) -> float:
	if not part.visible:
		return 0.0
	if area.size() < 3:
		return 0.0
	var box: AABB = part.global_transform * part.get_aabb()
	if box.end.y < surface_y or box.size.length_squared() < 1e-8:
		return 0.0
	var rect := Rect2()
	for i: int in 8:
		var p: Vector3 = box.get_endpoint(i)
		if cam.is_position_behind(p):
			return 0.0
		var s: Vector2 = cam.unproject_position(p)
		rect = Rect2(s, Vector2.ZERO) if i == 0 else rect.expand(s)
	if rect.get_area() < 1.0:
		return 0.0
	# Parte da peça que fica em cima da mesa na tela, medida pela área (contínua: com pontos
	# soltos ela pulava aos degraus e o boneco piscava com a câmera andando)
	var box2 := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	var inside: float = 0.0
	for poly: PackedVector2Array in Geometry2D.intersect_polygons(box2, area):
		inside += _area(poly)
	return smoothstep(0.03, 0.3, inside / rect.get_area())


static func _area(poly: PackedVector2Array) -> float:
	var sum: float = 0.0
	for i: int in poly.size():
		sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return absf(sum) * 0.5


## Contorno escuro (casco invertido) em cima do material original da Kenney.
func _add_outline() -> void:
	if _outline_mat == null:
		_outline_mat = ShaderMaterial.new()
		_outline_mat.shader = preload("res://game/shaders/outline.gdshader")
		_outline_mat.set_shader_parameter("color", OUTLINE_COLOR)
		_outline_mat.set_shader_parameter("grow", 0.0045)
	for n: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		for s: int in mi.mesh.get_surface_count():
			var base: Material = mi.get_active_material(s)
			if base == null:
				continue
			# Um material com contorno por material original (compartilhado entre instâncias)
			var m: Material = _outlined.get(base)
			if m == null:
				m = base.duplicate()
				m.next_pass = _outline_mat
				_outlined[base] = m
			mi.set_surface_override_material(s, m)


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
	_aim_mod.influence = w
	_aim_mod.active = w > 0.001
	# Braços sempre fora da mesa (o retângulo e a altura vêm de quem montou a partida)
	_avoid.rect = table_rect
	_avoid.top_y = table_hand_y - 0.024
	# Copo na mão fica sempre em pé, balance o braço como for
	for n: Node3D in _upright:
		if is_instance_valid(n):
			var s: Vector3 = n.global_basis.get_scale()
			n.global_basis = Basis.from_scale(s)
	_carried.visible = carry_cue and _aim_blend < 0.5
	if _carried.visible:
		_update_carried_cue()


# --- animação ---------------------------------------------------------------

func _resolve(anim_name: String) -> Array:
	if ANIM_MAP.has(anim_name):
		return ANIM_MAP[anim_name]
	return [anim_name, 1.0]


func _play(anim_name: String, blend: float = 0.25) -> void:
	if _anim == null:
		return
	var r: Array = _resolve(anim_name)
	var real: String = r[0]
	if not _anim.has_animation(real):
		return
	if _anim.current_animation == real and is_equal_approx(_anim.speed_scale, float(r[1])):
		return
	_anim.speed_scale = float(r[1])
	_anim.play(real, blend)


## Toca uma animação uma vez (comemorar, reclamar...) e volta para a espera.
func react(anim_name: String, speed: float = 1.0) -> void:
	var r: Array = _resolve(anim_name)
	var real: String = r[0]
	if _anim == null or not _anim.has_animation(real) or not _path.is_empty() or pose == "aim":
		return
	_action = real
	_anim.speed_scale = 1.0
	_anim.play(real, 0.2, speed * float(r[1]))
	var a: Animation = _anim.get_animation(real)
	if a.loop_mode != Animation.LOOP_NONE:
		# Loop (dança): repete por um tempo e para
		get_tree().create_timer(2.6, false).timeout.connect(_end_action.bind(real))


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
	_play("Jog_Fwd", 0.2)


func is_walking() -> bool:
	return not _path.is_empty()


## Meio da cabeça no mundo, onde ela aparece agora.
func head_center() -> Vector3:
	return _head.global_transform * Vector3(0.0, HEAD_MIDDLE, 0.0)


## Troca o fim do caminho (o lugar da tacada muda enquanto você mira).
func set_destination(p: Vector3) -> void:
	if not _path.is_empty():
		_path[_path.size() - 1] = p


## Faz o personagem olhar para uma direção no plano (x, z).
func face(dir: Vector3) -> void:
	rotation.y = atan2(dir.x, dir.z)


## Coisas na mão (copo de guaraná) somem na hora da tacada: a mão vai para a mesa.
func _show_hand_props(on: bool) -> void:
	if _skeleton == null:
		return
	for c: Node in _skeleton.get_children():
		if c is Node3D and String(c.name).begins_with("part_") and CharacterKit.PARTS.get(String(c.name).substr(5), {}).get("slot", "") == "hand":
			(c as Node3D).visible = on


# --- pose de tacada ---------------------------------------------------------

## Onde ficar para tacar: o corpo de lado (girado SHOT_TWIST para a direita) e o
## ombro direito logo ao lado da linha do taco, `d` atrás da bola.
## Devolve {pos: Vector3 no chão (y = 0), yaw: float}.
static func shot_stance(ball: Vector3, angle: float, d: float) -> Dictionary:
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var left_of_line := Vector3(dir.z, 0.0, -dir.x)
	var yaw: float = atan2(dir.x, dir.z) - SHOT_TWIST
	var basis := Basis(Vector3.UP, yaw)
	var rs: Vector3 = basis * (Vector3(-SHOULDER.x, 0.0, SHOULDER.z) * SCALE)
	var want: Vector3 = ball - dir * d + left_of_line * SHOT_SIDE
	var pos: Vector3 = want - rs
	return {"pos": Vector3(pos.x, 0.0, pos.z), "yaw": yaw}


## Coloca as mãos no taco. `ball` é o centro da branca, `stick` o nó do taco
## (eixo Y local apontando para o cabo, comprimento `cue_length`). O taco desliza
## pelas mãos na hora de puxar e bater.
func hold_cue(ball: Vector3, stick: Node3D, cue_length: float, ball_radius: float, _bridge_dist: float = 0.0, _grip_dist: float = 0.0) -> void:
	if not _built:
		return
	var back: Vector3 = stick.global_basis.y.normalized()
	var tip: Vector3 = stick.global_position - back * cue_length * 0.5
	var pull: float = (tip - ball).dot(back) - ball_radius
	var tip_rest: Vector3 = tip - back * pull
	var a: float = HAND * SCALE
	var to_model: Transform3D = _skeleton.global_transform.affine_inverse()
	var ls: Vector3 = _model.global_transform * SHOULDER
	var rs: Vector3 = _model.global_transform * Vector3(-SHOULDER.x, SHOULDER.y, SHOULDER.z)
	var bridge: Vector3 = _reach(tip_rest, back, ls, a, -1.0)
	var grip: Vector3 = _reach(tip_rest, back, rs, a, 1.0)
	# Mão de apoio nunca passa da bola
	if (bridge - tip_rest).dot(back) < 0.06:
		bridge = tip_rest + back * 0.06
	bridge = _fit_reach(ls, bridge, a)
	grip = _fit_reach(rs, grip, a)
	_aim_mod.target_l = to_model * bridge
	_aim_mod.target_r = to_model * grip
	# A cabeça olha para a bola (gira de volta parte do que o corpo girou)
	_aim_mod.head_yaw = SHOT_TWIST * 0.8
	_aim_mod.lean = SHOT_LEAN


## O braço é um osso só, com comprimento fixo: a mão vai parar a `a` metros do
## ombro na direção do alvo. Se essa mão cair em cima da mesa abaixo da altura
## mínima, o braço levanta (mesma direção no plano) até a mão ficar em cima da madeira.
func _fit_reach(shoulder: Vector3, target: Vector3, a: float) -> Vector3:
	var dir: Vector3 = target - shoulder
	if dir.length_squared() < 0.000001:
		return target
	var hand: Vector3 = shoulder + dir.normalized() * a
	if not table_rect.has_point(Vector2(hand.x, hand.z)) or hand.y >= table_hand_y:
		return hand
	var dy: float = table_hand_y - shoulder.y
	var flat := Vector2(dir.x, dir.z)
	if absf(dy) >= a or flat.length_squared() < 0.000001:
		return _above_table(hand)
	var h: float = sqrt(a * a - dy * dy)
	var fd: Vector2 = flat.normalized() * h
	return shoulder + Vector3(fd.x, dy, fd.y)


## Mão em cima da mesa: sobe até a altura mínima (o punho fica acima da madeira).
func _above_table(p: Vector3) -> Vector3:
	if table_rect.has_point(Vector2(p.x, p.z)) and p.y < table_hand_y:
		p.y = table_hand_y
	return p


## Ponto da linha do taco a `a` metros do ombro (a mão alcança exatamente ali).
## `side` = -1 pega o ponto mais perto da bola, 1 o mais perto do cabo.
static func _reach(p0: Vector3, back: Vector3, shoulder: Vector3, a: float, side: float) -> Vector3:
	var w: Vector3 = p0 - shoulder
	var b: float = w.dot(back)
	var disc: float = b * b - (w.length_squared() - a * a)
	var s0: float = -b
	if disc <= 0.0:
		return p0 + back * s0
	return p0 + back * (s0 + side * sqrt(disc))


# --- taco carregado ---------------------------------------------------------

## O taco comprado na loja ou, na história, o do adversário ("" = o comum).
func _cue_id() -> String:
	var outfit: Variant = look.get("outfit", {})
	return str((outfit as Dictionary).get("cue", "")) if outfit is Dictionary else ""


func _build_carried_cue() -> Node3D:
	var root := Node3D.new()
	root.top_level = true
	var total: float = CARRIED_CUE
	var model: Node3D = CueModels.build(_cue_id(), total)
	model.rotation.x = PI # ponta em cima
	root.add_child(model)
	# Brilho e faíscas da Barra de Poder (a ponta fica em cima)
	_power_fx = CuePowerFx.new(total, 1.0)
	root.add_child(_power_fx)
	_power_fx.set_level(_power_level, _power_id)
	root.set_meta("length", total)
	return root


## Barra de poder (0 a 1) e o poder escolhido: com ela cheia, o taco que o personagem
## carrega ganha o efeito daquele poder.
func set_power_level(value: float, power_id: String = "") -> void:
	_power_level = value
	_power_id = power_id
	if _power_fx != null:
		_power_fx.set_level(value, power_id)


## Taco em pé na mão direita, encostado no chão, um pouco inclinado para fora.
func _update_carried_cue() -> void:
	var g: Transform3D = _skeleton.get_bone_global_pose(_arm_r)
	var hand_model: Vector3 = g.origin + g.basis.orthonormalized() * (_aim_mod.dir_r * HAND)
	var hand: Vector3 = _skeleton.global_transform * hand_model
	var right: Vector3 = -global_basis.x.normalized()
	var fwd: Vector3 = global_basis.z.normalized()
	var axis: Vector3 = (Vector3.UP + right * 0.12 + fwd * 0.05).normalized()
	var length: float = float(_carried.get_meta("length"))
	var floor_y: float = global_position.y + 0.01
	# Ponta de baixo encosta no chão e o taco passa pela mão
	var t: float = maxf(hand.y - floor_y, 0.0) / axis.y
	var bottom: Vector3 = hand - axis * t
	var x: Vector3 = axis.cross(fwd).normalized()
	var z: Vector3 = x.cross(axis).normalized()
	_carried.global_transform = Transform3D(Basis(x, axis, z), bottom + axis * length * 0.5)


## Cabeça um pouco menor (pedido do dono). Roda antes da pose de tacada; o chapéu e
## os óculos, presos no osso da cabeça, diminuem junto.
class HeadSize extends SkeletonModifier3D:
	var head: int = -1

	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk != null and head >= 0:
			sk.set_bone_pose_scale(head, Vector3.ONE * HEAD_SCALE)


## Inclina o tronco, gira a cabeça e aponta cada braço (osso único) para a mão no taco.
class ShotPose extends SkeletonModifier3D:
	var arm_l: int = -1
	var arm_r: int = -1
	var torso: int = -1
	var head: int = -1
	var target_l := Vector3.ZERO
	var target_r := Vector3.ZERO
	var lean: float = 0.0
	var head_yaw: float = 0.0
	## Direção do braço no espaço do osso (do ombro para a mão).
	var dir_l := Vector3.RIGHT
	var dir_r := Vector3.LEFT

	func _ready() -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		# Em repouso o braço esquerdo aponta para +X e o direito para -X (pose T)
		dir_l = (sk.get_bone_global_rest(arm_l).basis.inverse() * Vector3.RIGHT).normalized()
		dir_r = (sk.get_bone_global_rest(arm_r).basis.inverse() * Vector3.LEFT).normalized()

	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null or target_l == Vector3.ZERO:
			return
		if torso >= 0:
			var t: Transform3D = sk.get_bone_global_pose(torso)
			t.basis = Basis(Vector3.RIGHT, lean) * t.basis
			sk.set_bone_global_pose(torso, t)
		if head >= 0:
			var h: Transform3D = sk.get_bone_global_pose(head)
			h.basis = Basis(Vector3.UP, head_yaw) * Basis(Vector3.RIGHT, -lean * 0.6) * h.basis
			sk.set_bone_global_pose(head, h)
		_aim(sk, arm_l, dir_l, target_l)
		_aim(sk, arm_r, dir_r, target_r)

	func _aim(sk: Skeleton3D, bone: int, local_dir: Vector3, target: Vector3) -> void:
		if bone < 0:
			return
		var g: Transform3D = sk.get_bone_global_pose(bone)
		var cur: Vector3 = (g.basis * local_dir).normalized()
		var want: Vector3 = (target - g.origin).normalized()
		if cur.dot(want) > 0.9999:
			return
		g.basis = Basis(Quaternion(cur, want)) * g.basis
		sk.set_bone_global_pose(bone, g)


## Depois de todas as animações (andar, comemorar, tacar): se a mão ou o meio do
## braço entraria na mesa (pano, tabela, madeira ou saia), gira o braço no ombro
## para fora até ficar do lado de fora da madeira. Vale para todos os personagens.
class TableAvoid extends SkeletonModifier3D:
	var arm_l: int = -1
	var arm_r: int = -1
	## Mesa vista de cima, no mundo (x, z), e a altura de cima da madeira.
	var rect: Rect2 = Rect2()
	var top_y: float = -INF
	var bottom_y: float = -0.25
	var enabled_fix: bool = true
	var dir_l := Vector3.RIGHT
	var dir_r := Vector3.LEFT
	## Pontos finais dos braços no mundo (para a ferramenta tests/arm_check.gd).
	var last_points: PackedVector3Array = PackedVector3Array()

	func _ready() -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null:
			return
		dir_l = (sk.get_bone_global_rest(arm_l).basis.inverse() * Vector3.RIGHT).normalized()
		dir_r = (sk.get_bone_global_rest(arm_r).basis.inverse() * Vector3.LEFT).normalized()

	func _process_modification_with_delta(_delta: float) -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null or rect.size == Vector2.ZERO:
			return
		if enabled_fix:
			_fix(sk, arm_l, dir_l)
			_fix(sk, arm_r, dir_r)
		last_points.clear()
		for pair: Array in [[arm_l, dir_l], [arm_r, dir_r]]:
			var g: Transform3D = sk.get_bone_global_pose(int(pair[0]))
			for k: float in [0.35, 0.6, 0.85, 1.0]:
				last_points.append(_point(sk, g, pair[1], k))

	func _inside(w: Vector3) -> bool:
		return rect.has_point(Vector2(w.x, w.z)) and w.y < top_y and w.y > bottom_y

	## Ponto do braço (`k` = fração do comprimento) no mundo.
	func _point(sk: Skeleton3D, g: Transform3D, local_dir: Vector3, k: float) -> Vector3:
		return sk.global_transform * (g.origin + (g.basis * local_dir).normalized() * HAND * k)

	## Primeiro ponto do braço (da mão para o ombro) dentro da mesa, ou -1.
	func _first_inside(sk: Skeleton3D, g: Transform3D, local_dir: Vector3) -> float:
		for k: float in [1.0, 0.85, 0.6, 0.35]:
			if _inside(_point(sk, g, local_dir, k)):
				return k
		return -1.0

	func _fix(sk: Skeleton3D, bone: int, local_dir: Vector3) -> void:
		if bone < 0:
			return
		var g: Transform3D = sk.get_bone_global_pose(bone)
		if _first_inside(sk, g, local_dir) < 0.0:
			return
		var to_sk: Transform3D = sk.global_transform.affine_inverse()
		var shoulder_w: Vector3 = sk.global_transform * g.origin
		for _i: int in 6:
			var k: float = _first_inside(sk, g, local_dir)
			if k < 0.0:
				break
			var bad: Vector3 = _point(sk, g, local_dir, k)
			# Empurra o ponto para fora pela borda mais perto (com folga) e mira o braço nele
			var p := Vector2(bad.x, bad.z)
			var out := p
			var dl: float = p.x - rect.position.x
			var dr: float = rect.end.x - p.x
			var dt: float = p.y - rect.position.y
			var db: float = rect.end.y - p.y
			var m: float = minf(minf(dl, dr), minf(dt, db))
			if m == dl:
				out.x = rect.position.x - 0.03
			elif m == dr:
				out.x = rect.end.x + 0.03
			elif m == dt:
				out.y = rect.position.y - 0.03
			else:
				out.y = rect.end.y + 0.03
			var target_w := Vector3(out.x, bad.y, out.y)
			# Mira de forma que esse ponto do braço caia no alvo
			var cur: Vector3 = (g.basis * local_dir).normalized()
			var want: Vector3 = (to_sk * target_w - g.origin).normalized()
			if (shoulder_w - target_w).length() < 0.001 or cur.dot(want) > 0.99999:
				break
			g.basis = Basis(Quaternion(cur, want)) * g.basis
		# Ainda dentro (quina da mesa, por exemplo): afasta o braço da mesa aos poucos
		var near := Vector3(clampf(shoulder_w.x, rect.position.x, rect.end.x), shoulder_w.y, clampf(shoulder_w.z, rect.position.y, rect.end.y))
		var away: Vector3 = to_sk.basis * (shoulder_w - near)
		if away.length_squared() > 0.000001:
			for _i: int in 8:
				if _first_inside(sk, g, local_dir) < 0.0:
					break
				var now: Vector3 = (g.basis * local_dir).normalized()
				var next: Vector3 = now.slerp(away.normalized(), 0.25) if now.dot(away.normalized()) > -0.99 else Vector3.UP
				g.basis = Basis(Quaternion(now, next.normalized())) * g.basis
		sk.set_bone_global_pose(bone, g)
