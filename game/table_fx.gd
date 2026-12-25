class_name TableFX
extends Node3D
## Efeitos visuais da partida ("juice"): rastro das bolas rápidas, faíscas na
## batida, confete na caçapa e pó de giz na tacada. Só visual, nada de regra.
## Usa CPUParticles3D (roda igual no Compatibility do PC, celular e Web).

const C = preload("res://simulation/constants.gd")
const MAX_GHOSTS: int = 48
const TRAIL_SPEED: float = 0.9 # m/s a partir de onde a bola deixa rastro

var _ghost_mesh: SphereMesh
var _ghosts: Array[MeshInstance3D] = []
var _next_ghost: int = 0
var _tick: int = 0
var _ring_tex: GradientTexture2D
var _dot_mesh: QuadMesh


func _ready() -> void:
	_ghost_mesh = SphereMesh.new()
	_ghost_mesh.radius = C.BALL_RADIUS * 0.85
	_ghost_mesh.height = C.BALL_RADIUS * 1.7
	_ghost_mesh.radial_segments = 10
	_ghost_mesh.rings = 5
	for i: int in MAX_GHOSTS:
		var g := MeshInstance3D.new()
		g.mesh = _ghost_mesh
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.no_depth_test = false
		g.material_override = m
		g.visible = false
		add_child(g)
		_ghosts.append(g)
	# Anel que se expande (textura radial gerada em código)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.7, 0.86, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	_ring_tex = GradientTexture2D.new()
	_ring_tex.gradient = grad
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	_ring_tex.width = 64
	_ring_tex.height = 64
	_dot_mesh = QuadMesh.new()
	_dot_mesh.size = Vector2(0.012, 0.012)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dm.vertex_color_use_as_albedo = true
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	_dot_mesh.material = dm


## Chamado a cada tick da física: bolas rápidas soltam "fantasmas" que somem.
func update_trails(balls: Array[SimBall]) -> void:
	_tick += 1
	if _tick % 2 != 0:
		return
	for b: SimBall in balls:
		if b.pocketed:
			continue
		var speed: float = b.vel.length()
		if speed < TRAIL_SPEED:
			continue
		var color: Color = TableView.ball_color(b.id)
		if PhysicsStep.is_cue(b.id):
			color = Color(0.75, 0.85, 1.0)
		var g: MeshInstance3D = _ghosts[_next_ghost]
		_next_ghost = (_next_ghost + 1) % MAX_GHOSTS
		var m: StandardMaterial3D = g.material_override
		var a: float = clampf((speed - TRAIL_SPEED) / 3.0, 0.08, 0.35)
		m.albedo_color = Color(color.r, color.g, color.b, a)
		g.position = Vector3(b.pos.x, C.BALL_RADIUS, b.pos.y)
		g.scale = Vector3.ONE
		g.visible = true
		var tw := g.create_tween()
		tw.set_parallel(true)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.22)
		tw.tween_property(g, "scale", Vector3.ONE * 0.4, 0.22)
		tw.chain().tween_callback(g.hide)


## Faíscas e um anel no ponto da batida entre duas bolas.
func spark(pos: Vector3, strength: float) -> void:
	var s: float = clampf(strength / 3.0, 0.15, 1.0)
	_burst(pos, int(6 + 14 * s), Color(1.0, 0.95, 0.75), Color(1.0, 0.55, 0.2), 0.25 + 0.6 * s, 0.22, 0.6)
	_ring(pos, Color(1.0, 0.9, 0.7, 0.8 * s), 0.05 + 0.08 * s, 0.25)


## Confete colorido saindo da caçapa.
func pocket_burst(pos: Vector3, color: Color) -> void:
	var p := _particles(pos, 28, 0.9)
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.2
	p.gravity = Vector3(0, -2.5, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	var hues := Gradient.new()
	hues.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	hues.colors = PackedColorArray([color.lightened(0.2), Color(1.0, 0.85, 0.2), Color(1.0, 0.35, 0.75), Color(0.6, 0.45, 1.0)])
	p.color_initial_ramp = hues
	p.emitting = true
	_ring(pos, Color(color.r, color.g, color.b, 0.9).lightened(0.3), 0.18, 0.4)


## Pó de giz azul quando o taco bate na branca.
func chalk_puff(pos: Vector3, power: float) -> void:
	var p := _particles(pos, int(8 + power * 12), 0.5)
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.15 + power * 0.25
	p.gravity = Vector3(0, 0.05, 0)
	p.damping_min = 0.3
	p.damping_max = 0.6
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.2
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([Color(0.55, 0.75, 1.0, 0.7), Color(0.55, 0.75, 1.0, 0.0)])
	p.color_ramp = ramp
	p.emitting = true


func _burst(pos: Vector3, amount: int, c0: Color, c1: Color, speed: float, life: float, size: float) -> void:
	var p := _particles(pos, amount, life)
	p.direction = Vector3.UP
	p.spread = 90.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -3.0, 0)
	p.scale_amount_min = size
	p.scale_amount_max = size * 1.6
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([c0, Color(c1.r, c1.g, c1.b, 0.0)])
	p.color_ramp = ramp
	p.emitting = true


func _particles(pos: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = maxi(amount, 1)
	p.lifetime = life
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.mesh = _dot_mesh
	p.position = pos
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.finished.connect(p.queue_free)
	return p


func _ring(pos: Vector3, color: Color, size: float, life: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	q.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = _ring_tex
	m.albedo_color = color
	q.material = m
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pos.x, 0.003, pos.z)
	mi.scale = Vector3.ONE * size * 0.3
	add_child(mi)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * size, life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, life)
	tw.chain().tween_callback(mi.queue_free)


## Explosão da carta "Bola Explosiva": clarão, estilhaços e anéis.
func explosion(pos: Vector3) -> void:
	_burst(pos, 46, Color(1.0, 0.95, 0.6), Color(1.0, 0.35, 0.1), 1.5, 0.55, 1.6)
	_burst(pos, 18, Color(0.5, 0.45, 0.5, 0.8), Color(0.3, 0.28, 0.3), 0.6, 0.9, 3.0)
	_ring(pos, Color(1.0, 0.75, 0.3, 1.0), 0.75, 0.45)
	_ring(pos, Color(1.0, 0.4, 0.15, 1.0), 0.45, 0.35)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.35)
	light.light_energy = 5.0
	light.omni_range = 1.4
	light.position = pos + Vector3(0, 0.2, 0)
	add_child(light)
	var tw := light.create_tween()
	tw.tween_property(light, "light_energy", 0.0, 0.4)
	tw.tween_callback(light.queue_free)


## Bola Torta: um anel laranja e poeira saindo da bola quando a mesa tomba.
func tip(pos: Vector3) -> void:
	_burst(pos, 34, Color(1.0, 0.75, 0.3), Color(0.55, 0.3, 0.75), 1.2, 0.6, 1.3)
	_ring(pos, Color(1.0, 0.55, 0.1, 1.0), 1.6, 0.6)


## Bola de Gelo: estilhaços azuis e um anel que cobre a mesa.
func freeze(pos: Vector3) -> void:
	_burst(pos, 40, Color(0.9, 1.0, 1.0), Color(0.3, 0.75, 1.0), 1.1, 0.7, 1.2)
	_ring(pos, Color(0.5, 0.9, 1.0, 1.0), 2.4, 0.8)
	_ring(pos, Color(0.8, 1.0, 1.0, 1.0), 0.6, 0.4)


## Meteoro: a pedra em chamas cai do alto e explode bem maior que a Bola Explosiva.
func meteor(pos: Vector3) -> void:
	explosion(pos)
	_burst(pos, 60, Color(1.0, 0.7, 0.2), Color(0.8, 0.15, 0.05), 2.4, 0.8, 2.0)
	_ring(pos, Color(1.0, 0.5, 0.15, 1.0), 1.5, 0.6)
	var p := _particles(pos + Vector3(-0.35, 0.8, 0.0), 40, 0.35)
	p.direction = Vector3(0.4, -0.92, 0.0)
	p.spread = 6.0
	p.initial_velocity_min = 2.2
	p.initial_velocity_max = 3.2
	p.gravity = Vector3.ZERO
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	p.color = Color(1.0, 0.55, 0.15)
	p.emitting = true


## Corte do Samurai: um risco de luz que atravessa a bola e corre para `toward`, a caçapa em que ela vai cair.
func slash(pos: Vector3, toward: Vector3) -> void:
	_burst(pos, 26, Color(1.0, 1.0, 1.0), Color(1.0, 0.25, 0.35), 1.2, 0.35, 0.8)
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.004, 0.012)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.85, 0.9, 1.0)
	box.material = m
	mi.mesh = box
	var way: Vector3 = _flat_way(pos, toward)
	mi.position = pos + Vector3(0, 0.03, 0) - way * 0.2
	mi.rotation.y = atan2(-way.z, way.x)
	mi.scale = Vector3(0.05, 1.0, 1.0)
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale:x", 1.0, 0.09)
	tw.parallel().tween_property(mi, "position", mi.position + way * 0.4, 0.14)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)


func _flat_way(from: Vector3, to: Vector3) -> Vector3:
	var way: Vector3 = Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	return Vector3.RIGHT if way == Vector3.ZERO else way


## Corte do Samurai: a espada aparece atrás da bola que subiu (`at`), sobe e desce cortando na direção de `toward`, a
## caçapa em que a bola vai cair, com um rastro de luz (pedido do dono: antes ela cortava de lado). O golpe acerta `strike` segundos depois de começar, junto com `TableView.slice`.
func katana(at: Vector3, toward: Vector3, strike: float) -> void:
	var dir: Vector3 = _flat_way(at, toward)
	const GRIP: float = 0.3 # da mão até onde a lâmina encontra a bola
	var hand := Node3D.new()
	hand.position = at - dir * GRIP
	# O eixo X da mão aponta para a bola e a caçapa na hora do golpe, e a lâmina desce girando no Y. O arco só
	# deita um pouco: mais que isso, de cima parecia um golpe de lado
	var up: Vector3 = Vector3.UP.rotated(dir, 0.3)
	hand.basis = Basis(dir, dir.cross(up), -up).orthonormalized()
	add_child(hand)
	var arm := Node3D.new()
	hand.add_child(arm)
	_sword_part(arm, Vector3(0.44, 0.003, 0.02), Vector3(0.25, 0.0, 0.0), CueModels.paint([Color(0.9, 0.93, 0.98), Color.WHITE, CueModels.PLAIN, 1.0, 1.0, 0.12, 0.9, 0.25]))
	_sword_part(arm, Vector3(0.44, 0.0034, 0.005), Vector3(0.25, 0.0, 0.0105), CueModels.paint([Color(1.0, 0.45, 0.55), Color.WHITE, CueModels.PLAIN, 1.0, 1.0, 0.2, 0.0, 1.6])) # o fio aceso
	_sword_part(arm, Vector3(0.008, 0.03, 0.045), Vector3(0.026, 0.0, 0.0), CueModels.paint([Color(0.95, 0.72, 0.25), Color.WHITE, CueModels.PLAIN, 1.0, 1.0, 0.25, 0.8]))
	_sword_part(arm, Vector3(0.14, 0.014, 0.018), Vector3(-0.05, 0.0, 0.0), CueModels.paint([Color(0.06, 0.06, 0.07), Color(0.75, 0.1, 0.16), CueModels.RINGS, 60.0, 1.0, 0.8]))
	const BACK: float = 1.9
	const THROUGH: float = -0.12
	const SWING: float = 0.16
	arm.rotation.y = BACK * 0.6
	arm.scale = Vector3.ONE * 0.01
	var tw := arm.create_tween()
	tw.tween_interval(maxf(strike - 0.5, 0.0))
	tw.tween_property(arm, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(arm, "rotation:y", BACK, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# O golpe: a lâmina passa pela bola (rotação 0) em 0,1 s
	tw.tween_property(arm, "rotation:y", 0.0, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void: _sword_trail(hand, BACK, THROUGH, SWING))
	tw.tween_property(arm, "rotation:y", THROUGH, SWING).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(hand, "position", hand.position + dir * 0.2, SWING).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC) # e avança com a bola
	tw.tween_interval(0.22)
	tw.tween_property(arm, "scale", Vector3.ONE * 0.01, 0.16).set_ease(Tween.EASE_IN)
	tw.tween_callback(hand.queue_free)


func _sword_part(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	mi.mesh = box
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## O arco de luz por onde a lâmina passou.
func _sword_trail(parent: Node3D, from: float, to: float, time: float) -> void:
	const CUTS: int = 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in CUTS:
		var quad: Array = []
		for k: int in 2:
			var t: float = float(i + k) / CUTS
			var dir: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, lerpf(from, to, t))
			quad.append([dir * 0.16, Color(1.0, 0.3, 0.45, 0.0)])
			quad.append([dir * 0.47, Color(1.0, 0.85, 0.92, t * 0.9)])
		for v: int in [0, 1, 2, 1, 3, 2]:
			st.set_color(quad[v][1])
			st.add_vertex(quad[v][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	var tw := mi.create_tween()
	tw.tween_interval(time * 0.6)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)


## Volta dos Mortos: duas mãos de zumbi furam o pano, uma de cada lado da bola, puxam ela para fora e afundam.
func zombie_hands(pos: Vector3) -> void:
	var skin: Material = CueModels.paint([Color(0.36, 0.62, 0.26), Color(0.2, 0.4, 0.16), CueModels.RINGS, 9.0, 1.0, 0.8, 0.0, 0.12])
	var nail: Material = CueModels.paint([Color(0.16, 0.2, 0.12), Color.WHITE, CueModels.PLAIN, 1.0, 1.0, 0.6])
	var hole := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = C.BALL_RADIUS * 1.75
	disc.bottom_radius = disc.top_radius
	disc.height = 0.0008
	disc.radial_segments = 11 # beira rasgada, e não um círculo certinho
	disc.material = CueModels.paint([Color(0.03, 0.06, 0.03), Color.WHITE, CueModels.PLAIN, 1.0, 1.0, 1.0])
	hole.mesh = disc
	hole.position = Vector3(pos.x, 0.0012, pos.z)
	hole.scale = Vector3(0.01, 1.0, 0.01)
	hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(hole)
	var whole: float = TableView.RISE_WAIT + TableView.RISE_TIME
	var ht := hole.create_tween()
	ht.tween_property(hole, "scale", Vector3.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	ht.tween_interval(whole)
	ht.tween_property(hole, "scale", Vector3(0.01, 1.0, 0.01), 0.3)
	ht.tween_callback(hole.queue_free)
	for side: float in [-1.0, 1.0]:
		var hand := Node3D.new()
		# De frente para a bola, um pouco fora de esquadro uma da outra
		hand.position = Vector3(pos.x + side * C.BALL_RADIUS * 1.55, -0.075, pos.z + side * 0.008)
		hand.rotation = Vector3(0.0, 0.0 if side < 0.0 else PI, 0.0)
		add_child(hand)
		var wrist := Node3D.new()
		hand.add_child(wrist)
		_limb(wrist, 0.0085, 0.05, Vector3(0.0, 0.012, 0.0), Vector3.ZERO, skin)
		_limb(wrist, 0.0135, 0.03, Vector3(0.0, 0.043, 0.0), Vector3.ZERO, skin)
		for f: int in 4:
			var finger := Node3D.new()
			finger.position = Vector3(0.0, 0.055, (float(f) - 1.5) * 0.0085)
			wrist.add_child(finger)
			_limb(finger, 0.0042, 0.024, Vector3(0.0, 0.01, 0.0), Vector3.ZERO, skin)
			var tip := Node3D.new()
			tip.position = Vector3(0.0, 0.02, 0.0)
			finger.add_child(tip)
			_limb(tip, 0.0038, 0.02, Vector3(0.0, 0.007, 0.0), Vector3.ZERO, skin)
			_limb(tip, 0.0026, 0.007, Vector3(0.0, 0.017, 0.0), Vector3.ZERO, nail)
			finger.rotation.z = -0.1
			# Os dedos abrem no ar e fecham na direção da bola, um depois do outro
			var ft := finger.create_tween()
			ft.tween_interval(0.3 + 0.05 * f)
			ft.tween_property(finger, "rotation:z", -0.75, 0.2)
			ft.parallel().tween_property(tip, "rotation:z", -0.8, 0.2)
		var late: float = 0.0 if side < 0.0 else 0.13
		var tw := hand.create_tween()
		tw.tween_interval(late)
		tw.tween_property(hand, "position:y", -0.012, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.tween_interval(TableView.RISE_WAIT - 0.22 - late)
		for pull: int in 3: # os mesmos três puxões da bola
			tw.tween_property(wrist, "rotation:z", 0.22, TableView.RISE_TIME / 6.0)
			tw.tween_property(wrist, "rotation:z", -0.12, TableView.RISE_TIME / 6.0)
		tw.tween_property(hand, "position:y", -0.1, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
		tw.tween_callback(hand.queue_free)


func _limb(parent: Node3D, radius: float, height: float, at: Vector3, turn: Vector3, material: Material) -> void:
	var mi := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.0)
	cap.radial_segments = 8
	cap.rings = 3
	cap.material = material
	mi.mesh = cap
	mi.position = at
	mi.rotation = turn
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## Bola que apareceu ou mudou de lugar por causa de uma carta.
func appear(pos: Vector3) -> void:
	_burst(pos, 16, Color(1.0, 0.9, 1.0), Color(0.65, 0.35, 1.0), 0.6, 0.45, 0.9)
	_ring(pos, Color(0.75, 0.5, 1.0, 1.0), 0.22, 0.4)


## Volta dos Mortos: fumaça verde de cova e um anel verde onde a bola volta.
func revive(pos: Vector3) -> void:
	# A fumaça sobe devagar (sem a gravidade das faíscas)
	var p := _particles(pos, 36, 1.4)
	p.explosiveness = 0.6
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 0.12
	p.initial_velocity_max = 0.32
	p.gravity = Vector3(0, 0.12, 0)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 1.0])
	ramp.colors = PackedColorArray([Color(0.55, 1.0, 0.35), Color(0.1, 0.4, 0.1, 0.0)])
	p.color_ramp = ramp
	p.emitting = true
	_ring(pos, Color(0.4, 1.0, 0.3, 1.0), 0.35, 0.7)


## Troca de Destino: cada bola gira num redemoinho roxo e laranja (os grupos trocaram).
func swirl(pos: Vector3) -> void:
	_burst(pos, 10, Color(0.85, 0.5, 1.0), Color(1.0, 0.6, 0.2), 0.45, 0.6, 0.8)
	_ring(pos, Color(0.7, 0.4, 1.0, 1.0), 0.2, 0.55)


## Parar o Tempo: um relógio de ouro aparece em cima da mesa, os ponteiros correm para trás
## e ele some congelando, com estilhaços de gelo (como no desenho da carta).
func clock(pos: Vector3) -> void:
	var root := Node3D.new()
	root.position = pos + Vector3(0, 0.3, 0)
	add_child(root)
	# Em pé, de frente para quem olha
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var to: Vector3 = cam.global_position - root.global_position
		root.rotation = Vector3(PI * 0.5 - atan2(to.y, Vector2(to.x, to.z).length()), atan2(to.x, to.z), 0.0)
	# Sem luz: debaixo do spot da mesa, com brilho, o mostrador virava uma bola branca e
	# ninguém via o relógio (pedido do dono). Cores próprias, abaixo do ponto do brilho.
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color = Color(0.92, 0.66, 0.2)
	var face := StandardMaterial3D.new()
	face.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	face.albedo_color = Color(0.78, 0.84, 0.9) # azul gelo claro, como na carta
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.1, 0.08, 0.14)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.2
	rim.outer_radius = 0.235
	rim.rings = 36
	rim.ring_segments = 6
	rim.material = gold
	_add_mesh(root, rim, Vector3.ZERO)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.205
	disc.bottom_radius = 0.205
	disc.height = 0.006
	disc.radial_segments = 36
	disc.material = face
	_add_mesh(root, disc, Vector3.ZERO)
	for h: int in 12:
		var tick := BoxMesh.new()
		tick.size = Vector3(0.016 if h % 3 == 0 else 0.01, 0.004, 0.04 if h % 3 == 0 else 0.022)
		tick.material = ink
		var a: float = TAU * h / 12.0
		var t := _add_mesh(root, tick, Vector3(sin(a), 0.004, cos(a)) * Vector3(0.175, 1.0, 0.175))
		t.rotation.y = a
	var hands: Array[Node3D] = []
	for k: int in 2:
		var pivot := Node3D.new()
		root.add_child(pivot)
		var hand := BoxMesh.new()
		hand.size = Vector3(0.024 - k * 0.008, 0.005, 0.11 + k * 0.05)
		hand.material = ink
		_add_mesh(pivot, hand, Vector3(0, 0.006, (0.11 + k * 0.05) * 0.5))
		hands.append(pivot)
	root.scale = Vector3.ONE * 0.05
	var tw := root.create_tween()
	tw.tween_property(root, "scale", Vector3.ONE * 0.75, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_method(func(t: float) -> void:
		hands[0].rotation.y = t * 3.0
		hands[1].rotation.y = t * 36.0, 0.0, 1.0, 1.4).set_ease(Tween.EASE_OUT)
	tw.tween_callback(freeze.bind(pos))
	tw.tween_property(root, "scale", Vector3.ONE * 0.01, 0.25).set_ease(Tween.EASE_IN)
	tw.tween_callback(root.queue_free)


## Baralho Maluco: cartas explodindo para todo lado do meio da mesa.
func card_burst(pos: Vector3) -> void:
	var card := BoxMesh.new()
	card.size = Vector3(0.07, 0.003, 0.1)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.97, 0.95, 0.9)
	m.emission_enabled = true
	m.emission = Color(0.3, 0.28, 0.25)
	card.material = m
	var suit := BoxMesh.new()
	suit.size = Vector3(0.022, 0.004, 0.022)
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.85, 0.1, 0.15)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.08, 0.08, 0.1)
	for i: int in 16:
		var c := _add_mesh(self, card, pos + Vector3(0, 0.04, 0))
		var s := _add_mesh(c, suit, Vector3(0, 0.002, 0))
		s.material_override = red if i % 2 == 0 else black
		s.rotation.y = PI * 0.25
		var a: float = TAU * i / 16.0 + 0.2 * sin(i * 2.3)
		var dist: float = 0.35 + 0.25 * float((i * 5) % 4) / 3.0
		var top: float = 0.25 + 0.1 * float(i % 3)
		var end: Vector3 = pos + Vector3(cos(a) * dist, 0.02, sin(a) * dist)
		var spin := Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9))
		var start: Vector3 = c.position
		var tw := c.create_tween()
		tw.tween_method(func(t: float) -> void:
			c.position = start.lerp(end, t) + Vector3(0, sin(t * PI) * top, 0)
			c.rotation = spin * t, 0.0, 1.0, 0.9)
		tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.25)
		tw.tween_callback(c.queue_free)
	_ring(pos, Color(1.0, 0.7, 0.3, 1.0), 0.9, 0.5)


func _add_mesh(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
