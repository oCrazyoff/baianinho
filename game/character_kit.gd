class_name CharacterKit
extends RefCounted
## Personagens montáveis em cima dos bonecos da Kenney.
##
## Descoberta que sustenta tudo: os 13 bonecos da Kenney usam o MESMO esqueleto de
## 7 ossos (root, pernas, tronco, braços, cabeça), e cada vértice é 100% de um osso
## só. Ou seja, cada pedaço do corpo é rígido e preso a um osso. Por isso dá para:
## - trocar a cabeça de um com o corpo de outro (as malhas servem no mesmo esqueleto);
## - pendurar QUALQUER peça nova num osso (chapéu e óculos na cabeça, barriga e
##   gravata no tronco) sem precisar de "rig" nem de pesos;
## - trocar a cor da pele e do cabelo: a textura é uma paleta (colormap.png) de faixas
##   em degradê, e cada triângulo usa uma faixa só. Mudar a pele é mover o UV dos
##   triângulos da faixa da pele para outra faixa (o degradê pintado continua igual);
## - pintar camisa e calça trocando o tom no shader (kit_recolor);
## - trocar o material do corpo inteiro (skin especial, como a do Vazio).
## Todas as animações e a pose de tacada continuam funcionando, porque o esqueleto é o mesmo.
##
## Uma "receita" é um Dictionary simples (sai da roupa salva no perfil, veja `recipe`):
## {
##   "head": "female-b",            # cabeça de outro modelo (opcional)
##   "shirt": Color, "legs": Color, # cores da roupa (opcional)
##   "skin_tone": "deep",           # SKIN_TONES (opcional)
##   "hair": "blond",               # HAIR_TONES (opcional)
##   "skin": "void",                # material especial do corpo todo (opcional)
##   "parts": ["straw_hat", ...],   # peças do catálogo PARTS
## }

const MODEL_DIR := "res://assets/characters/mini/character-%s.glb"
const ATLAS := "res://assets/characters/mini/Textures/colormap.png"

## A paleta tem 8 faixas por linha (64 px: uma lisa e uma em degradê) e 4 linhas.
const CELL := Vector2(0.125, 0.25)

## Medidas da cabeça e do tronco dos bonecos (na escala do modelo, antes do 1,65).
## A frente é +Z. Os olhos ficam em x = ±0,06, y = 0,485; a boca em y = 0,42.
const FACE_Z: float = 0.168
const EYE_Y: float = 0.485
const EYE_X: float = 0.062
const MOUTH_Y: float = 0.42
const HEAD_HALF: float = 0.227
## Haste dos óculos: encostada na lateral do rosto, que nas 13 cabeças fica em x = 0,17 (as
## orelhas vão até 0,23 e o cabelo até HEAD_HALF); ela vai da frente até a orelha (pedido do dono).
const TEMPLE_X: float = 0.177
const HEAD_BASE: float = 0.343
## Alto do crânio das cabeças da Kenney (sem topete, coque nem quepe): onde os chapéus encostam.
const SKULL_TOP: float = 0.671
const CHEST_Z: float = 0.105
## Ombro esquerdo e comprimento do braço (até o meio da mão), como em ChibiCharacter.
const SHOULDER_L := Vector3(0.0999, 0.28775, -0.01725)
const HAND_LEN: float = 0.235

## Tons de pele: [faixa da paleta (coluna, linha), brilho, nome].
const SKIN_TONES: Dictionary = {
	"cream": [Vector2i(3, 2), 0.9, "Clara"],
	"light": [Vector2i(2, 2), 1.0, "Bege"],
	"peach": [Vector2i(0, 2), 1.0, "Pêssego"],
	"brown": [Vector2i(1, 2), 1.0, "Morena"],
	"deep": [Vector2i(1, 2), 0.72, "Escura"],
	"green": [Vector2i(4, 2), 1.0, "Verde"],
	"blue": [Vector2i(0, 1), 1.0, "Azul"],
	"purple": [Vector2i(2, 1), 1.0, "Roxa"],
	"red": [Vector2i(7, 2), 1.0, "Vermelha"],
	"gray": [Vector2i(4, 3), 1.0, "Cinza"],
}
const HAIR_TONES: Dictionary = {
	"black": [Vector2i(3, 3), 0.85, "Preto"],
	"dark_brown": [Vector2i(1, 2), 0.7, "Castanho escuro"],
	"brown": [Vector2i(1, 2), 0.92, "Castanho"],
	"blond": [Vector2i(0, 3), 1.0, "Loiro"],
	"ginger": [Vector2i(6, 2), 1.0, "Ruivo"],
	"red": [Vector2i(7, 2), 1.0, "Vermelho"],
	"white": [Vector2i(7, 3), 1.0, "Branco"],
	"gray": [Vector2i(4, 3), 1.0, "Grisalho"],
	"blue": [Vector2i(0, 1), 1.0, "Azul"],
	"purple": [Vector2i(2, 1), 1.0, "Roxo"],
	"pink": [Vector2i(3, 1), 1.0, "Rosa"],
	"green": [Vector2i(4, 2), 1.0, "Verde"],
}

## Catálogo de peças: osso e lugar. "view": de que lado a loja mostra a peça (PI = de
## costas). Cada peça é desenhada por código (poucas dezenas
## de triângulos), sempre com o contorno escuro dos bonecos.
const PARTS: Dictionary = {
	"straw_hat": {"bone": "head", "slot": "hat"},
	"cap": {"bone": "head", "slot": "hat"},
	"cap_back": {"bone": "head", "slot": "hat"},
	"beanie": {"bone": "head", "slot": "hat"},
	"top_hat": {"bone": "head", "slot": "hat"},
	"cowboy": {"bone": "head", "slot": "hat"},
	"crown": {"bone": "head", "slot": "hat"},
	"headband": {"bone": "head", "slot": "hat"},
	"horns": {"bone": "head", "slot": "hat"},
	"glasses": {"bone": "head", "slot": "face"},
	"sunglasses": {"bone": "head", "slot": "face"},
	"mustache": {"bone": "head", "slot": "face"},
	"beard": {"bone": "head", "slot": "face"},
	"bow_tie": {"bone": "torso", "slot": "neck"},
	"chain": {"bone": "torso", "slot": "neck"},
	"scarf": {"bone": "torso", "slot": "neck"},
	"towel": {"bone": "torso", "slot": "neck"},
	"belly": {"bone": "torso", "slot": "body"},
	"pen_ear": {"bone": "head", "slot": "face"},
	"glasses_cord": {"bone": "torso", "slot": "neck"},
	"apron": {"bone": "torso", "slot": "top"},
	"guarana": {"bone": "arm-left", "slot": "hand"},
	"phone": {"bone": "arm-left", "slot": "hand"},
	"notebook": {"bone": "arm-left", "slot": "hand"},
	"chalk": {"bone": "arm-left", "slot": "hand"},
	"headset": {"bone": "torso", "slot": "neck"},
	"jacket": {"bone": "torso", "slot": "top"},
	"jersey_r": {"bone": "torso", "slot": "top"},
	"jersey_m": {"bone": "torso", "slot": "top"},
	"hachimaki": {"bone": "head", "slot": "hat"},
	"topknot": {"bone": "head", "slot": "hat"},
	"gi": {"bone": "torso", "slot": "top"},
	"thin_blade": {"bone": "torso", "slot": "body"},
	"crow_cape": {"bone": "torso", "slot": "top", "view": PI},
	"haori": {"bone": "torso", "slot": "top"},
	"kamishimo": {"bone": "torso", "slot": "top"},
	"denim_jacket": {"bone": "torso", "slot": "top"},
	"round_shades": {"bone": "head", "slot": "face"},
	"umbrella": {"bone": "arm-left", "slot": "hand"},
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
	# A camisa do corpo é achada com a cabeça dele mesmo (a pele do corpo é a desta cabeça)
	var own: Dictionary = _analyze(sk, body, head) if recipe.has("head") and body != null and head != null else {}
	# Cabeça de outro modelo: mesma malha, mesmo esqueleto
	if recipe.has("head") and head != null:
		var other: Node = (load(MODEL_DIR % String(recipe["head"])) as PackedScene).instantiate()
		var oh: MeshInstance3D = other.find_child("head-mesh", true, false)
		if oh != null:
			head.mesh = oh.mesh
			head.skin = oh.skin
		other.free()
		_reapply_outline(head)
	if body == null or head == null:
		return
	var info: Dictionary = _analyze(sk, body, head)
	if not own.is_empty():
		info["shirt_color"] = own["shirt_color"]
		info["shirt_cell"] = own["shirt_cell"]
		for cell: Vector2i in own["skin_cells"]:
			if not cell in info["skin_cells"]:
				(info["skin_cells"] as Array).append(cell)
	if recipe.has("shirt") or recipe.has("legs") or recipe.has("skin_tone") or recipe.has("hair") or recipe.get("tank", false):
		_paint(sk, body, recipe, info, false)
		_paint(sk, head, recipe, info, true)
	for id: String in recipe.get("parts", []):
		if id in COVERING_HATS:
			_squash_hair(head)
	# Cores que as peças usam (barba da cor do cabelo, barriga e boné da cor da camisa)
	var box: AABB = head.mesh.get_aabb()
	var ctx: Dictionary = {
		"top": box.end.y,
		"box": box,
		"width": clampf(box.size.x, 0.45, 0.6),
		"hair": tone_color(HAIR_TONES, String(recipe["hair"])) if recipe.has("hair") else info["hair_color"],
		"shirt": recipe["shirt"] if recipe.has("shirt") else info["shirt_color"],
		"shirt_set": recipe.has("shirt"),
	}
	# Skin especial: material do corpo inteiro
	match String(recipe.get("skin", "")):
		"void":
			var m := _void_body_material()
			for mi: MeshInstance3D in [body, head]:
				mi.material_override = m
	var hide_head := false
	for id: String in recipe.get("parts", []):
		if id == "void_core":
			hide_head = true
		_attach(sk, id, ctx)
	if hide_head:
		head.visible = false


# --- análise do modelo -------------------------------------------------------

## Descobre a faixa da pele e a do cabelo (pelos triângulos da cabeça) e a cor
## principal da camisa. A pele é a faixa que mais cobre a frente do rosto; o cabelo,
## a maior faixa da cabeça fora a pele (sem contar olhos e boca, que são pequenos).
static func _analyze(sk: Skeleton3D, body: MeshInstance3D, head: MeshInstance3D) -> Dictionary:
	var img: Image = _atlas_image()
	var a: Array = head.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = _indices(a)
	var front: Dictionary = {}
	var top: Dictionary = {}
	var side: Dictionary = {}
	for t: int in range(0, idx.size(), 3):
		var p0: Vector3 = vs[idx[t]]
		var n: Vector3 = (vs[idx[t + 1]] - p0).cross(vs[idx[t + 2]] - p0)
		var area: float = n.length()
		if area < SMALL:
			continue # olhos, sobrancelhas e boca
		var c: Vector3 = (p0 + vs[idx[t + 1]] + vs[idx[t + 2]]) / 3.0
		var cell: Vector2i = _cell((uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0)
		var nz: Vector3 = n.normalized()
		# A cabeça é um cubo de pele; o cabelo fica em cima e por fora dele
		var outside: bool = absf(c.x) > 0.232 or c.z < -0.177 or c.z > 0.173 or c.y > 0.676
		if c.z > 0.14 and absf(nz.z) > 0.7 and c.y < 0.56:
			front[cell] = float(front.get(cell, 0.0)) + area
		if c.y > 0.62 or outside:
			top[cell] = float(top.get(cell, 0.0)) + area
		if absf(nz.x) > 0.7 and c.y < 0.5 and not outside:
			side[cell] = float(side.get(cell, 0.0)) + area
	var skin: Vector2i = _biggest(front, Vector2i(-1, -1))
	var hair: Vector2i = _biggest(top, skin)
	if hair != Vector2i(-1, -1) and float(top[hair]) < 0.1:
		hair = Vector2i(-1, -1)
	# Orelhas e laterais às vezes usam outro tom de pele da paleta
	var skins: Array[Vector2i] = [skin]
	for cell: Vector2i in side:
		if cell.y == 2 and cell.x <= 3 and cell != skin and cell != hair and float(side[cell]) >= 0.05:
			skins.append(cell)
	return {
		"skin_cells": skins,
		"hair_cell": hair,
		"hair_color": _cell_color(img, hair) if hair.x >= 0 else Color(0.25, 0.2, 0.18),
		"shirt_color": _main_tone(sk, body, ["torso", "arm-left", "arm-right"], skins),
		"shirt_cell": _main_cell(sk, body, ["torso", "arm-left", "arm-right"], skins),
	}


## Triângulo menor que isso (área x2) é detalhe do rosto: olho, sobrancelha, boca.
const SMALL: float = 0.0008


static func _biggest(d: Dictionary, skip: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var amount: float = 0.0
	for k: Vector2i in d:
		if k != skip and float(d[k]) > amount:
			amount = d[k]
			best = k
	return best


static func _cell(t: Vector2) -> Vector2i:
	return Vector2i(clampi(floori(t.x / CELL.x), 0, 7), clampi(floori(t.y / CELL.y), 0, 3))


## Cor do meio do degradê de uma faixa (para as amostras na tela e as peças).
static func _cell_color(img: Image, cell: Vector2i) -> Color:
	var p := Vector2((cell.x + 0.75) * CELL.x, (cell.y + 0.5) * CELL.y)
	return _texel(img, p)


static func tone_color(table: Dictionary, id: String) -> Color:
	if not table.has(id):
		return Color.WHITE
	var t: Array = table[id]
	var c: Color = _cell_color(_atlas_image(), t[0])
	var k: float = float(t[1])
	return Color(c.r * k, c.g * k, c.b * k)


static var _atlas: Image

static func _atlas_image() -> Image:
	if _atlas == null:
		_atlas = (load(ATLAS) as Texture2D).get_image()
		_atlas.decompress()
	return _atlas


static func _indices(a: Array) -> PackedInt32Array:
	var idx := PackedInt32Array()
	if a[Mesh.ARRAY_INDEX] != null:
		idx = a[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		idx.resize(vs.size())
		for i: int in vs.size():
			idx[i] = i
	return idx


## Tom que mais cobre os ossos dados (as cores da Kenney vêm em degradês: junta as
## parecidas e fica com o grupo de maior área).
## Faixa da paleta que mais cobre esses ossos, fora a pele (é a da camisa).
static func _main_cell(sk: Skeleton3D, mi: MeshInstance3D, bone_names: Array, skip: Array[Vector2i]) -> Vector2i:
	var img: Image = _atlas_image()
	var a: Array = mi.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = _indices(a)
	var k: int = bones.size() / uv.size()
	var want: Array[int] = []
	for n: String in bone_names:
		want.append(sk.find_bone(n))
	var skin_colors: Array[Color] = []
	for cell: Vector2i in skip:
		if cell.x >= 0:
			skin_colors.append(_texel(img, (Vector2(cell) + Vector2(0.25, 0.5)) * CELL))
	var area_of: Dictionary = {}
	for t: int in range(0, idx.size(), 3):
		if not bones[idx[t] * k] in want:
			continue
		var tuv: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
		var cell: Vector2i = _cell(tuv)
		var c: Color = _texel(img, tuv)
		if cell in skip or skin_colors.any(func(s: Color) -> bool: return _same_tone(s, c)):
			continue
		area_of[cell] = float(area_of.get(cell, 0.0)) + (verts[idx[t + 1]] - verts[idx[t]]).cross(verts[idx[t + 2]] - verts[idx[t]]).length()
	return _biggest(area_of, Vector2i(-1, -1))


static func _main_tone(sk: Skeleton3D, mi: MeshInstance3D, bone_names: Array, skip: Array[Vector2i] = []) -> Color:
	var img: Image = _atlas_image()
	var a: Array = mi.mesh.surface_get_arrays(0)
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = _indices(a)
	var k: int = bones.size() / uv.size()
	var want: Array[int] = []
	for n: String in bone_names:
		want.append(sk.find_bone(n))
	# A pele das mãos às vezes usa outra faixa da paleta com o mesmo tom: compara pela cor
	var skin_colors: Array[Color] = []
	for cell: Vector2i in skip:
		if cell.x >= 0:
			skin_colors.append(_texel(img, (Vector2(cell) + Vector2(0.25, 0.5)) * CELL))
	var clusters: Array = []
	for t: int in range(0, idx.size(), 3):
		var i0: int = idx[t]
		if not bones[i0 * k] in want:
			continue
		var tuv: Vector2 = (uv[i0] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
		if _cell(tuv) in skip:
			continue # a pele do pescoço e das mãos não é a camisa
		var area: float = (verts[idx[t + 1]] - verts[i0]).cross(verts[idx[t + 2]] - verts[i0]).length()
		var c: Color = _texel(img, (uv[i0] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0)
		if skin_colors.any(func(s: Color) -> bool: return _same_tone(s, c)):
			continue
		var found := false
		for cl: Array in clusters:
			if _same_tone(cl[0], c):
				cl[1] += area
				found = true
				break
		if not found:
			clusters.append([c, area])
	var main := Color(0.9, 0.9, 0.9)
	var best: float = 0.0
	for cl: Array in clusters:
		if cl[1] > best:
			best = cl[1]
			main = cl[0]
	return main


# --- cores -------------------------------------------------------------------

## Pinta uma malha (corpo ou cabeça). A malha vira "um vértice por canto de
## triângulo", para cada triângulo poder mudar de faixa na paleta sozinho.
## COLOR: r = camisa (tronco e braços), g = calça (pernas), b = brilho (pele ou cabelo
## mais escuros que a paleta), a = 1.
static func _paint(sk: Skeleton3D, mi: MeshInstance3D, recipe: Dictionary, info: Dictionary, is_head: bool) -> void:
	var base: StandardMaterial3D = mi.mesh.surface_get_material(0) as StandardMaterial3D
	if base == null or base.albedo_texture == null:
		return
	var a: Array = _unindex(mi.mesh.surface_get_arrays(0))
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var k: int = bones.size() / uv.size()
	var colors := PackedColorArray()
	colors.resize(uv.size())
	colors.fill(Color(0, 0, 1, 1))
	var swaps: Array = [] # [faixa de origem, [faixa nova, brilho, nome]]
	if recipe.has("skin_tone"):
		for cell: Vector2i in info["skin_cells"]:
			if cell.x >= 0:
				swaps.append([cell, SKIN_TONES[recipe["skin_tone"]]])
	if is_head and recipe.has("hair") and (info["hair_cell"] as Vector2i).x >= 0:
		swaps.append([info["hair_cell"], HAIR_TONES[recipe["hair"]]])
	for t: int in range(0, uv.size(), 3):
		var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
		var area: float = (vs[t + 1] - vs[t]).cross(vs[t + 2] - vs[t]).length()
		for s: Array in swaps:
			# Olhos e boca (pequenos) ficam como estão: o preto do olho pode ser da cor do cabelo
			if cell != s[0] or (is_head and area < SMALL and s[0] == info["hair_cell"]):
				continue
			var to: Array = s[1]
			var shift: Vector2 = Vector2((to[0] as Vector2i) - cell) * CELL
			for j: int in 3:
				uv[t + j] += shift
				colors[t + j].b = float(to[1])
			break
	# Regata: as mangas viram pele (o braço inteiro fica de fora)
	var bare: Dictionary = {}
	if not is_head and recipe.get("tank", false) and not (info["skin_cells"] as Array).is_empty():
		var arms: Array[int] = [sk.find_bone("arm-left"), sk.find_bone("arm-right")]
		var to_cell: Vector2i = info["skin_cells"][0]
		var bright: float = 1.0
		if recipe.has("skin_tone"):
			to_cell = SKIN_TONES[recipe["skin_tone"]][0]
			bright = float(SKIN_TONES[recipe["skin_tone"]][1])
		for t: int in range(0, uv.size(), 3):
			if not bones[t * k] in arms:
				continue
			var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
			if cell in info["skin_cells"] or (recipe.has("skin_tone") and cell == to_cell):
				for j: int in 3:
					bare[t + j] = true # mão: já é pele, não é camisa
				continue
			var shift: Vector2 = Vector2(to_cell - cell) * CELL
			for j: int in 3:
				uv[t + j] += shift
				colors[t + j].b = bright
				bare[t + j] = true
	# Camisa e calça: marca a região pelos ossos; o shader troca o tom pixel a pixel
	var from_to: Dictionary = {}
	if not is_head:
		var shirt_bones: Array[int] = [sk.find_bone("torso"), sk.find_bone("arm-left"), sk.find_bone("arm-right")]
		var leg_bones: Array[int] = [sk.find_bone("leg-left"), sk.find_bone("leg-right")]
		if recipe.has("shirt"):
			from_to["shirt"] = [info["shirt_color"], recipe["shirt"]]
		if recipe.has("legs"):
			from_to["legs"] = [_main_tone(sk, mi, ["leg-left", "leg-right"], info["skin_cells"]), recipe["legs"]]
		for v: int in uv.size():
			var b: int = bones[v * k]
			var tv: int = v - v % 3
			if recipe.has("shirt") and b in shirt_bones and not bare.has(v) and _cell((uv[tv] + uv[tv + 1] + uv[tv + 2]) / 3.0) == info["shirt_cell"]:
				colors[v].r = 1.0
			elif recipe.has("legs") and b in leg_bones:
				colors[v].g = 1.0
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = preload("res://game/shaders/kit_recolor.gdshader")
	m.set_shader_parameter("albedo_tex", base.albedo_texture)
	m.set_shader_parameter("raw_tex", base.albedo_texture)
	for part: String in from_to:
		var ft: Array = from_to[part]
		m.set_shader_parameter(part + "_from", Vector3(ft[0].r, ft[0].g, ft[0].b))
		m.set_shader_parameter(part + "_to", Vector3(ft[1].r, ft[1].g, ft[1].b))
	m.next_pass = _outline_material()
	mi.set_surface_override_material(0, m)


## Copia a malha com um vértice por canto de triângulo (sem índice).
static func _unindex(src: Array) -> Array:
	var idx: PackedInt32Array = _indices(src)
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var vs: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var count: int = vs.size()
	for at: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
		var data: Variant = src[at]
		if data == null:
			continue
		var per: int = maxi(1, data.size() / count) if count > 0 else 1
		var dst: Variant
		match at:
			Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL:
				dst = PackedVector3Array()
			Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
				dst = PackedVector2Array()
			Mesh.ARRAY_BONES:
				dst = PackedInt32Array()
			_:
				dst = PackedFloat32Array()
		dst.resize(idx.size() * per)
		for i: int in idx.size():
			for j: int in per:
				dst[i * per + j] = data[idx[i] * per + j]
		out[at] = dst
	return out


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

static func _attach(sk: Skeleton3D, id: String, ctx: Dictionary) -> void:
	var info: Dictionary = PARTS.get(id, {})
	if info.is_empty():
		return
	var att := BoneAttachment3D.new()
	att.name = "part_" + id
	sk.add_child(att)
	att.bone_name = info["bone"]
	var node: Node3D = _build_part(id, ctx)
	att.add_child(node)
	# A peça nasce no lugar de descanso do osso: compensa a posição do osso
	var rest: Transform3D = sk.get_bone_global_rest(sk.find_bone(info["bone"]))
	node.transform = rest.affine_inverse() * node.transform


static func _build_part(id: String, ctx: Dictionary) -> Node3D:
	var root := Node3D.new()
	var top: float = float(ctx.get("top", 0.67))
	var w: float = float(ctx.get("width", 0.4535))
	# O chapéu encosta no alto do crânio, nunca em cima do topete ou do coque: esses ficam por
	# dentro, e a copa cresce o que for preciso para cobrir o cabelo (pedido do dono)
	var skull: float = minf(top, SKULL_TOP)
	var hat_y: float = skull - 0.045
	var lift: float = maxf(0.0, top - skull) # cabelo acima do crânio
	var hair: Color = ctx.get("hair", Color(0.25, 0.2, 0.18))
	var shirt: Color = ctx.get("shirt", Color(0.9, 0.9, 0.9))
	match id:
		"straw_hat":
			var straw := _mat(Color(0.93, 0.8, 0.45))
			var dark := _mat(Color(0.78, 0.63, 0.32))
			_add(root, _cyl(w * 0.78, w * 0.8, 0.025, 24), straw, Vector3(0, hat_y, 0))
			_add(root, _cyl(w * 0.4, w * 0.47, 0.15 + lift, 18), straw, Vector3(0, hat_y + 0.08 + lift * 0.5, 0))
			_add(root, _cyl(w * 0.48, w * 0.48, 0.04, 18), _mat(Color(0.55, 0.12, 0.1)), Vector3(0, hat_y + 0.035, 0))
			# Trama da palha: dois anéis mais escuros na aba
			for r: float in [0.62, 0.72]:
				var ring := TorusMesh.new()
				ring.inner_radius = w * r
				ring.outer_radius = w * r + 0.008
				ring.rings = 24
				ring.ring_segments = 4
				_add(root, ring, dark, Vector3(0, hat_y + 0.012, 0), false)
		"cap", "cap_back":
			var col: Color = shirt if bool(ctx.get("shirt_set", false)) else Color(0.85, 0.15, 0.15)
			if id == "cap_back":
				col = Color(0.85, 0.15, 0.15) # boné virado: sempre vermelho, com a frente branca
			var dome := SphereMesh.new()
			dome.radius = w * 0.55
			dome.height = w * 0.55
			dome.is_hemisphere = true
			dome.radial_segments = 18
			dome.rings = 5
			var dm := _add(root, dome, _mat(col), Vector3(0, hat_y - 0.06, 0))
			var cap_s: float = maxf(0.78, (top + 0.015 - (hat_y - 0.06)) / dome.radius)
			dm.scale = Vector3(1.0, cap_s, 1.0)
			if id == "cap_back":
				# Fecho de trás, que agora fica na testa: abertura com a tira por cima
				var strap := BoxMesh.new()
				strap.size = Vector3(w * 0.38, 0.03, 0.02)
				_add(root, strap, _mat(Color(0.95, 0.95, 0.92)), Vector3(0, hat_y - 0.03, w * 0.55 + 0.006), false)
			var visor := BoxMesh.new()
			visor.size = Vector3(w * 0.72, 0.024, 0.22)
			var z: float = -1.0 if id == "cap_back" else 1.0
			var vi := _add(root, visor, _mat(col.darkened(0.25)), Vector3(0, hat_y - 0.05, z * (w * 0.5 + 0.07)))
			vi.rotation.x = 0.12 * z
			var button := SphereMesh.new()
			button.radius = 0.025
			button.height = 0.05
			_add(root, button, _mat(col.darkened(0.25)), Vector3(0, hat_y - 0.06 + dome.radius * cap_s, 0))
		"beanie":
			var col := Color(0.2, 0.55, 0.85)
			var dome := SphereMesh.new()
			dome.radius = w * 0.56
			dome.height = w * 0.56
			dome.is_hemisphere = true
			dome.radial_segments = 18
			dome.rings = 6
			var d := _add(root, dome, _mat(col), Vector3(0, hat_y - 0.07, 0))
			var bean_s: float = maxf(1.05, (top + 0.015 - (hat_y - 0.07)) / dome.radius)
			d.scale = Vector3(1.0, bean_s, 1.0)
			_add(root, _cyl(w * 0.58, w * 0.58, 0.075, 18), _mat(col.darkened(0.2)), Vector3(0, hat_y - 0.06, 0))
			var pom := SphereMesh.new()
			pom.radius = 0.055
			pom.height = 0.11
			_add(root, pom, _mat(Color(0.97, 0.97, 0.95)), Vector3(0, hat_y - 0.07 + dome.radius * bean_s + 0.02, 0))
		"top_hat":
			var black := _mat(Color(0.1, 0.1, 0.12))
			_add(root, _cyl(w * 0.62, w * 0.62, 0.022, 22), black, Vector3(0, hat_y, 0))
			_add(root, _cyl(w * 0.4, w * 0.38, 0.3, 18), black, Vector3(0, hat_y + 0.16, 0))
			_add(root, _cyl(w * 0.405, w * 0.395, 0.05, 18), _mat(Color(0.75, 0.12, 0.15)), Vector3(0, hat_y + 0.04, 0))
		"cowboy":
			var leather := _mat(Color(0.6, 0.38, 0.2))
			var brim := _add(root, _cyl(w * 0.85, w * 0.85, 0.022, 24), leather, Vector3(0, hat_y, 0))
			brim.scale = Vector3(1.0, 1.0, 0.82)
			_add(root, _cyl(w * 0.36, w * 0.44, 0.16 + lift, 16), leather, Vector3(0, hat_y + 0.09 + lift * 0.5, 0))
			_add(root, _cyl(w * 0.445, w * 0.445, 0.035, 16), _mat(Color(0.2, 0.12, 0.08)), Vector3(0, hat_y + 0.035, 0))
		"crown":
			var gold := _mat(Color(1.0, 0.78, 0.2))
			gold.metallic = 0.6
			gold.roughness = 0.35
			var band := _cyl(w * 0.42, w * 0.42, 0.08, 16)
			band.cap_top = false
			band.cap_bottom = false
			_add(root, band, gold, Vector3(0, hat_y + 0.04, 0))
			for i: int in 6:
				var ang: float = TAU * i / 6.0
				var spike := CylinderMesh.new()
				spike.top_radius = 0.0
				spike.bottom_radius = 0.035
				spike.height = 0.08
				spike.radial_segments = 6
				_add(root, spike, gold, Vector3(cos(ang) * w * 0.4, hat_y + 0.12, sin(ang) * w * 0.4))
			var gem := SphereMesh.new()
			gem.radius = 0.025
			gem.height = 0.05
			_add(root, gem, _glow_mat(Color(0.95, 0.15, 0.25), 1.2), Vector3(0, hat_y + 0.045, w * 0.43), false)
		"headband":
			# Faixa na testa, por fora do cabelo (cada cabeça tem um volume de cabelo)
			var red := _mat(Color(0.88, 0.16, 0.2))
			var y: float = 0.585
			var hb: AABB = ctx.get("box", AABB(Vector3(-HEAD_HALF, HEAD_BASE, -0.172), Vector3(HEAD_HALF * 2, 0.33, 0.34)))
			var hx: float = maxf(-hb.position.x, hb.end.x) + 0.012
			var zf: float = maxf(hb.end.z, FACE_Z) + 0.012
			var zb: float = hb.position.z - 0.012
			var zc: float = (zf + zb) * 0.5
			for s: Array in [[Vector3(0, y, zf), Vector3(hx * 2 + 0.025, 0.05, 0.025)],
					[Vector3(0, y, zb), Vector3(hx * 2 + 0.025, 0.05, 0.025)],
					[Vector3(hx, y, zc), Vector3(0.025, 0.05, zf - zb)],
					[Vector3(-hx, y, zc), Vector3(0.025, 0.05, zf - zb)]]:
				var b := BoxMesh.new()
				b.size = s[1]
				_add(root, b, red, s[0])
			var stripe := BoxMesh.new()
			stripe.size = Vector3(hx * 2 + 0.027, 0.012, 0.027)
			_add(root, stripe, _mat(Color(0.97, 0.97, 0.95)), Vector3(0, y, zf + 0.001), false)
		"horns":
			var horn := _mat(Color(0.75, 0.1, 0.1))
			for sx: float in [-1.0, 1.0]:
				var c := CylinderMesh.new()
				c.top_radius = 0.0
				c.bottom_radius = 0.055
				c.height = 0.2
				c.radial_segments = 8
				var mi := _add(root, c, horn, Vector3(0.15 * sx, skull + 0.02, 0.02))
				mi.rotation = Vector3(0.15, 0, -0.4 * sx)
		"glasses":
			var frame := _mat(Color(0.12, 0.1, 0.1))
			for sx: float in [-1.0, 1.0]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.045
				rim.outer_radius = 0.058
				rim.rings = 18
				rim.ring_segments = 6
				var r := _add(root, rim, frame, Vector3(sx * EYE_X, EYE_Y, FACE_Z + 0.012), false)
				r.rotation.x = PI * 0.5
				var lens := CylinderMesh.new()
				lens.top_radius = 0.046
				lens.bottom_radius = 0.046
				lens.height = 0.004
				lens.radial_segments = 16
				var glass := _glow_mat(Color(0.75, 0.9, 1.0), 0.6)
				glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				glass.albedo_color.a = 0.3
				var l := _add(root, lens, glass, Vector3(sx * EYE_X, EYE_Y, FACE_Z + 0.012), false)
				l.rotation.x = PI * 0.5
				var arm := BoxMesh.new()
				arm.size = Vector3(0.012, 0.012, 0.2)
				_add(root, arm, frame, Vector3(sx * TEMPLE_X, EYE_Y + 0.01, FACE_Z - 0.09), false)
				var hinge := BoxMesh.new()
				var hw: float = TEMPLE_X - EYE_X - 0.05
				hinge.size = Vector3(hw, 0.012, 0.012)
				_add(root, hinge, frame, Vector3(sx * (EYE_X + 0.05 + hw * 0.5), EYE_Y + 0.01, FACE_Z + 0.01), false)
			var bridge := BoxMesh.new()
			bridge.size = Vector3(EYE_X * 2 - 0.1, 0.012, 0.012)
			_add(root, bridge, frame, Vector3(0, EYE_Y + 0.01, FACE_Z + 0.014), false)
		"sunglasses":
			var black := _mat(Color(0.05, 0.05, 0.07))
			black.roughness = 0.15
			black.metallic = 0.3
			for sx: float in [-1.0, 1.0]:
				var lens := BoxMesh.new()
				lens.size = Vector3(0.11, 0.075, 0.018)
				_add(root, lens, black, Vector3(sx * (EYE_X + 0.005), EYE_Y - 0.005, FACE_Z + 0.012))
				var arm := BoxMesh.new()
				arm.size = Vector3(0.014, 0.014, 0.2)
				_add(root, arm, black, Vector3(sx * TEMPLE_X, EYE_Y + 0.015, FACE_Z - 0.09), false)
			var bar := BoxMesh.new()
			bar.size = Vector3(TEMPLE_X * 2 + 0.014, 0.018, 0.018)
			_add(root, bar, black, Vector3(0, EYE_Y + 0.03, FACE_Z + 0.012))
		"mustache":
			# Dois gomos que saem do meio e caem para os lados, da cor do cabelo
			var m := _mat(hair)
			for sx: float in [-1.0, 1.0]:
				var s := CapsuleMesh.new()
				s.radius = 0.016
				s.height = 0.085
				s.radial_segments = 10
				s.rings = 3
				var mi := _add(root, s, m, Vector3(sx * 0.034, MOUTH_Y + 0.027, FACE_Z + 0.01))
				mi.rotation = Vector3(0, 0, sx * (PI * 0.5 - 0.3))
		"beard":
			# Barba em U: queixo e laterais do rosto, deixando a boca à mostra
			var m := _mat(hair)
			var chin := BoxMesh.new()
			chin.size = Vector3(0.3, 0.06, 0.04)
			_add(root, chin, m, Vector3(0, HEAD_BASE + 0.035, FACE_Z + 0.004))
			var tuft := BoxMesh.new()
			tuft.size = Vector3(0.16, 0.045, 0.05)
			_add(root, tuft, m, Vector3(0, HEAD_BASE - 0.005, FACE_Z - 0.012))
			for sx: float in [-1.0, 1.0]:
				var cheek := BoxMesh.new()
				cheek.size = Vector3(0.06, 0.1, 0.04)
				_add(root, cheek, m, Vector3(sx * 0.17, HEAD_BASE + 0.07, FACE_Z + 0.004))
				var side := BoxMesh.new()
				side.size = Vector3(0.02, 0.12, 0.12)
				_add(root, side, m, Vector3(sx * (HEAD_HALF + 0.004), HEAD_BASE + 0.07, FACE_Z - 0.07))
		"bow_tie":
			var red := _mat(Color(0.78, 0.1, 0.16))
			for sx: float in [-1.0, 1.0]:
				var wing := CylinderMesh.new()
				wing.top_radius = 0.012
				wing.bottom_radius = 0.045
				wing.height = 0.07
				wing.radial_segments = 4
				var mi := _add(root, wing, red, Vector3(sx * 0.04, 0.315, CHEST_Z + 0.022))
				mi.rotation.z = PI * 0.5 * sx
			var knot := BoxMesh.new()
			knot.size = Vector3(0.03, 0.035, 0.03)
			_add(root, knot, red, Vector3(0, 0.315, CHEST_Z + 0.025))
		"chain":
			var gold := _mat(Color(1.0, 0.8, 0.25))
			gold.metallic = 0.7
			gold.roughness = 0.3
			for sx: float in [-1.0, 1.0]:
				var link := CylinderMesh.new()
				link.top_radius = 0.009
				link.bottom_radius = 0.009
				link.height = 0.11
				link.radial_segments = 6
				var mi := _add(root, link, gold, Vector3(sx * 0.045, 0.29, CHEST_Z + 0.008), false)
				mi.rotation.z = 0.75 * sx
			var coin := CylinderMesh.new()
			coin.top_radius = 0.035
			coin.bottom_radius = 0.035
			coin.height = 0.012
			coin.radial_segments = 14
			var c := _add(root, coin, gold, Vector3(0, 0.245, CHEST_Z + 0.012))
			c.rotation.x = PI * 0.5
		"scarf":
			var wool := _mat(Color(0.9, 0.3, 0.2))
			var ring := BoxMesh.new()
			ring.size = Vector3(0.3, 0.06, 0.29)
			_add(root, ring, wool, Vector3(0, 0.33, -0.03))
			var tail := BoxMesh.new()
			tail.size = Vector3(0.07, 0.16, 0.025)
			var t := _add(root, tail, wool, Vector3(0.07, 0.25, CHEST_Z + 0.02))
			t.rotation.z = 0.12
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.072, 0.025, 0.027)
			var st := _add(root, stripe, _mat(Color(0.98, 0.9, 0.55)), Vector3(0.062, 0.2, CHEST_Z + 0.021), false)
			st.rotation.z = 0.12
		"towel":
			# Pano no ombro esquerdo (o direito fica livre para o taco): passa por cima e cai
			# na frente e atrás, branco com listras azuis
			var white := _mat(Color(0.97, 0.97, 0.95))
			var blue := _mat(Color(0.2, 0.45, 0.85))
			var x: float = 0.105
			var top_piece := BoxMesh.new()
			top_piece.size = Vector3(0.15, 0.035, 0.32)
			_add(root, top_piece, white, Vector3(x, 0.357, -0.03))
			for z: float in [CHEST_Z + 0.02, -0.163 - 0.02]:
				var flap := BoxMesh.new()
				flap.size = Vector3(0.15, 0.25, 0.03)
				_add(root, flap, white, Vector3(x, 0.245, z))
				for sy: float in [0.165, 0.2]:
					var s := BoxMesh.new()
					s.size = Vector3(0.152, 0.02, 0.032)
					_add(root, s, blue, Vector3(x, sy, z), false)
		"pen_ear":
			# Caneta atrás da orelha direita (lado -X), deitada no cabelo, tampa azul
			var body := _mat(Color(0.95, 0.95, 0.92))
			var cap := _mat(Color(0.15, 0.3, 0.85))
			var pen := Node3D.new()
			root.add_child(pen)
			pen.position = Vector3(-(HEAD_HALF + 0.012), EYE_Y + 0.03, -0.03)
			pen.rotation = Vector3(0.0, 0.0, 0.0)
			pen.rotation = Vector3(PI * 0.5 - 0.35, 0.0, 0.0) # ponta para a frente e para baixo
			_add(pen, _cyl(0.011, 0.011, 0.13, 8), body, Vector3.ZERO)
			_add(pen, _cyl(0.0125, 0.0125, 0.04, 8), cap, Vector3(0, -0.05, 0))
			var clip := BoxMesh.new()
			clip.size = Vector3(0.006, 0.035, 0.008)
			_add(pen, clip, cap, Vector3(0.012, -0.045, 0), false)
			_add(pen, _cyl(0.002, 0.009, 0.02, 8), _mat(Color(0.25, 0.25, 0.28)), Vector3(0, 0.075, 0), false)
		"glasses_cord":
			# Óculos pendurados no peito por um cordão em volta do pescoço
			var cord := _mat(Color(0.75, 0.2, 0.35))
			var frame := _mat(Color(0.55, 0.3, 0.15))
			for sx: float in [-1.0, 1.0]:
				var c := BoxMesh.new()
				c.size = Vector3(0.008, 0.09, 0.008)
				var ci := _add(root, c, cord, Vector3(sx * 0.075, 0.31, CHEST_Z + 0.006), false)
				ci.rotation.z = sx * 0.6
				var back := BoxMesh.new()
				back.size = Vector3(0.008, 0.008, 0.26)
				_add(root, back, cord, Vector3(sx * 0.1, 0.342, -0.03), false)
			var g := Node3D.new()
			root.add_child(g)
			g.position = Vector3(0, 0.275, CHEST_Z + 0.014)
			g.rotation.z = 0.12
			for sx: float in [-1.0, 1.0]:
				var rim := TorusMesh.new()
				rim.inner_radius = 0.03
				rim.outer_radius = 0.04
				rim.rings = 14
				rim.ring_segments = 6
				var r := _add(g, rim, frame, Vector3(sx * 0.042, 0, 0), false)
				r.rotation.x = PI * 0.5
				var lens := _glow_mat(Color(0.8, 0.92, 1.0), 0.7)
				lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				lens.albedo_color.a = 0.35
				var l := _add(g, _cyl(0.031, 0.031, 0.003, 14), lens, Vector3(sx * 0.042, 0, 0), false)
				l.rotation.x = PI * 0.5
			var bridge := BoxMesh.new()
			bridge.size = Vector3(0.025, 0.008, 0.008)
			_add(g, bridge, frame, Vector3(0, 0.012, 0), false)
		"apron":
			# Avental de garçom: peitilho, saia até a coxa, alça no pescoço e manchas
			var cloth := _mat(Color(0.95, 0.93, 0.86))
			var bib := BoxMesh.new()
			bib.size = Vector3(0.17, 0.12, 0.014)
			_add(root, bib, cloth, Vector3(0, 0.275, CHEST_Z + 0.008))
			var skirt := BoxMesh.new()
			skirt.size = Vector3(0.28, 0.13, 0.014)
			_add(root, skirt, cloth, Vector3(0, 0.15, CHEST_Z + 0.032))
			var waist := BoxMesh.new()
			waist.size = Vector3(0.315, 0.022, 0.27)
			_add(root, waist, cloth, Vector3(0, 0.205, -0.03))
			for sx: float in [-1.0, 1.0]:
				var strap := BoxMesh.new()
				strap.size = Vector3(0.022, 0.02, 0.27)
				_add(root, strap, cloth, Vector3(sx * 0.085, 0.346, -0.03))
			# Laço da cintura na frente (tapa a fivela do cinto)
			var tie := BoxMesh.new()
			tie.size = Vector3(0.29, 0.03, 0.02)
			_add(root, tie, cloth, Vector3(0, 0.212, CHEST_Z + 0.045))
			var pocket := BoxMesh.new()
			pocket.size = Vector3(0.13, 0.06, 0.006)
			_add(root, pocket, _mat(Color(0.86, 0.83, 0.75)), Vector3(0, 0.13, CHEST_Z + 0.041), false)
			# Manchas de café, molho e gordura (discos achatados)
			for s: Array in [[Vector3(0.045, 0.29, 0.0), 0.018, Color(0.62, 0.45, 0.3)], [Vector3(-0.085, 0.17, 0.024), 0.022, Color(0.72, 0.38, 0.28)],
					[Vector3(0.1, 0.105, 0.024), 0.013, Color(0.66, 0.52, 0.36)]]:
				var d := _add(root, _cyl(s[1], s[1] * 0.8, 0.003, 10), _mat(s[2]), s[0] + Vector3(0, 0, CHEST_Z + 0.016), false)
				d.rotation.x = PI * 0.5
				d.scale = Vector3(1.0, 1.0, 0.7)
		"guarana":
			# Copo americano de guaraná na mão esquerda (some na hora da tacada)
			var glass := StandardMaterial3D.new()
			glass.albedo_color = Color(0.85, 0.95, 1.0, 0.45)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.roughness = 0.1
			var soda := _mat(Color(0.86, 0.44, 0.1))
			var hand := SHOULDER_L + Vector3(HAND_LEN, 0, 0)
			var cup := Node3D.new()
			root.add_child(cup)
			cup.position = hand + Vector3(0.04, 0.0, 0.12)
			cup.set_meta("upright", true) # ChibiCharacter deixa o copo em pé a cada quadro
			cup.scale = Vector3.ONE * 1.3
			_add(cup, _cyl(0.052, 0.042, 0.14, 8), glass, Vector3.ZERO, true)
			_add(cup, _cyl(0.046, 0.038, 0.11, 8), soda, Vector3(0, -0.01, 0), false)
			_add(cup, _cyl(0.047, 0.047, 0.014, 8), _mat(Color(1.0, 0.93, 0.75)), Vector3(0, 0.05, 0), false)
			for b: Vector3 in [Vector3(0.02, -0.02, 0.03), Vector3(-0.015, 0.01, 0.035), Vector3(0.005, 0.025, 0.04)]:
				_add(cup, _cyl(0.006, 0.006, 0.004, 6), _mat(Color(1.0, 0.85, 0.5)), b, false).rotation.x = PI * 0.5
		"phone", "notebook", "chalk", "umbrella":
			# Coisas na mão esquerda, sempre em pé (somem na hora da tacada)
			var held := Node3D.new()
			root.add_child(held)
			held.position = SHOULDER_L + Vector3(HAND_LEN + 0.04, 0.0, 0.12)
			held.set_meta("upright", true)
			match id:
				"phone":
					# Celular de influencer: capinha rosa e tela acesa virada para fora
					var case := BoxMesh.new()
					case.size = Vector3(0.085, 0.16, 0.016)
					_add(held, case, _mat(Color(1.0, 0.45, 0.7)), Vector3(0, 0.03, 0))
					var screen := BoxMesh.new()
					screen.size = Vector3(0.07, 0.14, 0.004)
					_add(held, screen, _glow_mat(Color(0.45, 0.85, 1.0), 1.3), Vector3(0, 0.03, 0.009), false)
					var cam := CylinderMesh.new()
					cam.top_radius = 0.01
					cam.bottom_radius = 0.01
					cam.height = 0.006
					var c := _add(held, cam, _mat(Color(0.1, 0.1, 0.12)), Vector3(0.02, 0.09, -0.01), false)
					c.rotation.x = PI * 0.5
				"notebook":
					# Caderno de anotações: capa azul-escura, folhas brancas e elástico
					var cover := BoxMesh.new()
					cover.size = Vector3(0.12, 0.16, 0.03)
					_add(held, cover, _mat(Color(0.12, 0.2, 0.45)), Vector3(0, 0.02, 0))
					var pages := BoxMesh.new()
					pages.size = Vector3(0.112, 0.15, 0.022)
					_add(held, pages, _mat(Color(0.97, 0.96, 0.9)), Vector3(0.006, 0.02, 0), false)
					var band := BoxMesh.new()
					band.size = Vector3(0.012, 0.162, 0.032)
					_add(held, band, _mat(Color(0.9, 0.25, 0.2)), Vector3(0.035, 0.02, 0), false)
					var pen := _add(held, _cyl(0.007, 0.007, 0.17, 6), _mat(Color(0.95, 0.8, 0.2)), Vector3(-0.07, 0.03, 0.01), false)
					pen.rotation.z = 0.1
				"umbrella":
					# Guarda-chuva transparente do Ryuji (óculos escuros até na chuva)
					var shaft := _add(held, _cyl(0.007, 0.007, 0.42, 6), _mat(Color(0.12, 0.12, 0.16)), Vector3(0, 0.13, 0), false)
					var hook := TorusMesh.new()
					hook.inner_radius = 0.02
					hook.outer_radius = 0.03
					hook.rings = 10
					hook.ring_segments = 4
					var hk := _add(held, hook, _mat(Color(0.12, 0.12, 0.15)), Vector3(0.025, -0.08, 0), false)
					hk.rotation.x = PI * 0.5
					var canopy := _cyl(0.005, 0.2, 0.09, 12)
					var glass := StandardMaterial3D.new()
					glass.albedo_color = Color(0.75, 0.88, 1.0, 0.5)
					glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					glass.roughness = 0.2
					_add(held, canopy, glass, Vector3(0, 0.3, 0), false)
					var rim := TorusMesh.new()
					rim.inner_radius = 0.195
					rim.outer_radius = 0.205
					rim.rings = 16
					rim.ring_segments = 3
					rim.inner_radius = 0.19
					rim.outer_radius = 0.208
					_add(held, rim, _mat(Color(0.12, 0.12, 0.16)), Vector3(0, 0.255, 0), false)
					for i: int in 6:
						var a: float = TAU * i / 6.0
						var rib := _add(held, _cyl(0.004, 0.004, 0.21, 4), _mat(Color(0.12, 0.12, 0.16)), Vector3(cos(a) * 0.1, 0.3, sin(a) * 0.1), false)
						rib.rotation = Vector3(0.0, -a, 0.0)
						rib.rotate_object_local(Vector3.FORWARD, -(PI * 0.5 - 0.42))

				"chalk":
					# Giz azul de sinuca (o apelido do Tony)
					var cube := BoxMesh.new()
					cube.size = Vector3(0.06, 0.06, 0.06)
					_add(held, cube, _mat(Color(0.25, 0.5, 0.95)), Vector3.ZERO)
					var top_face := BoxMesh.new()
					top_face.size = Vector3(0.045, 0.004, 0.045)
					_add(held, top_face, _mat(Color(0.55, 0.75, 1.0)), Vector3(0, 0.031, 0), false)
		"headset":
			# Fone gamer no pescoço: arco atrás da nuca e as conchas no peito, com luz neon
			var black := _mat(Color(0.12, 0.12, 0.15))
			var neon := _glow_mat(Color(0.2, 1.0, 0.9), 1.6)
			var arc := TorusMesh.new()
			arc.inner_radius = 0.13
			arc.outer_radius = 0.155
			arc.rings = 20
			arc.ring_segments = 6
			_add(root, arc, black, Vector3(0, 0.35, -0.03))
			for sx: float in [-1.0, 1.0]:
				var cupm := _add(root, _cyl(0.055, 0.055, 0.045, 14), black, Vector3(sx * 0.115, 0.33, CHEST_Z - 0.005))
				cupm.rotation = Vector3(PI * 0.5 - 0.5, 0, 0)
				var ring := TorusMesh.new()
				ring.inner_radius = 0.035
				ring.outer_radius = 0.045
				ring.rings = 14
				ring.ring_segments = 4
				var r := _add(root, ring, neon, Vector3(sx * 0.115, 0.34, CHEST_Z + 0.017), false)
				r.rotation = Vector3(PI * 0.5 - 0.5, 0, 0)
			var mic := _add(root, _cyl(0.007, 0.007, 0.12, 6), black, Vector3(-0.085, 0.3, CHEST_Z + 0.04), false)
			mic.rotation = Vector3(0.3, 0, 0.9)
			_add(root, _cyl(0.016, 0.016, 0.02, 8), neon, Vector3(-0.035, 0.27, CHEST_Z + 0.05), false)
		"jacket":
			# Jaqueta de couro aberta: gola larga, lapelas, zíper e a camiseta branca no meio
			var leather := _mat(Color(0.22, 0.13, 0.08))
			leather.roughness = 0.35
			leather.metallic = 0.15
			var tee := BoxMesh.new()
			tee.size = Vector3(0.1, 0.16, 0.01)
			_add(root, tee, _mat(Color(0.95, 0.95, 0.92)), Vector3(0, 0.26, CHEST_Z + 0.003), false)
			for sx: float in [-1.0, 1.0]:
				var lapel := BoxMesh.new()
				lapel.size = Vector3(0.06, 0.13, 0.02)
				var l := _add(root, lapel, leather, Vector3(sx * 0.075, 0.285, CHEST_Z + 0.01))
				l.rotation.z = sx * 0.35
				var zip := BoxMesh.new()
				zip.size = Vector3(0.008, 0.16, 0.012)
				_add(root, zip, _mat(Color(0.8, 0.8, 0.82)), Vector3(sx * 0.054, 0.255, CHEST_Z + 0.008), false)
			# Gola em pé atrás da nuca
			var collar := BoxMesh.new()
			collar.size = Vector3(0.24, 0.07, 0.03)
			var co := _add(root, collar, leather, Vector3(0, 0.37, -0.15))
			co.rotation.x = -0.25
			for sx: float in [-1.0, 1.0]:
				var side := BoxMesh.new()
				side.size = Vector3(0.03, 0.06, 0.2)
				_add(root, side, leather, Vector3(sx * 0.12, 0.365, -0.05))
		"jersey_r", "jersey_m":
			# Uniforme da dupla campeã: ombros azuis, faixa vermelha e a letra no peito.
			# O Rex (capitão) tem a braçadeira amarela com C no braço esquerdo.
			var blue := _mat(Color(0.12, 0.25, 0.7))
			var red := _mat(Color(0.85, 0.15, 0.2))
			for sx: float in [-1.0, 1.0]:
				var yoke := BoxMesh.new()
				yoke.size = Vector3(0.1, 0.03, 0.29)
				_add(root, yoke, blue, Vector3(sx * 0.1, 0.338, -0.03))
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.31, 0.035, 0.29)
			_add(root, stripe, red, Vector3(0, 0.225, -0.03))
			var patch := _add(root, _cyl(0.045, 0.045, 0.008, 16), blue, Vector3(0.06, 0.29, CHEST_Z + 0.006), false)
			patch.rotation.x = PI * 0.5
			var letter := Label3D.new()
			letter.text = "R" if id == "jersey_r" else "M"
			letter.font = UiKit.font(800)
			letter.font_size = 64
			letter.pixel_size = 0.0011
			letter.outline_size = 0
			letter.modulate = Color(1, 0.95, 0.4)
			letter.position = Vector3(0.06, 0.29, CHEST_Z + 0.012)
			root.add_child(letter)
			var back := Label3D.new()
			back.text = "1" if id == "jersey_r" else "2"
			back.font = UiKit.font(800)
			back.font_size = 96
			back.pixel_size = 0.0014
			back.outline_size = 12
			back.outline_modulate = Color(0.12, 0.25, 0.7)
			back.position = Vector3(0, 0.28, -0.163 - 0.012)
			back.rotation.y = PI
			root.add_child(back)
			if id == "jersey_r":
				var band := Node3D.new()
				root.add_child(band)
				band.position = SHOULDER_L + Vector3(0.09, 0, 0)
				var ring := _add(band, _cyl(0.072, 0.072, 0.04, 12), _mat(Color(1.0, 0.82, 0.15)), Vector3.ZERO)
				ring.rotation.z = PI * 0.5
				var cl := Label3D.new()
				cl.text = "C"
				cl.font = UiKit.font(800)
				cl.font_size = 48
				cl.pixel_size = 0.0011
				cl.modulate = Color(0.12, 0.25, 0.7)
				cl.outline_size = 0
				cl.position = Vector3(0, 0, 0.074)
				band.add_child(cl)
		"hachimaki":
			# Faixa do Kenji: vermelha, torta na testa e com as pontas soltas atrás (como nos desenhos)
			var cloth := _mat(Color(0.86, 0.12, 0.14))
			var band := Node3D.new()
			root.add_child(band)
			band.position = Vector3(0, 0.565, 0)
			band.rotation.z = 0.08
			var hb: AABB = ctx.get("box", AABB(Vector3(-HEAD_HALF, HEAD_BASE, -0.172), Vector3(HEAD_HALF * 2, 0.33, 0.34)))
			var hx: float = maxf(-hb.position.x, hb.end.x) + 0.012
			var zf: float = maxf(hb.end.z, FACE_Z) + 0.012
			var zb: float = hb.position.z - 0.012
			var zc: float = (zf + zb) * 0.5
			for s: Array in [[Vector3(0, 0, zf), Vector3(hx * 2 + 0.025, 0.055, 0.025)],
					[Vector3(0, 0, zb), Vector3(hx * 2 + 0.025, 0.055, 0.025)],
					[Vector3(hx, 0, zc), Vector3(0.025, 0.055, zf - zb)],
					[Vector3(-hx, 0, zc), Vector3(0.025, 0.055, zf - zb)]]:
				var b := BoxMesh.new()
				b.size = s[1]
				_add(band, b, cloth, s[0])
			for i: int in 2:
				var tail := BoxMesh.new()
				tail.size = Vector3(0.04, 0.18, 0.012)
				var t := _add(band, tail, cloth, Vector3(0.03 - i * 0.05, -0.06, zb - 0.02))
				t.rotation = Vector3(0.5, 0.0, 0.25 - i * 0.55)
		"topknot":
			# Coque do Mestre Kurosawa: bola de cabelo no alto da cabeça, amarra escura e um grampo dourado
			var hair_m := _mat(hair)
			var bun := SphereMesh.new()
			bun.radius = 0.055
			bun.height = 0.1
			bun.radial_segments = 12
			bun.rings = 6
			_add(root, bun, hair_m, Vector3(0, top + 0.06, -0.04))
			_add(root, _cyl(0.04, 0.04, 0.022, 12), _mat(Color(0.12, 0.1, 0.1)), Vector3(0, top + 0.012, -0.04), false)
			var pin := _add(root, _cyl(0.005, 0.005, 0.16, 6), _mat(Color(0.95, 0.75, 0.3)), Vector3(0, top + 0.07, -0.04), false)
			pin.rotation.z = PI * 0.5 - 0.25
		"gi":
			# Quimono de treino do Kenji: gola cruzada escura e a faixa preta amarrada torta
			var trim := _mat(Color(0.12, 0.12, 0.16))
			for sx: float in [-1.0, 1.0]:
				var lapel := BoxMesh.new()
				lapel.size = Vector3(0.03, 0.17, 0.012)
				var l := _add(root, lapel, trim, Vector3(sx * 0.035, 0.29, CHEST_Z + 0.006))
				l.rotation.z = -sx * 0.55
			var belt := BoxMesh.new()
			belt.size = Vector3(0.32, 0.06, 0.3)
			var b := _add(root, belt, trim, Vector3(0, 0.2, -0.03))
			b.rotation.z = 0.08
			for i: int in 2:
				var end := BoxMesh.new()
				end.size = Vector3(0.028, 0.09, 0.012)
				var e := _add(root, end, trim, Vector3(0.07 + i * 0.03, 0.17, CHEST_Z + 0.012))
				e.rotation.z = 0.3 + i * 0.35
		"thin_blade":
			# A lâmina fina na bainha, nas costas em diagonal, com o cabo sobre o ombro direito
			var saya := _mat(Color(0.12, 0.08, 0.1))
			saya.roughness = 0.3
			var sword := Node3D.new()
			root.add_child(sword)
			sword.position = Vector3(0.0, 0.27, -0.19)
			sword.rotation = Vector3(0.0, 0.0, 0.75)
			_add(sword, _cyl(0.011, 0.011, 0.32, 8), saya, Vector3(0, -0.06, 0))
			_add(sword, _cyl(0.026, 0.026, 0.008, 12), _mat(Color(0.85, 0.68, 0.3)), Vector3(0, 0.105, 0))
			_add(sword, _cyl(0.012, 0.012, 0.09, 8), _mat(Color(0.85, 0.15, 0.2)), Vector3(0, 0.155, 0))
		"crow_cape":
			# Capa escura da Aoi: penas em camadas nos ombros, gola alta e o manto até as pernas
			var dark := _mat(Color(0.08, 0.07, 0.12))
			var sheen := _mat(Color(0.18, 0.15, 0.32))
			sheen.roughness = 0.35
			var back := BoxMesh.new()
			back.size = Vector3(0.4, 0.3, 0.02)
			var bk := _add(root, back, dark, Vector3(0, 0.215, -0.195))
			bk.rotation.x = 0.22
			for i: int in 6:
				var tip := BoxMesh.new()
				tip.size = Vector3(0.06, 0.09, 0.018)
				var tp := _add(root, tip, sheen if i % 2 == 0 else dark, Vector3(-0.17 + i * 0.068, 0.06, -0.225))
				tp.rotation = Vector3(0.22, 0.0, 0.785)
			for sx: float in [-1.0, 1.0]:
				var side := BoxMesh.new()
				side.size = Vector3(0.02, 0.26, 0.16)
				var sd := _add(root, side, dark, Vector3(sx * 0.2, 0.22, -0.11))
				sd.rotation.z = sx * 0.12
			var collar := BoxMesh.new()
			collar.size = Vector3(0.3, 0.08, 0.025)
			var co := _add(root, collar, dark, Vector3(0, 0.38, -0.15))
			co.rotation.x = -0.3
			for row: int in 2:
				for i: int in 5:
					var f := BoxMesh.new()
					f.size = Vector3(0.075, 0.025, 0.1)
					var x: float = -0.16 + i * 0.08
					var m: StandardMaterial3D = sheen if (i + row) % 2 == 0 else dark
					var fe := _add(root, f, m, Vector3(x, 0.355 - row * 0.035, -0.06 - row * 0.03))
					fe.rotation = Vector3(0.25, 0.0, -x * 2.2)
			# Frente toda escura por baixo da capa
			var vest := BoxMesh.new()
			vest.size = Vector3(0.2, 0.17, 0.01)
			_add(root, vest, dark, Vector3(0, 0.255, CHEST_Z + 0.004), false)
			# Gola de penas que se vê de frente, em volta do pescoço e caindo no peito
			for i: int in 7:
				var a: float = lerpf(-1.2, 1.2, i / 6.0)
				var f := BoxMesh.new()
				f.size = Vector3(0.05, 0.07, 0.018)
				var fe := _add(root, f, sheen if i % 2 == 0 else dark, Vector3(sin(a) * 0.15, 0.3, cos(a) * 0.125 - 0.005))
				fe.rotation = Vector3(-0.7, a, 0.0)
			var clasp := _add(root, _cyl(0.02, 0.02, 0.008, 10), _mat(Color(0.75, 0.75, 0.8)), Vector3(0, 0.33, CHEST_Z + 0.01), false)
			clasp.rotation.x = PI * 0.5
		"haori":
			# Casaco roxo comprido do Ryuji, aberto sobre a camiseta cinza, com a onda nas costas
			var band := _mat(Color(0.1, 0.1, 0.13))
			var tee := BoxMesh.new()
			tee.size = Vector3(0.1, 0.17, 0.01)
			_add(root, tee, _mat(Color(0.42, 0.43, 0.45)), Vector3(0, 0.265, CHEST_Z + 0.003), false)
			for sx: float in [-1.0, 1.0]:
				var lapel := BoxMesh.new()
				lapel.size = Vector3(0.04, 0.19, 0.016)
				var lp := _add(root, lapel, _mat(Color(0.38, 0.2, 0.62)), Vector3(sx * 0.068, 0.265, CHEST_Z + 0.008))
				lp.rotation.z = sx * 0.12
			var belt := BoxMesh.new()
			belt.size = Vector3(0.32, 0.06, 0.3)
			_add(root, belt, band, Vector3(0, 0.2, -0.03))
			var crest := _add(root, _cyl(0.055, 0.055, 0.008, 18), _mat(Color(0.97, 0.97, 0.95)), Vector3(0, 0.29, -0.17), false)
			crest.rotation.x = PI * 0.5
			for i: int in 3:
				var wave := TorusMesh.new()
				wave.inner_radius = 0.012 + i * 0.012
				wave.outer_radius = 0.018 + i * 0.012
				wave.rings = 16
				wave.ring_segments = 4
				var wv := _add(root, wave, band, Vector3(0, 0.275, -0.177), false)
				wv.rotation.x = PI * 0.5
		"kamishimo":
			# Traje do Mestre Kurosawa: quimono preto com a gola e as barras douradas, desenhos
			# dourados no peito e nas costas e a faixa larga na cintura
			var black := _mat(Color(0.08, 0.08, 0.09))
			var gold := _mat(Color(0.85, 0.66, 0.28))
			gold.metallic = 0.4
			gold.roughness = 0.4
			for sx: float in [-1.0, 1.0]:
				var lapel := BoxMesh.new()
				lapel.size = Vector3(0.035, 0.18, 0.014)
				var l := _add(root, lapel, gold, Vector3(sx * 0.035, 0.285, CHEST_Z + 0.007), false)
				l.rotation.z = -sx * 0.5
				for i: int in 2:
					var swirl := TorusMesh.new()
					swirl.inner_radius = 0.014
					swirl.outer_radius = 0.02
					swirl.rings = 12
					swirl.ring_segments = 4
					var sw := _add(root, swirl, gold, Vector3(sx * (0.1 + i * 0.02), 0.31 - i * 0.06, CHEST_Z + 0.006), false)
					sw.rotation.x = PI * 0.5
			var under := BoxMesh.new()
			under.size = Vector3(0.05, 0.1, 0.008)
			_add(root, under, _mat(Color(0.92, 0.9, 0.86)), Vector3(0, 0.31, CHEST_Z + 0.002), false)
			var obi := BoxMesh.new()
			obi.size = Vector3(0.32, 0.07, 0.3)
			_add(root, obi, _mat(Color(0.25, 0.24, 0.22)), Vector3(0, 0.2, -0.03))
			var knot := BoxMesh.new()
			knot.size = Vector3(0.06, 0.045, 0.02)
			_add(root, knot, _mat(Color(0.25, 0.24, 0.22)), Vector3(0.02, 0.2, CHEST_Z + 0.02))
			var back_mon := _add(root, _cyl(0.06, 0.06, 0.008, 18), gold, Vector3(0, 0.29, -0.172), false)
			back_mon.rotation.x = PI * 0.5
			var inner := _add(root, _cyl(0.042, 0.042, 0.009, 18), black, Vector3(0, 0.29, -0.175), false)
			inner.rotation.x = PI * 0.5
		"denim_jacket":
			# Jaqueta jeans do Kenji, aberta sobre a camiseta branca, com gola e botões
			var denim := _mat(Color(0.28, 0.42, 0.65))
			var tee := BoxMesh.new()
			tee.size = Vector3(0.1, 0.17, 0.01)
			_add(root, tee, _mat(Color(0.96, 0.96, 0.94)), Vector3(0, 0.265, CHEST_Z + 0.003), false)
			for sx: float in [-1.0, 1.0]:
				var lapel := BoxMesh.new()
				lapel.size = Vector3(0.06, 0.12, 0.02)
				var l := _add(root, lapel, denim, Vector3(sx * 0.075, 0.29, CHEST_Z + 0.01))
				l.rotation.z = sx * 0.35
				var pocket := BoxMesh.new()
				pocket.size = Vector3(0.05, 0.035, 0.008)
				_add(root, pocket, _mat(Color(0.22, 0.34, 0.55)), Vector3(sx * 0.09, 0.25, CHEST_Z + 0.006), false)
				var button := _add(root, _cyl(0.007, 0.007, 0.006, 8), _mat(Color(0.85, 0.7, 0.35)), Vector3(sx * 0.09, 0.262, CHEST_Z + 0.012), false)
				button.rotation.x = PI * 0.5
			var collar := BoxMesh.new()
			collar.size = Vector3(0.24, 0.06, 0.03)
			var co := _add(root, collar, denim, Vector3(0, 0.37, -0.15))
			co.rotation.x = -0.25
			var hem := BoxMesh.new()
			hem.size = Vector3(0.32, 0.03, 0.3)
			_add(root, hem, _mat(Color(0.22, 0.34, 0.55)), Vector3(0, 0.205, -0.03))
		"round_shades":
			# Óculos escuros redondos do Ryuji, de aro fino
			var black := _mat(Color(0.05, 0.05, 0.07))
			black.roughness = 0.12
			black.metallic = 0.3
			var frame := _mat(Color(0.2, 0.2, 0.22))
			for sx: float in [-1.0, 1.0]:
				var lens := _add(root, _cyl(0.048, 0.048, 0.012, 18), black, Vector3(sx * EYE_X, EYE_Y, FACE_Z + 0.012))
				lens.rotation.x = PI * 0.5
				var arm := BoxMesh.new()
				arm.size = Vector3(0.01, 0.01, 0.2)
				_add(root, arm, frame, Vector3(sx * TEMPLE_X, EYE_Y + 0.01, FACE_Z - 0.09), false)
				var hinge := BoxMesh.new()
				var hw: float = TEMPLE_X - EYE_X - 0.045
				hinge.size = Vector3(hw, 0.01, 0.01)
				_add(root, hinge, frame, Vector3(sx * (EYE_X + 0.045 + hw * 0.5), EYE_Y + 0.01, FACE_Z + 0.01), false)
			var bridge := BoxMesh.new()
			bridge.size = Vector3(EYE_X * 2 - 0.09, 0.01, 0.01)
			_add(root, bridge, frame, Vector3(0, EYE_Y + 0.012, FACE_Z + 0.014), false)
		"belly":
			# Barriga do Seu Zé: um volume redondo na parte de baixo do tronco, da cor da camisa
			var s := SphereMesh.new()
			s.radius = 0.15
			s.height = 0.3
			s.radial_segments = 18
			s.rings = 10
			var mi := _add(root, s, _mat(shirt), Vector3(0, 0.222, CHEST_Z - 0.04))
			mi.scale = Vector3(1.04, 0.6, 0.55)
			var navel := SphereMesh.new()
			navel.radius = 0.012
			navel.height = 0.024
			_add(root, navel, _mat(shirt.darkened(0.45)), Vector3(0, 0.215, CHEST_Z + 0.04), false)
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
		m.next_pass = _outline_material()
	mi.material_override = m
	mi.position = pos
	root.add_child(mi)
	return mi


static func _outline_material() -> ShaderMaterial:
	var o := ShaderMaterial.new()
	o.shader = preload("res://game/shaders/outline.gdshader")
	o.set_shader_parameter("color", ChibiCharacter.OUTLINE_COLOR)
	o.set_shader_parameter("grow", 0.0045)
	return o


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


## Chapéus que cobrem a cabeça: com eles, o cabelo acima do crânio (topete, coque, quepe) é
## achatado para dentro do chapéu, em vez de o chapéu ficar voando em cima (pedido do dono).
const COVERING_HATS: Array[String] = ["straw_hat", "cap", "cap_back", "beanie", "top_hat", "cowboy"]
const HAT_SQUASH: float = 0.2 # quanto sobra do cabelo acima do crânio
static var _squashed: Dictionary = {} # malha da cabeça -> a mesma achatada


static func _squash_hair(mi: MeshInstance3D) -> void:
	var src: Mesh = mi.mesh
	if src == null or src.get_aabb().end.y <= SKULL_TOP + 0.005:
		return
	var done: Mesh = _squashed.get(src)
	if done == null:
		var out := ArrayMesh.new()
		for s: int in src.get_surface_count():
			var arrays: Array = src.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in verts.size():
				if verts[i].y > SKULL_TOP:
					verts[i].y = SKULL_TOP + (verts[i].y - SKULL_TOP) * HAT_SQUASH
				# A aba do quepe e as pontas da franja que saem da testa entram embaixo da aba
				if verts[i].y > SKULL_TOP - 0.07 and verts[i].z > FACE_Z + 0.01:
					verts[i].z = FACE_Z + 0.01
			arrays[Mesh.ARRAY_VERTEX] = verts
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, src.surface_get_format(s) & ~Mesh.ARRAY_FORMAT_VERTEX & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			out.surface_set_material(s, src.surface_get_material(s))
		done = out
		_squashed[src] = done
	var overrides: Array[Material] = []
	for s: int in mi.get_surface_override_material_count():
		overrides.append(mi.get_surface_override_material(s))
	mi.mesh = done
	for s: int in overrides.size():
		mi.set_surface_override_material(s, overrides[s])


static func _reapply_outline(mi: MeshInstance3D) -> void:
	var base: Material = mi.mesh.surface_get_material(0)
	if base == null:
		return
	var m: Material = base.duplicate()
	m.next_pass = _outline_material()
	mi.set_surface_override_material(0, m)


## Gira devagar (disco e anéis do Vazio).
class _Spin extends MeshInstance3D:
	func _process(delta: float) -> void:
		rotate_object_local(Vector3.UP, delta * 1.4)

# --- roupa do jogador (o que fica salvo no perfil e vai pelo online) ---------

## Peças que o jogador escolhe, por lugar. "" = nada.
const OUTFIT_SLOTS: Dictionary = {
	"hat": ["", "straw_hat", "cap", "cap_back", "beanie", "top_hat", "cowboy", "crown", "headband", "horns", "hachimaki", "topknot"],
	"face": ["", "glasses", "sunglasses", "mustache", "beard", "pen_ear", "round_shades"],
	"neck": ["", "bow_tie", "chain", "scarf", "towel", "glasses_cord", "headset"],
	"top": ["", "tank", "apron", "jacket", "jersey_r", "jersey_m", "gi", "crow_cape", "haori", "kamishimo", "denim_jacket"],
	"body": ["", "belly", "thin_blade"],
	"hand": ["", "guarana", "phone", "notebook", "chalk", "umbrella"],
	"aura": ["", "halo_rings"],
	"skin": ["", "void"],
}
const SLOT_TITLES: Dictionary = {
	"hat": "Cabeça", "face": "Rosto", "neck": "Pescoço", "top": "Por cima", "body": "No corpo", "hand": "Na mão", "aura": "Efeito", "skin": "Skin",
}
const SLOT_NAMES: Dictionary = {
	"": "Nada", "straw_hat": "Chapéu de palha", "cap": "Boné", "cap_back": "Boné virado", "beanie": "Gorro",
	"top_hat": "Cartola", "cowboy": "Chapéu de caubói", "crown": "Coroa", "headband": "Faixa", "horns": "Chifres",
	"glasses": "Óculos", "sunglasses": "Óculos escuros", "mustache": "Bigode", "beard": "Barba",
	"bow_tie": "Gravata-borboleta", "chain": "Corrente", "scarf": "Cachecol", "towel": "Pano no ombro",
	"belly": "Barriga", "halo_rings": "Anéis de luz", "void": "Vazio",
	"pen_ear": "Caneta na orelha", "glasses_cord": "Óculos no cordão", "tank": "Regata", "apron": "Avental",
	"guarana": "Copo de guaraná",
	"phone": "Celular", "notebook": "Caderno", "chalk": "Giz", "headset": "Fone no pescoço", "jacket": "Jaqueta de couro",
	"jersey_r": "Uniforme (capitão)", "jersey_m": "Uniforme",
	"hachimaki": "Faixa de treino", "topknot": "Coque de samurai", "gi": "Quimono de treino", "thin_blade": "Lâmina nas costas",
	"crow_cape": "Capa de corvo", "haori": "Casaco haori", "kamishimo": "Traje do mestre", "umbrella": "Guarda-chuva", "denim_jacket": "Jaqueta jeans", "round_shades": "Óculos escuros redondos",
}
## Cores para camisa e calça (o guia de design pede cores fortes).
const COLORS: Array[String] = [
	"f2f2ee", "2b2b33", "8a8f9c", "e23b3b", "ff8a1f", "ffd23f", "3fbf6a", "1f7a4a", "2fb7c9", "3b6fe2",
	"1f3a8a", "8a4fe0", "ff6fb0", "8b5a2b",
]


## Limpa uma roupa que veio de fora (arquivo ou rede): só valores conhecidos.
static func sanitize(o: Variant) -> Dictionary:
	var out: Dictionary = {}
	if not o is Dictionary:
		return out
	var d: Dictionary = (o as Dictionary).duplicate()
	# Versões antigas guardavam o pano no ombro em "body"
	if str(d.get("body", "")) == "towel":
		d.erase("body")
		if not str(d.get("neck", "")) in OUTFIT_SLOTS["neck"] or str(d.get("neck", "")) == "":
			d["neck"] = "towel"
	var head: String = str(d.get("head", ""))
	for p: Dictionary in CharacterPresets.PRESETS:
		if p["model"] == head:
			out["head"] = head
	for part: String in ["shirt", "legs"]:
		var c: String = str(d.get(part, ""))
		if c in COLORS:
			out[part] = c
	if SKIN_TONES.has(str(d.get("skin_tone", ""))):
		out["skin_tone"] = str(d["skin_tone"])
	if HAIR_TONES.has(str(d.get("hair", ""))):
		out["hair"] = str(d["hair"])
	for slot: String in OUTFIT_SLOTS:
		var v: String = str(d.get(slot, ""))
		if v != "" and v in OUTFIT_SLOTS[slot]:
			out[slot] = v
	# Taco e mesa da loja viajam com a roupa: todos na sala veem
	if str(d.get("cue", "")) != "" and CueModels.SKINS.has(str(d["cue"])):
		out["cue"] = str(d["cue"])
	if TableSkins.SKINS.has(str(d.get("table", ""))):
		out["table"] = str(d["table"])
	return out


## Roupa salva -> receita do apply().
static func recipe(outfit: Dictionary) -> Dictionary:
	var o: Dictionary = sanitize(outfit)
	var r: Dictionary = {"parts": []}
	for key: String in ["head", "skin_tone", "hair", "skin"]:
		if o.has(key):
			r[key] = o[key]
	for part: String in ["shirt", "legs"]:
		if o.has(part):
			r[part] = Color.html(o[part])
	if str(o.get("top", "")) == "tank":
		r["tank"] = true
	for slot: String in ["hat", "face", "neck", "top", "body", "hand", "aura"]:
		if o.has(slot) and o[slot] != "tank":
			(r["parts"] as Array).append(o[slot])
	return r


## Aparência de um jogador da sala: o personagem escolhido mais a roupa dele.
static func look_for(character: int, outfit: Variant) -> Dictionary:
	var l: Dictionary = CharacterPresets.get_look(character)
	var o: Dictionary = sanitize(outfit)
	if not o.is_empty():
		l["outfit"] = o
	return l
