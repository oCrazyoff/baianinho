class_name CuePowerFx
extends Node3D
## Efeito no taco quando a Barra de Poder está cheia (pedido do dono): todo mundo na mesa
## vê que aquele jogador pode soltar o poder, e qual poder é. Antes de encher, nada aparece.
##
## Um visual para cada poder, tirado dos desenhos do dono (assets/cards/<id>.png):
## - Fogo do Inferno: o taco pega fogo, com brasas subindo;
## - Mão de Mestre: brilho dourado com estrelinhas;
## - Redemoinho: espiral de água azul-turquesa com gotas;
## - Corte do Samurai: lâmina de luz varrendo o taco e pétalas de cerejeira caindo;
## - Maldição: fumaça roxa e verde;
## - Assalto: brilho roxo e dourado com pó de giz azul.
## Fica preso no nó do taco (eixo Y local); `tip_sign` diz de que lado fica a ponta.
## Só CPUParticles3D e um shader leve: roda no site e no celular.

const GLOW_SHADER := preload("res://game/shaders/cue_power.gdshader")

## [cor principal, segunda cor, desenho do shader, velocidade, força]
const LOOKS: Dictionary = {
	"hellfire": [Color(1.0, 0.8, 0.25), Color(0.9, 0.15, 0.0), 3, 1.2, 1.3],
	"master_hand": [Color(1.0, 0.8, 0.3), Color(1.0, 0.95, 0.6), 0, 1.0, 1.4],
	"whirlpool": [Color(0.55, 1.0, 0.95), Color(0.1, 0.55, 0.85), 1, 1.0, 1.6],
	"samurai_cut": [Color(0.45, 0.85, 1.0), Color(1.0, 1.0, 1.0), 2, 1.0, 2.0],
	"curse": [Color(0.7, 0.25, 1.0), Color(0.3, 1.0, 0.4), 4, 1.0, 2.2],
	"heist": [Color(0.75, 0.4, 1.0), Color(1.0, 0.8, 0.35), 0, 0.7, 1.2],
}

var length: float = 1.45
var tip_sign: float = -1.0

var _full: bool = false
var _power: String = ""
var _shell: MeshInstance3D
var _mat: ShaderMaterial
var _main: CPUParticles3D # o efeito principal ao longo do taco
var _extra: CPUParticles3D # o detalhe (brasas, gotas, pétalas, pó de giz)
var _base_strength: float = 1.0
var _built: bool = false
## Na sua própria tacada em primeira pessoa: só a casca, fraca, para não tapar a branca.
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


## Barra de poder de 0 a 1: o efeito só liga com ela cheia. `power_id` escolhe o visual.
func set_level(value: float, power_id: String = "", _instant: bool = false) -> void:
	var full: bool = value >= 1.0 and LOOKS.has(power_id)
	if full == _full and power_id == _power:
		return
	_full = full
	_power = power_id
	_apply()


func is_on() -> bool:
	return _full


func _build() -> void:
	if _built:
		return
	_built = true
	_shell = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.height = length * 0.92
	c.top_radius = 0.024
	c.bottom_radius = 0.024
	c.radial_segments = 12
	c.rings = 1
	_shell.mesh = c
	_mat = ShaderMaterial.new()
	_mat.shader = GLOW_SHADER
	_mat.set_shader_parameter("tip_sign", tip_sign)
	_mat.set_shader_parameter("half_length", length * 0.46)
	_shell.material_override = _mat
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shell)
	_main = _particles()
	_extra = _particles()
	_apply()


func _particles() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.local_coords = false
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.014, length * 0.42, 0.014)
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
	return p


## Configura as partículas para o poder (tamanho, cor, para onde vão).
func _setup(p: CPUParticles3D, amount: int, life: float, size: Vector2, color: Color, gravity: Vector3,
		speed: Vector2, spread: float, shrink: bool, square: bool = false, solid: bool = false) -> void:
	p.amount = amount
	p.lifetime = life
	p.mesh = _quad(size, square, solid)
	p.color = color
	p.gravity = gravity
	p.direction = Vector3.UP
	p.spread = spread
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	if shrink:
		var curve := Curve.new()
		curve.add_point(Vector2(0, 1))
		curve.add_point(Vector2(1, 0.1))
		p.scale_amount_curve = curve
	else:
		p.scale_amount_curve = null


func _apply() -> void:
	if not _built:
		return
	_shell.visible = _full
	_main.emitting = _full and not subtle
	_extra.emitting = _full and not subtle
	if not _full:
		return
	var look: Array = LOOKS[_power]
	_mat.set_shader_parameter("glow_color", look[0])
	_mat.set_shader_parameter("second_color", look[1])
	_mat.set_shader_parameter("pattern", look[2])
	_mat.set_shader_parameter("speed", look[3])
	_base_strength = float(look[4]) * (0.35 if subtle else 1.0)
	_mat.set_shader_parameter("strength", _base_strength)
	# O fogo é mais grosso que o taco; os outros ficam colados na haste
	var thick: float = 2.4 if _power == "hellfire" else 1.0
	_shell.scale = Vector3(thick, 1.0, thick)
	match _power:
		"hellfire":
			_setup(_main, 90, 0.55, Vector2(0.07, 0.13), Color(1.0, 0.4, 0.05), Vector3(0, 1.2, 0), Vector2(0.1, 0.3), 75.0, true)
			# Labaredas em pé, sem girar
			_main.angle_max = 0.0
			_main.angular_velocity_min = 0.0
			_main.angular_velocity_max = 0.0
			_setup(_extra, 30, 0.9, Vector2(0.022, 0.022), Color(1.0, 0.75, 0.3), Vector3(0, 0.5, 0), Vector2(0.15, 0.45), 40.0, true)
		"master_hand":
			_setup(_main, 30, 0.9, Vector2(0.055, 0.055), Color(1.0, 0.82, 0.35), Vector3.ZERO, Vector2(0.02, 0.08), 180.0, true)
			_setup(_extra, 20, 1.2, Vector2(0.022, 0.022), Color(1.0, 0.95, 0.7), Vector3(0, 0.1, 0), Vector2(0.03, 0.1), 180.0, false)
		"whirlpool":
			_setup(_main, 40, 0.8, Vector2(0.04, 0.04), Color(0.4, 0.95, 1.0), Vector3(0, 0.35, 0), Vector2(0.08, 0.2), 180.0, false)
			_setup(_extra, 24, 1.0, Vector2(0.02, 0.02), Color(0.8, 1.0, 1.0), Vector3(0, 0.2, 0), Vector2(0.05, 0.15), 180.0, false)
		"samurai_cut":
			_setup(_main, 36, 1.8, Vector2(0.055, 0.032), Color(1.0, 0.55, 0.75), Vector3(0.05, -0.18, 0), Vector2(0.03, 0.1), 180.0, false, false, true)
			_setup(_extra, 24, 0.35, Vector2(0.022, 0.022), Color(0.6, 0.95, 1.0), Vector3.ZERO, Vector2(0.2, 0.5), 180.0, true)
		"curse":
			_setup(_main, 30, 1.4, Vector2(0.13, 0.13), Color(0.6, 0.2, 1.0, 0.7), Vector3(0, 0.12, 0), Vector2(0.01, 0.05), 180.0, false)
			_setup(_extra, 18, 1.2, Vector2(0.1, 0.1), Color(0.25, 1.0, 0.4, 0.6), Vector3(0, 0.15, 0), Vector2(0.01, 0.05), 180.0, false)
		"heist":
			_setup(_main, 26, 1.0, Vector2(0.028, 0.028), Color(0.3, 0.6, 1.0), Vector3(0, -0.3, 0), Vector2(0.02, 0.08), 180.0, false, true, true)
			_setup(_extra, 26, 0.8, Vector2(0.045, 0.045), Color(0.85, 0.55, 1.0), Vector3(0, 0.1, 0), Vector2(0.03, 0.1), 180.0, true)


func _process(_delta: float) -> void:
	if not _full or subtle:
		return
	var now: float = Time.get_ticks_msec() * 0.001
	if _power == "curse":
		# A Maldição treme, como a bola 8 do desenho
		position = Vector3(sin(now * 47.0), 0.0, cos(now * 39.0)) * 0.004
	elif position != Vector3.ZERO:
		position = Vector3.ZERO
	_mat.set_shader_parameter("strength", _base_strength * (1.0 + 0.25 * sin(now * 5.0)))


static var _meshes: Dictionary = {}

func _quad(size: Vector2, square: bool, solid: bool = false) -> QuadMesh:
	var key: String = "%s|%s|%s" % [size, square, solid]
	if _meshes.has(key):
		return _meshes[key]
	var q := QuadMesh.new()
	q.size = size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	# Fumaça, pétalas e giz têm cor de verdade (não somam luz)
	m.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if solid else BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	if not square:
		m.albedo_texture = _dot_texture()
	q.material = m
	_meshes[key] = q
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
