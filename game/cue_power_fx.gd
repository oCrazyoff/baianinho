class_name CuePowerFx
extends Node3D
## Efeito no taco que cresce com a Barra de Poder (pedido do dono): todo mundo na mesa
## vê quanto falta para cada um soltar o poder.
##
## Níveis (a barra vai de 0 a 1):
## - até 0,25: nada;
## - 0,25 a 0,6: um brilho azul que corre pela haste até a ponta;
## - 0,6 a 1: o brilho fica roxo e mais forte, e saem faíscas da haste;
## - cheia: dourado pulsando, chama na ponta e faíscas por todo o taco.
## Fica preso no nó do taco (eixo Y local); `tip_sign` diz de que lado fica a ponta.
## Só CPUParticles3D e um shader leve: roda no site e no celular.

const GLOW_SHADER := preload("res://game/shaders/cue_power.gdshader")

## Cores por nível: frio (começo), roxo (quase), ouro (cheio).
const COLD := Color(0.3, 0.75, 1.0)
const WARM := Color(0.85, 0.35, 1.0)
const FULL := Color(1.0, 0.78, 0.25)

var length: float = 1.45
var tip_sign: float = -1.0

var _level: float = 0.0 # o que está sendo mostrado (anda suave até o alvo)
var _target: float = 0.0
var _shell: MeshInstance3D
var _mat: ShaderMaterial
var _sparks: CPUParticles3D
var _flame: CPUParticles3D
var _built: bool = false
## Na sua própria tacada em primeira pessoa: brilho mais fraco e sem chama na ponta,
## para não tapar a branca.
var subtle: bool = false:
	set(v):
		if v != subtle:
			subtle = v
			_apply()


func _init(p_length: float = 1.45, p_tip_sign: float = -1.0) -> void:
	length = p_length
	tip_sign = p_tip_sign


func _ready() -> void:
	_build()


## Barra de poder de 0 a 1. `instant` pula a animação (ao trocar de partida).
func set_level(value: float, instant: bool = false) -> void:
	_target = clampf(value, 0.0, 1.0)
	if instant:
		_level = _target
		_apply()


static func color_for(level: float) -> Color:
	if level >= 1.0:
		return FULL
	if level < 0.6:
		return COLD
	return COLD.lerp(WARM, clampf((level - 0.6) / 0.35, 0.0, 1.0))


func _build() -> void:
	if _built:
		return
	_built = true
	# Casca de luz em volta da haste (um pouco mais grossa que o taco)
	_shell = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.height = length * 0.92
	c.top_radius = 0.022
	c.bottom_radius = 0.022
	c.radial_segments = 10
	c.rings = 1
	_shell.mesh = c
	_mat = ShaderMaterial.new()
	_mat.shader = GLOW_SHADER
	_mat.set_shader_parameter("tip_sign", tip_sign)
	_mat.set_shader_parameter("half_length", length * 0.46)
	_shell.material_override = _mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shell)
	# Faíscas saindo da haste inteira
	_sparks = CPUParticles3D.new()
	_sparks.amount = 28
	_sparks.lifetime = 0.55
	_sparks.local_coords = false
	_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_sparks.emission_box_extents = Vector3(0.012, length * 0.42, 0.012)
	_sparks.direction = Vector3(0, 1, 0)
	_sparks.spread = 180.0
	_sparks.initial_velocity_min = 0.08
	_sparks.initial_velocity_max = 0.3
	_sparks.gravity = Vector3(0, 0.25, 0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.0
	_sparks.mesh = _spark_mesh(0.012)
	_sparks.emitting = false
	add_child(_sparks)
	# Chama na ponta quando a barra está cheia
	_flame = CPUParticles3D.new()
	_flame.amount = 22
	_flame.lifetime = 0.45
	_flame.local_coords = false
	_flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flame.emission_sphere_radius = 0.02
	_flame.position = Vector3(0, tip_sign * length * 0.47, 0)
	_flame.direction = Vector3(0, 1, 0)
	_flame.spread = 25.0
	_flame.initial_velocity_min = 0.15
	_flame.initial_velocity_max = 0.35
	_flame.gravity = Vector3(0, 0.6, 0)
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0))
	_flame.scale_amount_curve = curve
	_flame.mesh = _spark_mesh(0.03)
	_flame.color = FULL
	_flame.emitting = false
	add_child(_flame)
	_apply()


func _spark_mesh(size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _dot_texture()
	q.material = m
	return q


static var _dot: GradientTexture2D

static func _dot_texture() -> GradientTexture2D:
	if _dot == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_dot = GradientTexture2D.new()
		_dot.gradient = g
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 32
		_dot.height = 32
	return _dot


func _process(delta: float) -> void:
	if not _built:
		return
	if absf(_level - _target) > 0.001:
		_level = move_toward(_level, _target, delta * 0.8)
		_apply()
	if _level >= 1.0 and not subtle:
		# Cheia: pulsa
		_mat.set_shader_parameter("strength", 1.6 + 0.6 * sin(Time.get_ticks_msec() * 0.008))


func _apply() -> void:
	if not _built:
		return
	var on: bool = _level >= 0.25
	_shell.visible = on
	var col: Color = color_for(_level)
	_mat.set_shader_parameter("glow_color", col)
	_mat.set_shader_parameter("strength", 0.35 + 1.1 * clampf((_level - 0.25) / 0.75, 0.0, 1.0))
	_mat.set_shader_parameter("speed", 1.5 + 3.0 * _level)
	_sparks.emitting = _level >= 0.6
	var k: float = clampf((_level - 0.6) / 0.4, 0.0, 1.0)
	_sparks.initial_velocity_max = 0.15 + 0.3 * k
	_sparks.scale_amount_max = 0.6 + 0.8 * k
	_sparks.color = col * 2.0
	_flame.emitting = _level >= 1.0 and not subtle
	if subtle:
		_mat.set_shader_parameter("strength", 0.3 + 0.4 * clampf((_level - 0.25) / 0.75, 0.0, 1.0))
