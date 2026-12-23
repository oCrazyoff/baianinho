class_name TempleRoom
extends RoomView
## O pátio do templo de Neo-Tóquio, do Ato 3 da história, seguindo o mapa desenhado pelo dono
## (assets/story/act_3.png): a mesa num tablado coberto, no meio do pátio de pedra molhada, com o
## portal vermelho e a rua de neon de um lado, o salão iluminado do mestre do outro, espadas
## cravadas no chão, lanternas de pedra e chuva fina em volta. Debaixo do telhado não chove.

const YARD_Y: float = FLOOR_Y - 0.14 # o chão do pátio, um degrau abaixo do tablado
const DECK := Vector2(6.4, 5.2)
const HALF := Vector2(7.6, 6.4) # até os muros
const EAVES: float = 2.75 # altura do beiral sobre o tablado
const SH_CITY = preload("res://game/shaders/neon_city.gdshader")
const SH_RAIN = preload("res://game/shaders/rain.gdshader")

const RED := Color(0.72, 0.09, 0.06)
const TILE := Color(0.12, 0.14, 0.19)
const PLASTER := Color(0.78, 0.7, 0.6)
const CYAN := Color(0.2, 0.85, 1.0)
const LANTERN := Color(1.0, 0.68, 0.32)

var _swaying: Array[Node3D] = [] # lanternas de papel
var _time: float = 0.0


func _build() -> void:
	_build_yard()
	_build_deck()
	_build_walls()
	_build_city()
	_build_gate()
	_build_hall()
	_build_garden()
	_build_swords()
	_build_rain()
	_build_table_light(Color(1.0, 0.88, 0.7))
	_build_corner_lights(NEON_PINK.lerp(Color.WHITE, 0.25), LANTERN.lerp(Color.WHITE, 0.3), 1.0)
	_merge_boxes(self)


func _process(delta: float) -> void:
	_time += delta
	for i: int in _swaying.size():
		_swaying[i].rotation.x = sin(_time * 1.3 + i * 1.9) * 0.06


## Caixa sem sombra, para o que está longe ou no alto.
func _far(size: Vector3, pos: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var b := _box(size, pos, mat, parent)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b


## Junta as caixas paradas da mesma cor numa chamada de desenho só: são centenas de telhas,
## janelas e ripas. O que se mexe ou some na vista de cima fica de fora.
func _merge_boxes(under: Node3D) -> void:
	var groups: Dictionary = {} # cor e brilho -> [material, lugares]
	_collect_boxes(under, Transform3D.IDENTITY, groups)
	var cube := BoxMesh.new()
	for g: Array in groups.values():
		var places: Array = g[1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = cube
		mm.instance_count = places.size()
		for i: int in places.size():
			mm.set_instance_transform(i, places[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = g[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(mi)


func _collect_boxes(node: Node3D, at: Transform3D, groups: Dictionary) -> void:
	for child: Node in node.get_children():
		if not child is Node3D or child in _lamps or child in _swaying:
			continue
		var place: Transform3D = at * (child as Node3D).transform
		_collect_boxes(child, place, groups)
		var mi := child as MeshInstance3D
		if mi == null or not mi.mesh is BoxMesh or mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var box := mi.mesh as BoxMesh
		var m := box.material as StandardMaterial3D
		if m == null:
			continue
		var key: String = "%s %s %s" % [m.albedo_color.to_html(), m.roughness, m.emission_energy_multiplier if m.emission_enabled else 0.0]
		if not groups.has(key):
			groups[key] = [m, []]
		(groups[key][1] as Array).append(place.scaled_local(box.size))
		mi.mesh = null
		if mi.get_child_count() == 0:
			mi.queue_free()


# --- pátio e tablado -----------------------------------------------------------------

func _build_yard() -> void:
	var stone := _mat(Color.WHITE, 0.42)
	stone.albedo_texture = _slabs()
	stone.uv1_scale = Vector3(5, 5, 1)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(26, 26)
	plane.material = stone
	ground.mesh = plane
	ground.position.y = YARD_Y
	add_child(ground)
	# O neon e as lanternas refletidos no chão molhado
	for r: Array in [[5.6, -3.6, 1.6, 4.2, NEON_PINK, 0.5], [6.2, 1.2, 1.2, 3.4, CYAN, 0.42], [4.4, 4.4, 2.2, 1.4, NEON_PURPLE, 0.45],
			[-5.2, 0.0, 2.6, 3.6, LANTERN, 0.42], [0.4, -4.8, 4.0, 1.0, CYAN, 0.28], [-2.4, 4.7, 3.4, 1.0, NEON_PINK, 0.28]]:
		_shine(Vector3(r[0], YARD_Y + 0.012, r[1]), Vector2(r[2], r[3]), r[4], r[5])


## Lajes de pedra de tamanhos parecidos, com o rejunte escuro, pintadas numa textura pequena.
func _slabs() -> ImageTexture:
	const N: int = 256
	const ROWS: int = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	var tones: Array[Color] = []
	for i: int in ROWS * 4:
		var v: float = rng.randf_range(0.32, 0.44)
		tones.append(Color(v * 0.94, v, v * 1.12))
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var tall: int = N / ROWS
	for y: int in N:
		var row: int = y / tall
		for x: int in N:
			var sx: int = (x + (row % 2) * 34) % N
			var c: Color = tones[row * 4 + sx / 64]
			var edge: int = mini(mini(sx % 64, 63 - sx % 64), mini(y % tall, tall - 1 - y % tall))
			img.set_pixel(x, y, c.darkened(0.55) if edge < 1 else c.lightened(0.07) if edge < 3 else c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Mancha de luz macia no chão.
func _shine(pos: Vector3, size: Vector2, color: Color, strength: float) -> void:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(color * strength, 1.0), Color(0, 0, 0, 1)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.albedo_texture = t
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = size
	p.material = m
	mi.mesh = p
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## O tablado de madeira, os postes vermelhos e o telhado curvo com as lanternas. Telhado e
## lanternas somem na vista de cima, como as luminárias dos outros lugares.
func _build_deck() -> void:
	var planks := ShaderMaterial.new()
	planks.shader = SH_FLOOR
	planks.set_shader_parameter("color_a", Color(0.36, 0.22, 0.14))
	planks.set_shader_parameter("color_b", Color(0.27, 0.155, 0.1))
	_box(Vector3(DECK.x, 0.14, DECK.y), Vector3(0, FLOOR_Y - 0.07, 0), planks)
	var dark := _wood(true, 20.0)
	for s: float in [-1.0, 1.0]:
		_box(Vector3(DECK.x + 0.12, 0.1, 0.1), Vector3(0, FLOOR_Y - 0.06, s * DECK.y * 0.5), dark)
		_box(Vector3(0.1, 0.1, DECK.y + 0.12), Vector3(s * DECK.x * 0.5, FLOOR_Y - 0.06, 0), dark)
	var red := _mat(RED, 0.5)
	var black := _mat(Color(0.05, 0.05, 0.06), 0.5)
	var px: float = DECK.x * 0.5 - 0.2
	var pz: float = DECK.y * 0.5 - 0.2
	for x: float in [-px, px]:
		for z: float in [-pz, pz]:
			_cyl(0.085, 0.095, EAVES, Vector3(x, FLOOR_Y + EAVES * 0.5, z), red, 12)
			_cyl(0.115, 0.125, 0.22, Vector3(x, FLOOR_Y + 0.11, z), black, 12)
	var top: float = FLOOR_Y + EAVES
	for s: float in [-1.0, 1.0]:
		_hide_above(_far(Vector3(DECK.x + 0.5, 0.14, 0.12), Vector3(0, top - 0.1, s * pz), red))
		_hide_above(_far(Vector3(0.12, 0.14, DECK.y + 0.5), Vector3(s * px, top - 0.1, 0), red))
		_hide_above(_far(Vector3(DECK.x - 0.3, 0.07, 0.08), Vector3(0, top - 0.42, s * pz), red))
	_hide_above(_far(Vector3(DECK.x, 0.1, 0.1), Vector3(0, top + 0.05, 0), dark))
	_roof(Vector3(0, top, 0), DECK + Vector2(1.3, 1.3), 1.0, true)
	for x: float in [-1.5, 0.0, 1.5]:
		_hide_above(_paper_lantern(Vector3(x, top - 0.02, 0), 0.7, 0.15))


func _hide_above(n: Node3D) -> void:
	_lamps.append(n)


## Telhado de telha escura em duas águas, com a cumeeira e as pontas viradas para cima.
func _roof(at: Vector3, size: Vector2, rise: float, hides: bool = false, turn: float = 0.0) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = turn
	add_child(root)
	var tiles := _mat(TILE, 0.45)
	var ridge := _mat(TILE.lightened(0.12), 0.4)
	var under := _mat(Color(0.17, 0.1, 0.07), 0.9)
	# Duas inclinações por água fazem a curva: mais em pé no alto, mais deitada no beiral
	var half: float = size.y * 0.5
	var bend := Vector2(half * 0.5, rise * 0.36)
	for s: float in [-1.0, 1.0]:
		for part: Array in [[Vector2(0, rise), bend], [bend, Vector2(half, 0)]]:
			var a: Vector2 = part[0]
			var b: Vector2 = part[1]
			var mid: Vector2 = (a + b) * 0.5
			var slope: float = atan2(a.y - b.y, b.x - a.x)
			var slab := _far(Vector3(size.x, 0.07, a.distance_to(b) + 0.04), Vector3(0, mid.y, s * mid.x), tiles, root)
			slab.rotation.x = s * slope
			var lining := _far(Vector3(size.x - 0.1, 0.02, a.distance_to(b)), Vector3(0, mid.y - 0.05, s * mid.x), under, root)
			lining.rotation.x = s * slope
			var n: int = int(size.x / 0.34)
			for i: int in n + 1: # fileiras de telha
				_far(Vector3(0.05, 0.05, a.distance_to(b)), Vector3((float(i) / n - 0.5) * (size.x - 0.06), 0.05, 0), ridge, slab)
		var lip := _far(Vector3(size.x + 0.06, 0.09, 0.09), Vector3(0, 0.0, s * half), ridge, root)
		lip.rotation.x = 0.4
		for e: float in [-1.0, 1.0]: # as pontas
			var horn := _far(Vector3(0.4, 0.08, 0.1), Vector3(e * (size.x * 0.5 + 0.1), 0.09, s * half), ridge, root)
			horn.rotation.z = e * 0.5
	_far(Vector3(size.x + 0.12, 0.16, 0.16), Vector3(0, rise + 0.05, 0), ridge, root)
	if hides:
		_merge_boxes(root)
		_hide_above(root)


## Lanterna de papel pendurada em `at`.
func _paper_lantern(at: Vector3, cord: float, r: float) -> Node3D:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	_far(Vector3(0.012, cord, 0.012), Vector3(0, -cord * 0.5, 0), _mat(Color(0.06, 0.05, 0.05), 0.8), root)
	var paper := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.3
	s.radial_segments = 12
	s.rings = 7
	s.material = _mat(LANTERN, 0.8, 1.3)
	paper.mesh = s
	paper.position.y = -cord - r
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(paper)
	var cap := _mat(Color(0.07, 0.05, 0.05), 0.6)
	for y: float in [-cord - 0.01, -cord - r * 2.0 - 0.01]:
		_far(Vector3(r * 0.95, 0.04, r * 0.95), Vector3(0, y, 0), cap, root)
	_swaying.append(root)
	return root


# --- em volta ---------------------------------------------------------------------------

func _build_walls() -> void:
	var plaster := _mat(PLASTER, 0.95)
	var base := _mat(Color(0.22, 0.23, 0.26), 0.9)
	var tiles := _mat(TILE, 0.45)
	var ridge := _mat(TILE.lightened(0.12), 0.4)
	for side: int in 4:
		var long: bool = side % 2 == 0
		var near: float = HALF.y if long else HALF.x
		var wide: float = HALF.x if long else HALF.y
		var root := Node3D.new()
		root.rotation.y = side * PI * 0.5
		add_child(root)
		# De um lado fica o vão do portal, do outro o salão
		for piece: Vector2 in [Vector2(-wide, wide)] if long else [Vector2(-wide, -1.9), Vector2(1.9, wide)]:
			var w: float = piece.y - piece.x
			var x: float = (piece.x + piece.y) * 0.5
			_far(Vector3(w, 1.5, 0.2), Vector3(x, YARD_Y + 0.75, -near), plaster, root)
			_far(Vector3(w, 0.4, 0.28), Vector3(x, YARD_Y + 0.2, -near), base, root)
			for s: float in [-1.0, 1.0]:
				var cap := _far(Vector3(w + 0.1, 0.06, 0.42), Vector3(x, YARD_Y + 1.6, -near + s * 0.17), tiles, root)
				cap.rotation.x = s * 0.55
			_far(Vector3(w + 0.1, 0.12, 0.12), Vector3(x, YARD_Y + 1.74, -near), ridge, root)


## Prédios com janelas e letreiros de neon por cima dos muros; a cidade mais perto do portal.
func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2077
	var wall := _mat(Color(0.07, 0.07, 0.13), 0.9)
	for side: int in 4:
		var root := Node3D.new()
		root.rotation.y = side * PI * 0.5
		add_child(root)
		var near: float = 13.0 if side == 1 else 11.5
		# O horizonte de longe, numa folha só
		var sky := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(44, 15)
		var m := ShaderMaterial.new()
		m.shader = SH_CITY
		m.set_shader_parameter("seed", 1.0 + side * 1.7)
		q.material = m
		sky.mesh = q
		sky.position = Vector3(0, YARD_Y + 6.0, -21.0)
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(sky)
		if side == 1: # atrás do salão só o horizonte
			continue
		var x: float = -10.0
		while x < 10.0:
			var w: float = rng.randf_range(2.2, 3.4)
			var h: float = rng.randf_range(3.4, 6.4)
			var z: float = -near - rng.randf_range(0.0, 1.2)
			_far(Vector3(w, h, 1.6), Vector3(x + w * 0.5, YARD_Y + h * 0.5, z - 0.8), wall, root)
			_windows(root, Vector3(x + w * 0.5, YARD_Y + h * 0.5, z + 0.01), Vector2(w, h), rng)
			_sign(root, Vector3(x + w * rng.randf_range(0.3, 0.7), YARD_Y + rng.randf_range(2.3, h - 0.6), z + 0.12), rng)
			x += w + 0.25


func _windows(root: Node3D, at: Vector3, size: Vector2, rng: RandomNumberGenerator) -> void:
	var lit: Array[Material] = [_mat(Color(1.0, 0.78, 0.45), 0.6, 0.9), _mat(Color(0.35, 0.7, 0.85), 0.6, 0.7)]
	var y: float = 1.9
	while y < size.y - 0.4:
		for i: int in int(size.x / 0.6):
			if rng.randf() < 0.28:
				_far(Vector3(0.3, 0.4, 0.02), at + Vector3((i + 0.5) * 0.6 - size.x * 0.5, y - size.y * 0.5, 0), lit[rng.randi() % 2], root)
		y += 0.75


## Letreiro sem texto: moldura de neon com traços, ou uma bola 8.
func _sign(root: Node3D, at: Vector3, rng: RandomNumberGenerator) -> void:
	var color: Color = [NEON_PINK, CYAN, NEON_PURPLE][rng.randi() % 3]
	var tall: bool = rng.randf() < 0.5
	var size := Vector2(0.5, 1.5) if tall else Vector2(1.5, 0.6)
	var tube := _mat(color, 0.4, 3.2)
	var ink := _mat([CYAN, NEON_PINK, Color(1.0, 0.85, 0.5)][rng.randi() % 3], 0.4, 2.6)
	_far(Vector3(size.x, size.y, 0.06), at, _mat(Color(color.darkened(0.8), 1.0), 0.6, 0.6), root)
	for s: float in [-1.0, 1.0]:
		_far(Vector3(size.x, 0.04, 0.05), at + Vector3(0, s * size.y * 0.5, 0.04), tube, root)
		_far(Vector3(0.04, size.y, 0.05), at + Vector3(s * size.x * 0.5, 0, 0.04), tube, root)
	for i: int in 3:
		var k: float = (i - 1) * 0.3
		if tall:
			_far(Vector3(rng.randf_range(0.16, 0.32), 0.05, 0.03), at + Vector3(0, k * 1.35, 0.05), ink, root)
			_far(Vector3(0.05, 0.22, 0.03), at + Vector3(rng.randf_range(-0.1, 0.1), k * 1.35 - 0.1, 0.05), ink, root)
		else:
			var dash := _far(Vector3(0.3, 0.05, 0.03), at + Vector3(k * 1.35, rng.randf_range(-0.1, 0.1), 0.05), ink, root)
			dash.rotation.z = rng.randf_range(-0.5, 0.5)


## O portal vermelho da entrada (+X), com o varal de lanternas.
func _build_gate() -> void:
	var root := Node3D.new()
	root.position = Vector3(HALF.x - 0.3, YARD_Y, 0)
	root.rotation.y = -PI * 0.5
	root.scale = Vector3(0.95, 0.8, 0.95) # baixo o bastante para aparecer inteiro na tacada
	add_child(root)
	var red := _mat(RED, 0.45, 0.22)
	var black := _mat(Color(0.05, 0.05, 0.06), 0.5)
	for x: float in [-1.55, 1.55]:
		_far(Vector3(0.26, 3.1, 0.26), Vector3(x, 1.55, 0), red, root)
		_far(Vector3(0.36, 0.4, 0.36), Vector3(x, 0.2, 0), black, root)
	_far(Vector3(4.1, 0.2, 0.2), Vector3(0, 2.55, 0), red, root)
	_far(Vector3(4.3, 0.22, 0.28), Vector3(0, 3.18, 0), red, root)
	_far(Vector3(4.6, 0.12, 0.42), Vector3(0, 3.35, 0), black, root)
	for s: float in [-1.0, 1.0]:
		var tip := _far(Vector3(0.7, 0.12, 0.42), Vector3(s * 2.55, 3.45, 0), black, root)
		tip.rotation.z = s * 0.3
	_far(Vector3(0.36, 0.46, 0.1), Vector3(0, 2.86, 0.06), _mat(Color(0.85, 0.65, 0.25), 0.4, 0.2), root)
	for i: int in 5:
		var x: float = (i - 2) * 0.55
		var l := _paper_lantern(Vector3.ZERO, 0.12, 0.11)
		l.reparent(root, false)
		l.position = Vector3(x, 2.42 - 0.14 * (1.0 - absf(i - 2) * 0.5), 0.0)
	var glow := OmniLight3D.new()
	glow.light_color = NEON_PINK
	glow.light_energy = 1.6
	glow.omni_range = 4.5
	glow.position = Vector3(HALF.x - 1.4, YARD_Y + 1.8, 0)
	add_child(glow)


## O salão do mestre (-X): escada, varanda, portas de papel acesas, a mesa baixa e as almofadas.
func _build_hall() -> void:
	var root := Node3D.new()
	root.position = Vector3(-HALF.x + 0.4, YARD_Y, 0)
	root.rotation.y = PI * 0.5
	add_child(root)
	var stone := _mat(Color(0.3, 0.32, 0.36), 0.8)
	var wood := _wood(true, 16.0)
	var paper := _mat(Color(1.0, 0.86, 0.6), 0.9, 0.55)
	var tatami := _mat(Color(0.5, 0.46, 0.24), 0.95)
	for i: int in 3:
		_far(Vector3(2.4, 0.16 * (i + 1), 0.3), Vector3(0, 0.08 * (i + 1), 0.9 - i * 0.3), stone, root)
	_far(Vector3(6.4, 0.5, 4.0), Vector3(0, 0.25, -1.9), stone, root)
	_far(Vector3(6.4, 0.08, 1.2), Vector3(0, 0.54, -0.5), wood, root)
	_far(Vector3(3.0, 0.06, 2.6), Vector3(0, 0.54, -2.4), tatami, root)
	for x: float in [-3.0, -1.5, 1.5, 3.0]:
		_far(Vector3(0.16, 2.3, 0.16), Vector3(x, 1.65, -1.1), wood, root)
	for x: float in [-3.0, 3.0]:
		_far(Vector3(0.12, 2.3, 0.12), Vector3(x, 1.65, -0.05), wood, root)
	_far(Vector3(6.3, 0.18, 0.2), Vector3(0, 2.75, -1.1), wood, root)
	_far(Vector3(6.3, 0.14, 0.14), Vector3(0, 2.75, -0.05), wood, root)
	for x: float in [-2.25, 2.25]:
		_shoji(root, Vector3(x, 1.62, -1.1), Vector2(1.36, 2.1), paper, wood)
	_shoji(root, Vector3(0, 1.62, -3.6), Vector2(6.2, 2.1), paper, wood)
	# Lá dentro
	_far(Vector3(1.25, 0.1, 0.66), Vector3(0, 0.98, -2.4), wood, root)
	_far(Vector3(1.1, 0.02, 0.52), Vector3(0, 1.04, -2.4), _mat(Color(0.05, 0.06, 0.07), 0.95), root)
	for x: float in [-0.5, 0.5]:
		_far(Vector3(0.1, 0.4, 0.4), Vector3(x, 0.76, -2.4), wood, root)
		_far(Vector3(0.44, 0.1, 0.4), Vector3(x * 0.9, 0.62, -1.75), _mat(Color(0.6, 0.12, 0.16), 0.95), root)
	# Corrimão vermelho dos dois lados da escada
	var red := _mat(RED.darkened(0.15), 0.5)
	for s: float in [-1.0, 1.0]:
		_far(Vector3(1.7, 0.07, 0.07), Vector3(s * 2.25, 1.0, 0.05), red, root)
		_far(Vector3(1.7, 0.05, 0.05), Vector3(s * 2.25, 0.8, 0.05), red, root)
		for k: int in 3:
			_far(Vector3(0.08, 0.55, 0.08), Vector3(s * (1.45 + k * 0.8), 0.82, 0.05), red, root)
	_roof(Vector3(-HALF.x - 1.4, YARD_Y + 2.85, 0), Vector2(7.6, 5.4), 1.7, false, PI * 0.5)
	var warm := OmniLight3D.new()
	warm.light_color = LANTERN
	warm.light_energy = 2.0
	warm.omni_range = 4.6
	warm.position = Vector3(-HALF.x + 0.3, YARD_Y + 1.8, 0)
	add_child(warm)


## Porta corrediça de papel com a grade de madeira.
func _shoji(root: Node3D, at: Vector3, size: Vector2, paper: Material, wood: Material) -> void:
	_far(Vector3(size.x, size.y, 0.04), at, paper, root)
	var cols: int = maxi(3, roundi(size.x / 0.34))
	for i: int in cols + 1:
		_far(Vector3(0.035, size.y, 0.06), at + Vector3((float(i) / cols - 0.5) * size.x, 0, 0), wood, root)
	for i: int in 6:
		_far(Vector3(size.x, 0.035, 0.06), at + Vector3(0, (i / 5.0 - 0.5) * size.y, 0), wood, root)


## Lanternas de pedra, arbustos e pedras encostados nos muros.
func _build_garden() -> void:
	for p: Vector2 in [Vector2(-4.6, -4.7), Vector2(4.7, -4.8), Vector2(-4.7, 4.7), Vector2(4.6, 4.8)]:
		_stone_lantern(Vector3(p.x, YARD_Y, p.y))
	for b: Array in [[-6.4, -5.3, 1.5], [-2.0, -5.7, 1.3], [2.6, -5.7, 1.5], [6.5, -5.2, 1.3], [-6.5, 5.3, 1.4], [-0.8, 5.7, 1.4], [3.0, 5.6, 1.3], [6.5, 5.4, 1.5]]:
		_nature("plant_bushDetailed", Vector3(b[0], YARD_Y, b[1]), b[2], b[0])
	for r: Array in [["rock_largeA", -3.4, -5.6, 0.8], ["rock_smallD", 1.3, -5.6, 1.3], ["rock_largeC", 1.4, 5.6, 0.7], ["rock_smallA", -3.2, 5.6, 1.3]]:
		_nature(r[0], Vector3(r[1], YARD_Y, r[2]), r[3], r[1])


func _stone_lantern(at: Vector3) -> void:
	var stone := _mat(Color(0.34, 0.36, 0.4), 0.9)
	_cyl(0.24, 0.28, 0.12, at + Vector3(0, 0.06, 0), stone, 8)
	_cyl(0.08, 0.11, 0.6, at + Vector3(0, 0.42, 0), stone, 8)
	_cyl(0.24, 0.16, 0.1, at + Vector3(0, 0.77, 0), stone, 8)
	_far(Vector3(0.24, 0.22, 0.24), at + Vector3(0, 0.93, 0), _mat(LANTERN, 0.6, 2.2))
	for x: float in [-0.13, 0.13]:
		for z: float in [-0.13, 0.13]:
			_far(Vector3(0.05, 0.22, 0.05), at + Vector3(x, 0.93, z), stone)
	_cyl(0.06, 0.34, 0.18, at + Vector3(0, 1.13, 0), stone, 8)
	_cyl(0.0, 0.07, 0.12, at + Vector3(0, 1.27, 0), stone, 8)
	_shine(at + Vector3(0, 0.014, 0), Vector2(2.2, 2.2), LANTERN, 0.32)


## Espadas cravadas no chão, em grupos, meio tortas.
func _build_swords() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var places: Array[Transform3D] = []
	for c: Vector2 in [Vector2(-3.4, -4.5), Vector2(-0.4, -4.9), Vector2(3.2, -4.5), Vector2(5.2, -2.7), Vector2(5.2, 2.6), Vector2(3.3, 4.5), Vector2(0.4, 4.8), Vector2(-3.3, 4.5), Vector2(-4.6, -2.6), Vector2(-4.6, 2.7)]:
		for i: int in rng.randi_range(2, 3):
			var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2))
			places.append(Transform3D(turn, Vector3(c.x + rng.randf_range(-0.5, 0.5), YARD_Y, c.y + rng.randf_range(-0.3, 0.3))))
	var blade := BoxMesh.new()
	blade.size = Vector3(0.045, 0.78, 0.012)
	var steel := _mat(Color(0.72, 0.78, 0.88), 0.25, 0.12)
	steel.metallic = 0.3
	var guard := CylinderMesh.new()
	guard.top_radius = 0.06
	guard.bottom_radius = 0.06
	guard.height = 0.02
	guard.radial_segments = 10
	guard.rings = 1
	var grip := BoxMesh.new()
	grip.size = Vector3(0.042, 0.26, 0.034)
	for part: Array in [[blade, steel, 0.36], [guard, _mat(Color(0.75, 0.55, 0.2), 0.4), 0.76], [grip, _mat(Color(0.1, 0.09, 0.12), 0.9), 0.9]]:
		var mesh: PrimitiveMesh = part[0]
		mesh.material = part[1]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = places.size()
		for i: int in places.size():
			mm.set_instance_transform(i, places[i].translated_local(Vector3(0, part[2], 0)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


## Chuva só em volta do telhado, nunca em cima da mesa.
func _build_rain() -> void:
	const DROPS: int = 520
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var streak := QuadMesh.new()
	streak.size = Vector2(0.012, 0.42)
	var m := ShaderMaterial.new()
	m.shader = SH_RAIN
	streak.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = streak
	mm.instance_count = DROPS
	for i: int in DROPS:
		var at := Vector2.ZERO
		while absf(at.x) < DECK.x * 0.5 + 0.75 and absf(at.y) < DECK.y * 0.5 + 0.75:
			at = Vector2(rng.randf_range(-9.0, 9.0), rng.randf_range(-8.0, 8.0))
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(at.x, YARD_Y + 7.0, at.y)))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-9, YARD_Y, -8), Vector3(18, 7.5, 16))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
