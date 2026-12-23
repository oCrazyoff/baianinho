class_name RoomView
extends Node3D
## Salão de sinuca aconchegante (direção de arte): chão de tábuas, papel de
## parede roxo, janelas de pôr do sol, neon rosa/roxo, luminária quente sobre a
## mesa e móveis low-poly da KayKit (CC0). Leve para rodar no celular e na Web.

const FLOOR_Y: float = -0.34 # mesa na altura da cintura dos personagens (o taco passa ao lado do ombro direito)
const ROOM_HALF: float = 4.5
const WALL_H: float = 3.2

const FURNITURE := "res://assets/environment/furniture/%s.gltf"
const SH_FLOOR = preload("res://game/shaders/wood_floor.gdshader")
const SH_WALL = preload("res://game/shaders/wallpaper.gdshader")
const SH_WINDOW = preload("res://game/shaders/window_sunset.gdshader")
const SH_WOOD = preload("res://game/shaders/wood_polished.gdshader")

const NEON_PINK := Color(1.0, 0.32, 0.72)
const NEON_PURPLE := Color(0.68, 0.38, 1.0)
const WARM := Color(1.0, 0.8, 0.55)

var _lamps: Array[Node3D] = []


func _ready() -> void:
	_build()


## Cada mapa (game/maps/) monta o seu lugar aqui.
func _build() -> void:
	_build_floor_and_walls()
	_build_back_wall()
	_build_side_walls()
	_build_table_lamp()
	_build_corner_lights(NEON_PURPLE, NEON_PINK)


# --- Ajudantes --------------------------------------------------------------

func _mat(color: Color, roughness: float = 0.8, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


func _wood(dark: bool = false, grain: float = 30.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SH_WOOD
	if dark:
		m.set_shader_parameter("color_a", Color(0.36, 0.19, 0.1))
		m.set_shader_parameter("color_b", Color(0.24, 0.12, 0.06))
	m.set_shader_parameter("grain_scale", grain)
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	b.material = mat
	mi.mesh = b
	mi.position = pos
	parent.add_child(mi)
	return mi


func _cyl(radius_top: float, radius_bottom: float, height: float, pos: Vector3, mat: Material, segs: int = 16) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = radius_top
	c.bottom_radius = radius_bottom
	c.height = height
	c.radial_segments = segs
	c.rings = 1
	c.material = mat
	mi.mesh = c
	mi.position = pos
	add_child(mi)
	return mi


## Móvel da KayKit, já na escala dos chibis (o pacote é ~2x maior).
func _prop(prop_name: String, pos: Vector3, rot_y: float = 0.0, s: float = 0.5) -> Node3D:
	var scene: PackedScene = load(FURNITURE % prop_name)
	var n: Node3D = scene.instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


## Tubo de neon reto (núcleo claro + brilho via glow do Environment).
func _neon_bar(size: Vector3, pos: Vector3, color: Color) -> void:
	_box(size, pos, _mat(color, 0.4, 4.0))


# --- Chão e paredes ---------------------------------------------------------

func _build_floor_and_walls() -> void:
	var size: float = ROOM_HALF * 2.0
	var floor_mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = SH_FLOOR
	plane.material = floor_mat
	floor_mi.mesh = plane
	floor_mi.position.y = FLOOR_Y
	add_child(floor_mi)

	# Tapete roxo com barra rosa embaixo da mesa (cabe a roda de jogadores)
	_box(Vector3(4.6, 0.012, 3.3), Vector3(0, FLOOR_Y + 0.006, 0), _mat(Color(0.5, 0.25, 0.42), 0.95))
	_box(Vector3(4.3, 0.014, 3.0), Vector3(0, FLOOR_Y + 0.007, 0), _mat(Color(0.25, 0.12, 0.33), 0.95))
	_box(Vector3(3.9, 0.016, 2.6), Vector3(0, FLOOR_Y + 0.008, 0), _mat(Color(0.3, 0.15, 0.4), 0.95))

	var wall := ShaderMaterial.new()
	wall.shader = SH_WALL
	wall.set_shader_parameter("floor_y", FLOOR_Y)
	wall.set_shader_parameter("height", WALL_H)
	var panel := _wood(true, 18.0)
	var trim := _wood(false, 40.0)
	var y_mid: float = FLOOR_Y + WALL_H * 0.5
	for s: float in [-1.0, 1.0]:
		_box(Vector3(size, WALL_H, 0.1), Vector3(0, y_mid, s * (ROOM_HALF + 0.05)), wall)
		_box(Vector3(0.1, WALL_H, size), Vector3(s * (ROOM_HALF + 0.05), y_mid, 0), wall)
		# Lambri de madeira com moldura em cima e rodapé
		_box(Vector3(size, 0.85, 0.05), Vector3(0, FLOOR_Y + 0.425, s * (ROOM_HALF - 0.025)), panel)
		_box(Vector3(0.05, 0.85, size), Vector3(s * (ROOM_HALF - 0.025), FLOOR_Y + 0.425, 0), panel)
		_box(Vector3(size, 0.05, 0.08), Vector3(0, FLOOR_Y + 0.87, s * (ROOM_HALF - 0.04)), trim)
		_box(Vector3(0.08, 0.05, size), Vector3(s * (ROOM_HALF - 0.04), FLOOR_Y + 0.87, 0), trim)
		_box(Vector3(size, 0.1, 0.07), Vector3(0, FLOOR_Y + 0.05, s * (ROOM_HALF - 0.035)), trim)
		_box(Vector3(0.07, 0.1, size), Vector3(s * (ROOM_HALF - 0.035), FLOOR_Y + 0.05, 0), trim)
	# Teto escuro com vigas
	_box(Vector3(size, 0.1, size), Vector3(0, FLOOR_Y + WALL_H + 0.05, 0), _mat(Color(0.1, 0.06, 0.13), 1.0))
	var beam := _wood(true, 12.0)
	for x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		_box(Vector3(0.14, 0.16, size), Vector3(x, FLOOR_Y + WALL_H - 0.08, 0), beam)

	# Neon contornando o teto (rosa na frente e atrás, roxo nas laterais)
	var neon_y: float = FLOOR_Y + WALL_H - 0.22
	_neon_bar(Vector3(size - 0.3, 0.035, 0.035), Vector3(0, neon_y, -ROOM_HALF + 0.06), NEON_PINK)
	_neon_bar(Vector3(size - 0.3, 0.035, 0.035), Vector3(0, neon_y, ROOM_HALF - 0.06), NEON_PINK)
	_neon_bar(Vector3(0.035, 0.035, size - 0.3), Vector3(-ROOM_HALF + 0.06, neon_y, 0), NEON_PURPLE)
	_neon_bar(Vector3(0.035, 0.035, size - 0.3), Vector3(ROOM_HALF - 0.06, neon_y, 0), NEON_PURPLE)


func _build_back_wall() -> void:
	var z: float = -ROOM_HALF
	# Duas janelas grandes com pôr do sol e a cidade
	var frame := _wood(true, 20.0)
	for i: int in 2:
		var x: float = -2.5 if i == 0 else 2.5
		var cy: float = FLOOR_Y + 1.95
		var glass := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.5, 1.15)
		var wm := ShaderMaterial.new()
		wm.shader = SH_WINDOW
		wm.set_shader_parameter("seed", 1.0 + i * 2.3)
		q.material = wm
		glass.mesh = q
		glass.position = Vector3(x, cy, z + 0.02)
		add_child(glass)
		_box(Vector3(1.66, 0.08, 0.1), Vector3(x, cy + 0.61, z + 0.05), frame)
		_box(Vector3(1.8, 0.07, 0.2), Vector3(x, cy - 0.61, z + 0.08), frame) # parapeito
		_box(Vector3(0.08, 1.3, 0.1), Vector3(x - 0.79, cy, z + 0.05), frame)
		_box(Vector3(0.08, 1.3, 0.1), Vector3(x + 0.79, cy, z + 0.05), frame)
		_box(Vector3(0.04, 1.15, 0.06), Vector3(x, cy, z + 0.05), frame)
		_box(Vector3(1.5, 0.04, 0.06), Vector3(x, cy + 0.1, z + 0.05), frame)
		# Plantinha no parapeito
		_prop("cactus_small_A", Vector3(x + 0.55, cy - 0.575, z + 0.1), 0.0, 0.45)
		# Sofá embaixo da janela, com mesinha e luminária de mesa
		_prop("couch_pillows", Vector3(x, FLOOR_Y, z + 0.45))
	_prop("table_low", Vector3(-2.5, FLOOR_Y, z + 1.35))
	_prop("book_set", Vector3(-2.35, FLOOR_Y + 0.21, z + 1.35), 0.4, 0.5)
	_prop("table_low", Vector3(2.5, FLOOR_Y, z + 1.35))
	_prop("lamp_table", Vector3(2.65, FLOOR_Y + 0.21, z + 1.3), 0.0, 0.45)

	# Letreiro neon no meio da parede: "SINUCA" e uma bola 8
	var sign_y: float = FLOOR_Y + 2.15
	_box(Vector3(1.9, 0.9, 0.03), Vector3(0, sign_y, z + 0.03), _mat(Color(0.08, 0.04, 0.1), 0.6))
	var label := Label3D.new()
	label.text = "SINUCA"
	label.font_size = 150
	label.outline_size = 28
	label.pixel_size = 0.0028
	label.modulate = Color(1.0, 0.55, 0.85)
	label.outline_modulate = Color(1.0, 0.15, 0.6, 0.85)
	label.position = Vector3(0, sign_y + 0.16, z + 0.06)
	label.double_sided = false
	add_child(label)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.14
	torus.outer_radius = 0.165
	torus.rings = 24
	torus.ring_segments = 8
	torus.material = _mat(NEON_PURPLE, 0.4, 4.0)
	ring.mesh = torus
	ring.rotation.x = PI * 0.5
	ring.position = Vector3(0, sign_y - 0.2, z + 0.07)
	add_child(ring)
	var eight := Label3D.new()
	eight.text = "8"
	eight.font_size = 120
	eight.outline_size = 20
	eight.pixel_size = 0.0022
	eight.modulate = Color(0.85, 0.75, 1.0)
	eight.outline_modulate = Color(0.6, 0.3, 1.0, 0.85)
	eight.position = Vector3(0, sign_y - 0.2, z + 0.07)
	add_child(eight)
	var glow := OmniLight3D.new()
	glow.light_color = NEON_PINK
	glow.light_energy = 1.2
	glow.omni_range = 2.2
	glow.position = Vector3(0, sign_y, z + 0.6)
	add_child(glow)
	# Quadros dos dois lados do letreiro
	_prop("pictureframe_medium", Vector3(-1.25, FLOOR_Y + 1.6, z + 0.01))
	_prop("pictureframe_medium", Vector3(1.25, FLOOR_Y + 1.6, z + 0.01))
	# Luminárias de pé nos cantos
	for x: float in [-3.95, 3.95]:
		_prop("lamp_standing", Vector3(x, FLOOR_Y, z + 0.5))
		var l := OmniLight3D.new()
		l.light_color = WARM
		l.light_energy = 1.1
		l.omni_range = 2.6
		l.position = Vector3(x, FLOOR_Y + 1.15, z + 0.55)
		add_child(l)


func _build_side_walls() -> void:
	var x_l: float = -ROOM_HALF
	# Parede da esquerda: suporte de tacos, estante decorada, quadros e poltrona
	var rack := _wood(true, 20.0)
	_box(Vector3(0.06, 0.08, 1.0), Vector3(x_l + 0.06, FLOOR_Y + 0.25, -1.7), rack)
	_box(Vector3(0.1, 0.06, 1.0), Vector3(x_l + 0.08, FLOOR_Y + 1.45, -1.7), rack)
	var cue_mats: Array[Material] = [_wood(false, 60.0), _wood(true, 60.0)]
	for i: int in 6:
		var cue := _cyl(0.007, 0.015, 1.42, Vector3(x_l + 0.12, FLOOR_Y + 0.98, -2.1 + i * 0.16), cue_mats[i % 2], 8)
		cue.rotation.x = 0.04 * (i % 3 - 1)
		_cyl(0.0072, 0.0072, 0.03, Vector3(x_l + 0.12, FLOOR_Y + 1.7, -2.1 + i * 0.16), _mat(Color(0.95, 0.95, 0.9), 0.4), 8)
	_prop("shelf_B_large_decorated", Vector3(x_l + 0.25, FLOOR_Y, 0.7), PI * 0.5)
	_prop("pictureframe_large_A", Vector3(x_l + 0.01, FLOOR_Y + 1.5, 2.2), PI * 0.5)
	_prop("armchair_pillows", Vector3(x_l + 0.75, FLOOR_Y, 3.0), PI * 0.65)
	_prop("cactus_medium_A", Vector3(x_l + 0.4, FLOOR_Y, 3.95))
	_prop("pictureframe_large_B", Vector3(x_l + 0.01, FLOOR_Y + 1.6, -0.6), PI * 0.5, 0.4)

	# Parede da direita: balcão do bar com banquetas e garrafas na prateleira
	var x_r: float = ROOM_HALF
	var counter := _wood(true, 14.0)
	var top := _wood(false, 24.0)
	_box(Vector3(0.55, 0.95, 2.6), Vector3(x_r - 0.95, FLOOR_Y + 0.475, 0.6), counter)
	_box(Vector3(0.7, 0.05, 2.75), Vector3(x_r - 0.98, FLOOR_Y + 0.97, 0.6), top)
	_neon_bar(Vector3(0.02, 0.02, 2.5), Vector3(x_r - 1.25, FLOOR_Y + 0.9, 0.6), NEON_PINK)
	for i: int in 3:
		_prop("chair_stool_wood", Vector3(x_r - 1.55, FLOOR_Y, -0.2 + i * 0.8), PI * 0.5)
	_prop("cabinet_medium_decorated", Vector3(x_r - 0.25, FLOOR_Y, 0.6), -PI * 0.5)
	var shelf := _wood(true, 20.0)
	var glass_colors: Array[Color] = [Color(0.2, 0.7, 0.35), Color(0.85, 0.35, 0.2), Color(0.95, 0.75, 0.25), Color(0.35, 0.45, 0.95), Color(0.75, 0.3, 0.8)]
	for row: int in 2:
		var sy: float = FLOOR_Y + 1.5 + row * 0.42
		_box(Vector3(0.22, 0.03, 2.2), Vector3(x_r - 0.12, sy, 0.6), shelf)
		for i: int in 8:
			var c: Color = glass_colors[(i + row * 3) % glass_colors.size()]
			var bm := _mat(c, 0.1, 0.35)
			bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			bm.albedo_color.a = 0.8
			var h: float = 0.2 + 0.06 * ((i * 7 + row) % 3)
			var px: float = x_r - 0.12
			var pz: float = -0.3 + i * 0.26
			_cyl(0.032, 0.036, h, Vector3(px, sy + 0.015 + h * 0.5, pz), bm, 10)
			_cyl(0.011, 0.02, 0.07, Vector3(px, sy + 0.015 + h + 0.035, pz), bm, 8)
	var bar_sign := Label3D.new()
	bar_sign.text = "BAR"
	bar_sign.font_size = 140
	bar_sign.outline_size = 26
	bar_sign.pixel_size = 0.0026
	bar_sign.modulate = Color(0.75, 0.95, 1.0)
	bar_sign.outline_modulate = Color(0.2, 0.85, 1.0, 0.85)
	bar_sign.position = Vector3(x_r - 0.04, FLOOR_Y + 2.45, 0.6)
	bar_sign.rotation.y = -PI * 0.5
	add_child(bar_sign)
	var bar_light := OmniLight3D.new()
	bar_light.light_color = Color(0.4, 0.85, 1.0)
	bar_light.light_energy = 0.8
	bar_light.omni_range = 2.0
	bar_light.position = Vector3(x_r - 0.6, FLOOR_Y + 2.2, 0.6)
	add_child(bar_light)
	_prop("cactus_medium_B", Vector3(x_r - 0.4, FLOOR_Y, 3.95))
	_prop("pictureframe_large_A", Vector3(x_r - 0.01, FLOOR_Y + 1.5, -2.4), -PI * 0.5, 0.45)
	_prop("shelf_B_small_decorated", Vector3(x_r - 0.25, FLOOR_Y, -1.6), -PI * 0.5)
	_prop("table_small", Vector3(x_r - 0.45, FLOOR_Y, 2.6))


## Luminária dupla em cima da mesa (a cúpula some na vista de cima), o spot com
## sombra e o preenchimento. É a luz principal em todos os mapas.
func _build_table_lamp(shade_color: Color = Color(0.1, 0.32, 0.2), light_color: Color = Color(1.0, 0.9, 0.72), ceiling: float = WALL_H) -> void:
	var shade := _mat(shade_color, 0.35)
	var inner := _mat(Color(1.0, 0.9, 0.7), 0.5, 1.5)
	var bulb := _mat(Color(1.0, 0.85, 0.55), 0.3, 6.0)
	var brass := _mat(Color(0.85, 0.65, 0.3), 0.25)
	brass.metallic = 0.9
	var lamp_y: float = 0.95
	var bar_len: float = 1.7
	_lamps.append(_box(Vector3(bar_len, 0.025, 0.025), Vector3(0, lamp_y + 0.12, 0), brass))
	for x: float in [-0.6, 0.6]:
		var cord: float = FLOOR_Y + ceiling - lamp_y - 0.12
		_lamps.append(_cyl(0.004, 0.004, cord, Vector3(x, lamp_y + 0.12 + cord * 0.5, 0), brass, 6))
	for x: float in [-0.75, 0.0, 0.75]:
		_lamps.append(_cyl(0.05, 0.2, 0.17, Vector3(x, lamp_y, 0), shade, 20))
		_lamps.append(_cyl(0.19, 0.19, 0.004, Vector3(x, lamp_y - 0.084, 0), inner, 20))
		_lamps.append(_cyl(0.035, 0.035, 0.05, Vector3(x, lamp_y - 0.07, 0), bulb, 10))
		_lamps.append(_cyl(0.012, 0.012, 0.05, Vector3(x, lamp_y + 0.11, 0), brass, 6))
	for m: Node3D in _lamps:
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_table_light(light_color)


## Só a luz em cima da mesa, para o lugar que tem outra luminária (a treliça da arena).
func _build_table_light(light_color: Color) -> void:
	# Luz principal: spot quente de cima, com sombra (as bolas fazem sombra no pano)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 1.6, 0)
	spot.rotation.x = -PI * 0.5
	spot.light_color = light_color
	spot.light_energy = 3.2
	spot.spot_range = 3.0
	spot.spot_angle = 52.0
	spot.spot_angle_attenuation = 0.6
	spot.shadow_enabled = true
	spot.shadow_bias = 0.02
	add_child(spot)
	# Preenchimento suave em volta da mesa
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 0.75, 0)
	fill.light_color = light_color.darkened(0.08)
	fill.light_energy = 0.8
	fill.omni_range = 2.6
	add_child(fill)


## Luz colorida nos quatro cantos: `left` de um lado, `right` do outro.
func _build_corner_lights(left: Color, right: Color, energy: float = 1.3) -> void:
	for p: Vector3 in [Vector3(-3.4, 1.9, -3.4), Vector3(3.4, 1.9, -3.4), Vector3(-3.4, 1.9, 3.4), Vector3(3.4, 1.9, 3.4)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = left if p.x < 0.0 else right
		l.light_energy = energy
		l.omni_range = 4.2
		add_child(l)


## Esconde as cúpulas das luminárias (atrapalham a visão de cima).
func set_lamps_visible(v: bool) -> void:
	for m: Node3D in _lamps:
		m.visible = v


## Modelo do Kenney Nature Kit.
func _nature(model: String, pos: Vector3, s: float, rot_y: float = 0.0) -> Node3D:
	var n: Node3D = (load("res://assets/environment/nature/%s.glb" % model) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * s
	add_child(n)
	return n


## Fogo animado (dois planos cruzados) com luz que tremula.
func _add_fire(pos: Vector3, width: float, height: float) -> void:
	for i: int in 2:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(width, height)
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/shaders/fire.gdshader")
		m.set_shader_parameter("seed", 3.7 * i)
		q.material = m
		mi.mesh = q
		mi.position = pos
		mi.rotation.y = PI * 0.5 * i + 0.3 * i
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.4
	l.omni_range = 3.6
	l.position = pos + Vector3(0, 0.15, 0.35)
	add_child(l)
	var tw := l.create_tween().set_loops()
	for e: float in [1.9, 2.7, 2.1, 2.5]:
		tw.tween_property(l, "light_energy", e, 0.16)
