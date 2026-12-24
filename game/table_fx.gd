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


## Corte do Samurai: um risco de luz atravessando a bola.
func slash(pos: Vector3) -> void:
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
	mi.position = pos + Vector3(0, 0.03, 0)
	mi.rotation = Vector3(0.0, 0.7, 0.25)
	mi.scale = Vector3(0.05, 1.0, 1.0)
	add_child(mi)
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale:x", 1.0, 0.09)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(mi.queue_free)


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
