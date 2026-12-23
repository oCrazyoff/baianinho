class_name CharacterKit
extends RefCounted
## Protótipo do sistema de personagens montáveis.
##
## Descoberta que sustenta tudo: os 13 bonecos da Kenney usam o MESMO esqueleto de
## 7 ossos (root, pernas, tronco, braços, cabeça), e cada vértice é 100% de um osso
## só. Ou seja, cada pedaço do corpo é rígido e preso a um osso. Por isso dá para:
## - trocar a cabeça de um com o corpo de outro (as malhas servem no mesmo esqueleto);
## - pendurar QUALQUER peça nova num osso (chapéu na cabeça, barriga no tronco,
##   disco do buraco negro em volta do tronco) sem precisar de "rig" nem de pesos;
## - pintar as roupas trocando as cores da textura de paleta (512x512, uma cor por quadradinho);
## - trocar o material do corpo inteiro (skin especial, como a do Vazio).
## Todas as animações e a pose de tacada continuam funcionando, porque o esqueleto é o mesmo.
##
## Uma "receita" é um Dictionary simples (cabe no perfil salvo e na mensagem "profile"):
## {
##   "model": "male-a",            # corpo base (um dos 13)
##   "head": "female-b",           # cabeça de outro modelo (opcional)
##   "shirt": Color, "legs": Color,# cores da roupa (opcional)
##   "skin": "void",               # material especial do corpo todo (opcional)
##   "parts": ["straw_hat", ...],  # peças do catálogo PARTS
## }

const MODEL_DIR := "res://assets/characters/mini/character-%s.glb"

## Catálogo de peças: osso, forma e onde fica (na escala do modelo, antes do 1,65).
## Cada peça é desenhada por código (leve: poucas dezenas de triângulos) ou, no
## futuro, por um .glb pequeno feito no Blender com o mesmo ponto de origem.
const PARTS: Dictionary = {
	"straw_hat": {"bone": "head", "slot": "hat"},
	"cap_back": {"bone": "head", "slot": "hat"},
	"belly": {"bone": "torso", "slot": "body"},
	"towel": {"bone": "torso", "slot": "shoulder"},
	"horns": {"bone": "head", "slot": "hat"},
	"void_core": {"bone": "head", "slot": "head"},
	"accretion_disk": {"bone": "torso", "slot": "aura"},
	"halo_rings": {"bone": "torso", "slot": "aura"},
}



## Aplica a receita num personagem já montado (depois do rebuild).
static func apply(ch: ChibiCharacter, recipe: Dictionary) -> void:
	var sk: Skeleton3D = ch.get("_skeleton")
	if sk == null:
		return
	var body: MeshInstance3D = sk.find_child("body-mesh", false, false)
	var head: MeshInstance3D = sk.find_child("head-mesh", false, false)
	# Cabeça de outro modelo: mesma malha, mesmo esqueleto
	if recipe.has("head") and head != null:
		var other: Node = (load(MODEL_DIR % String(recipe["head"])) as PackedScene).instantiate()
		var oh: MeshInstance3D = other.find_child("head-mesh", true, false)
		if oh != null:
			head.mesh = oh.mesh
			head.skin = oh.skin
		other.free()
		_reapply_outline(ch, head)
	# Cores da roupa: troca os quadradinhos da paleta usados pelo tronco e pelas pernas
	if (recipe.has("shirt") or recipe.has("legs")) and body != null:
		_recolor(ch, body, head, recipe)
	# Skin especial: material do corpo inteiro
	match String(recipe.get("skin", "")):
		"void":
			var m := _void_body_material()
			for mi: MeshInstance3D in [body, head]:
				if mi != null:
					mi.material_override = m
	var hide_head := false
	for id: String in recipe.get("parts", []):
		if id == "void_core":
			hide_head = true
		_attach(ch, sk, id)
	if hide_head and head != null:
		head.visible = false


# --- cores -------------------------------------------------------------------

static func _recolor(ch: ChibiCharacter, body: MeshInstance3D, _head: MeshInstance3D, recipe: Dictionary) -> void:
	var base: StandardMaterial3D = body.mesh.surface_get_material(0) as StandardMaterial3D
	if base == null or base.albedo_texture == null:
		return
	var img: Image = base.albedo_texture.get_image()
	img.decompress()
	var sk: Skeleton3D = ch.get("_skeleton")
	var a: Array = body.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var k: int = bones.size() / uv.size()
	var colors := PackedColorArray()
	colors.resize(uv.size())
	colors.fill(Color(0, 0, 0, 1))
	var from_to := {}
	var groups: Array = []
	if recipe.has("shirt"):
		groups.append([[sk.find_bone("torso"), sk.find_bone("arm-left"), sk.find_bone("arm-right")], recipe["shirt"], sk.find_bone("torso"), "shirt"])
	if recipe.has("legs"):
		groups.append([[sk.find_bone("leg-left"), sk.find_bone("leg-right")], recipe["legs"], sk.find_bone("leg-left"), "legs"])
	for g: Array in groups:
		# As cores da Kenney vêm em degradês (claro/escuro do mesmo tom). Junta as cores
		# parecidas em grupos e fica com o grupo que mais aparece (o osso principal vale dobrado).
		# O peso é a área de cada triângulo (o cinto tem muitos vértices, mas pouca área)
		var clusters: Array = [] # [cor de referência, área]
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t: int in range(0, idx.size(), 3):
			var i0: int = idx[t]
			if not bones[i0 * k] in g[0]:
				continue
			var area: float = (verts[idx[t + 1]] - verts[i0]).cross(verts[idx[t + 2]] - verts[i0]).length()
			var c: Color = _texel(img, (uv[i0] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0)
			var w: float = area * (2.0 if bones[i0 * k] == g[2] else 1.0)
			var found := false
			for cl: Array in clusters:
				if _same_tone(cl[0], c):
					cl[1] += w
					found = true
					break
			if not found:
				clusters.append([c, w])
		if clusters.is_empty():
			continue
		var main: Color = clusters[0][0]
		var best: float = clusters[0][1]
		for cl: Array in clusters:
			if cl[1] > best:
				best = cl[1]
				main = cl[0]
		# Marca a região pelos ossos (r = camisa, g = calça); o shader troca pixel a pixel
		for v: int in uv.size():
			if bones[v * k] in g[0]:
				if g[3] == "shirt":
					colors[v] = Color(1, 0, 0, 1)
				else:
					colors[v] = Color(0, 1, 0, 1)
		from_to[g[3]] = [main, g[1]]
	a[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	body.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/kit_recolor.gdshader")
	m.set_shader_parameter("albedo_tex", base.albedo_texture)
	m.set_shader_parameter("raw_tex", base.albedo_texture)
	for part: String in from_to:
		var ft: Array = from_to[part]
		m.set_shader_parameter(part + "_from", Vector3(ft[0].r, ft[0].g, ft[0].b))
		m.set_shader_parameter(part + "_to", Vector3(ft[1].r, ft[1].g, ft[1].b))
	var o := ShaderMaterial.new()
	o.shader = preload("res://game/shaders/outline.gdshader")
	o.set_shader_parameter("color", ChibiCharacter.OUTLINE_COLOR)
	o.set_shader_parameter("grow", 0.0045)
	m.next_pass = o
	body.set_surface_override_material(0, m)


## Mesmo tom: matiz parecido (ou os dois cinzas) e saturação parecida.
static func _same_tone(a: Color, b: Color) -> bool:
	if a.s < 0.15 or b.s < 0.15:
		return a.s < 0.15 and b.s < 0.15 and absf(a.v - b.v) < 0.25
	var dh: float = absf(a.h - b.h)
	dh = minf(dh, 1.0 - dh)
	return dh < 0.05 and absf(a.s - b.s) < 0.2 and absf(a.v - b.v) < 0.3


static func _texel(img: Image, t: Vector2) -> Color:
	var p := Vector2i((t * Vector2(img.get_size())).floor())
	return img.get_pixelv(p.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE))


# --- peças -------------------------------------------------------------------

static func _attach(ch: ChibiCharacter, sk: Skeleton3D, id: String) -> void:
	var info: Dictionary = PARTS.get(id, {})
	if info.is_empty():
		return
	var att := BoneAttachment3D.new()
	att.name = "part_" + id
	sk.add_child(att)
	att.bone_name = info["bone"]
	var node: Node3D = _build_part(id)
	att.add_child(node)
	# A peça nasce no lugar de descanso do osso: compensa a posição do osso
	var rest: Transform3D = sk.get_bone_global_rest(sk.find_bone(info["bone"]))
	node.transform = rest.affine_inverse() * node.transform


static func _build_part(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"straw_hat":
			var straw := _mat(Color(0.93, 0.8, 0.45))
			var band := _mat(Color(0.55, 0.12, 0.1))
			_add(root, _cyl(0.34, 0.34, 0.025, 20), straw, Vector3(0, 0.62, -0.01))
			_add(root, _cyl(0.17, 0.2, 0.14, 16), straw, Vector3(0, 0.69, -0.01))
			_add(root, _cyl(0.205, 0.205, 0.035, 16), band, Vector3(0, 0.645, -0.01))
		"cap_back":
			var red := _mat(Color(0.85, 0.15, 0.15))
			var s := SphereMesh.new()
			s.radius = 0.25
			s.height = 0.25
			s.is_hemisphere = true
			s.radial_segments = 16
			s.rings = 4
			_add(root, s, red, Vector3(0, 0.6, -0.01))
			var visor := BoxMesh.new()
			visor.size = Vector3(0.26, 0.02, 0.18)
			_add(root, visor, red, Vector3(0, 0.6, -0.27))
		"belly":
			# Barriga do Seu Zé: um ovo achatado na frente do tronco, da cor da regata
			var s := SphereMesh.new()
			s.radius = 0.11
			s.height = 0.2
			s.radial_segments = 14
			s.rings = 8
			var mi := _add(root, s, _mat(Color(0.95, 0.95, 0.92)), Vector3(0, 0.22, 0.07))
			mi.scale = Vector3(1.2, 1.0, 0.9)
		"towel":
			var b := BoxMesh.new()
			b.size = Vector3(0.11, 0.02, 0.2)
			var mi := _add(root, b, _mat(Color(0.96, 0.96, 0.96)), Vector3(0.1, 0.36, -0.02))
			mi.rotation = Vector3(0, 0, -0.35)
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.112, 0.022, 0.03)
			var st := _add(root, stripe, _mat(Color(0.2, 0.45, 0.85)), Vector3(0.1, 0.36, 0.05))
			st.rotation = Vector3(0, 0, -0.35)
		"horns":
			var gold := _mat(Color(0.95, 0.75, 0.25))
			for sx: float in [-1.0, 1.0]:
				var c := CylinderMesh.new()
				c.top_radius = 0.0
				c.bottom_radius = 0.05
				c.height = 0.18
				c.radial_segments = 8
				var mi := _add(root, c, gold, Vector3(0.13 * sx, 0.68, -0.02))
				mi.rotation = Vector3(0, 0, -0.45 * sx)
		"void_core":
			# Cabeça de buraco negro: esfera preta com anel de fótons brilhando
			var s := SphereMesh.new()
			s.radius = 0.2
			s.height = 0.4
			s.radial_segments = 20
			s.rings = 10
			_add(root, s, _black_hole_material(), Vector3(0, 0.5, 0), false)
			var ring := TorusMesh.new()
			ring.inner_radius = 0.2
			ring.outer_radius = 0.235
			ring.rings = 24
			ring.ring_segments = 6
			var r := _add(root, ring, _glow_mat(Color(1.0, 0.85, 0.55), 2.5), Vector3(0, 0.5, 0), false)
			r.rotation = Vector3(PI * 0.5, 0, 0)
		"accretion_disk":
			var disk := TorusMesh.new()
			disk.inner_radius = 0.2
			disk.outer_radius = 0.42
			disk.rings = 32
			disk.ring_segments = 4
			var mi := _add(root, disk, _disk_material(), Vector3(0, 0.25, 0), false)
			mi.scale = Vector3(1, 0.06, 1)
			mi.rotation = Vector3(0.25, 0, 0.12)
			mi.set_script(_Spin)
		"halo_rings":
			for i: int in 2:
				var t := TorusMesh.new()
				t.inner_radius = 0.33 + i * 0.07
				t.outer_radius = 0.35 + i * 0.07
				t.rings = 28
				t.ring_segments = 4
				var mi := _add(root, t, _glow_mat(Color(0.75, 0.6, 1.0), 1.6), Vector3(0, 0.3, 0), false)
				mi.rotation = Vector3(0.6 + i * 0.9, i * 1.2, 0)
				mi.set_script(_Spin)
	return root


static func _add(root: Node3D, mesh: Mesh, mat: Material, pos: Vector3, outline: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m: Material = mat
	if outline and m is StandardMaterial3D:
		m = (m as StandardMaterial3D).duplicate()
		var o := ShaderMaterial.new()
		o.shader = preload("res://game/shaders/outline.gdshader")
		o.set_shader_parameter("color", ChibiCharacter.OUTLINE_COLOR)
		o.set_shader_parameter("grow", 0.0045)
		m.next_pass = o
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	return mi


static func _cyl(top: float, bottom: float, h: float, seg: int) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


static func _glow_mat(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c * energy
	return m


static func _black_hole_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/void_skin.gdshader")
	m.set_shader_parameter("rim_color", Color(1.0, 0.7, 0.35))
	m.set_shader_parameter("rim_power", 5.0)
	return m


static func _void_body_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/void_skin.gdshader")
	m.set_shader_parameter("rim_color", Color(0.6, 0.35, 1.0))
	m.set_shader_parameter("rim_power", 2.5)
	return m


static func _disk_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/accretion_disk.gdshader")
	return m


static func _reapply_outline(ch: ChibiCharacter, mi: MeshInstance3D) -> void:
	var base: Material = mi.mesh.surface_get_material(0)
	if base == null:
		return
	var m: Material = base.duplicate()
	var o := ShaderMaterial.new()
	o.shader = preload("res://game/shaders/outline.gdshader")
	o.set_shader_parameter("color", ChibiCharacter.OUTLINE_COLOR)
	o.set_shader_parameter("grow", 0.0045)
	m.next_pass = o
	mi.set_surface_override_material(0, m)


## Gira devagar (disco e anéis do Vazio).
class _Spin extends MeshInstance3D:
	func _process(delta: float) -> void:
		rotate_object_local(Vector3.UP, delta * 1.4)

# --- roupa do jogador (o que fica salvo no perfil e vai pelo online) ---------

## Peças que o jogador escolhe, por lugar. "" = nada.
const OUTFIT_SLOTS: Dictionary = {
	"hat": ["", "straw_hat", "cap_back", "horns"],
	"body": ["", "belly", "towel"],
	"aura": ["", "halo_rings"],
	"skin": ["", "void"],
}
const SLOT_NAMES: Dictionary = {
	"": "Nada", "straw_hat": "Chapéu de palha", "cap_back": "Boné", "horns": "Chifres",
	"belly": "Barriga", "towel": "Pano no ombro", "halo_rings": "Anéis de luz", "void": "Vazio",
}
## Cores para camisa e calça (o guia de design pede poucas e fortes).
const COLORS: Array[String] = [
	"f2f2ee", "2b2b33", "e23b3b", "ff8a1f", "ffd23f", "3fbf6a", "2fb7c9", "3b6fe2", "8a4fe0", "ff6fb0",
]


## Limpa uma roupa que veio de fora (arquivo ou rede): só valores conhecidos.
static func sanitize(o: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not o is Dictionary:
		return out
	var d: Dictionary = o
	var head: String = str(d.get("head", ""))
	for p: Dictionary in CharacterPresets.PRESETS:
		if p["model"] == head:
			out["head"] = head
	for part: String in ["shirt", "legs"]:
		var c: String = str(d.get(part, ""))
		if c in COLORS:
			out[part] = c
	for slot: String in OUTFIT_SLOTS:
		var v: String = str(d.get(slot, ""))
		if v != "" and v in OUTFIT_SLOTS[slot]:
			out[slot] = v
	return out


## Roupa salva -> receita do apply().
static func recipe(outfit: Dictionary) -> Dictionary:
	var o: Dictionary = sanitize(outfit)
	var r: Dictionary = {"parts": []}
	if o.has("head"):
		r["head"] = o["head"]
	for part: String in ["shirt", "legs"]:
		if o.has(part):
			r[part] = Color.html(o[part])
	for slot: String in ["hat", "body", "aura"]:
		if o.has(slot):
			(r["parts"] as Array).append(o[slot])
	if o.has("skin"):
		r["skin"] = o["skin"]
	return r


## Aparência de um jogador da sala: o personagem escolhido mais a roupa dele.
static func look_for(character: int, outfit: Variant) -> Dictionary:
	var l: Dictionary = CharacterPresets.get_look(character)
	var o: Dictionary = sanitize(outfit)
	if not o.is_empty():
		l["outfit"] = o
	return l
