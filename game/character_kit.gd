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

## Cabeças em que o cabelo não é o que fica em cima: o policial tem o quepe no próprio modelo, e
## o cabelo dele é o bigode e as sobrancelhas.
const HAIR_FIX: Dictionary = {"male-c": Vector2i(0, 2)}
## Cores dos olhos e da boca (as da blusa, calça e tênis são COLORS).
const EYE_COLORS: Array[String] = ["2b2b33", "6b3f1f", "3b6fe2", "3fbf6a", "8a8f9c", "8a4fe0", "e23b3b", "ffd23f"]
const MOUTH_COLORS: Array[String] = ["2b2b33", "e23b3b", "ff6fb0", "8b5a2b", "8a4fe0", "f2f2ee"]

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
	var model: String = str(recipe.get("head", ch.look.get("model", "")))
	if HAIR_FIX.has(model):
		info["hair_cell"] = HAIR_FIX[model]
		info["hair_fixed"] = true # o bigode do policial é desenhado no rosto, como a boca
		(info["skin_cells"] as Array).erase(HAIR_FIX[model])
	if not own.is_empty():
		info["shirt_color"] = own["shirt_color"]
		info["shirt_cell"] = own["shirt_cell"]
		for cell: Vector2i in own["skin_cells"]:
			if not cell in info["skin_cells"]:
				(info["skin_cells"] as Array).append(cell)
	if recipe.has("shirt") or recipe.has("legs") or recipe.has("skin_tone") or recipe.has("hair") or recipe.has("eyes") or recipe.has("mouth") or recipe.has("shoes") or recipe.get("tank", false):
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
		"mesh": head.mesh,
		"body_mesh": body.mesh,
		"torso_bone": sk.find_bone("torso"),
		"parts": recipe.get("parts", []),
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
## mais escuros que a paleta), a = região de cor própria (REGION_*: olhos, boca, tênis).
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
		# Cabelo de dois tons (a franja mais clara da Cabeça 11): o outro tom vai junto
		for cell: Vector2i in _other_hair_tones(vs, uv, info):
			swaps.append([cell, HAIR_TONES[recipe["hair"]]])
	var hair_cell: Vector2i = info["hair_cell"]
	var top_hair: bool = is_head and _hair_on_top(vs, uv, hair_cell)
	var spans: Dictionary = _feature_spans(vs, uv, info) if is_head else {}
	var bare: Dictionary = {} # pele do corpo: não pega a cor da camisa nem a da calça, mesmo se o tom for igual
	for t: int in range(0, uv.size(), 3):
		var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
		var c: Vector3 = (vs[t] + vs[t + 1] + vs[t + 2]) / 3.0
		var feature: float = _face_feature(c, cell, info, (vs[t + 1] - vs[t]).cross(vs[t + 2] - vs[t]).length(), spans.get(t, Vector2(c.y, c.y))) if is_head else 0.0
		if feature > 0.0:
			# Olhos e boca têm cor própria (e não pegam a do cabelo, mesmo com o mesmo preto)
			if (feature == REGION_EYES and recipe.has("eyes")) or (feature == REGION_MOUTH and recipe.has("mouth")):
				for j: int in 3:
					colors[t + j].a = feature
			continue
		if top_hair and cell in info["skin_cells"] and c.y > 0.655:
			cell = hair_cell # alto da cabeça da cor da pele, coberto pelo cabelo (Cabeça 11)
		for s: Array in swaps:
			if cell != s[0]:
				continue
			var to: Array = s[1]
			var shift: Vector2 = Vector2((to[0] as Vector2i) - _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)) * CELL
			for j: int in 3:
				uv[t + j] += shift
				colors[t + j].b = float(to[1])
				if not is_head:
					bare[t + j] = true
			break
	# Regata: as mangas viram pele (o braço inteiro fica de fora)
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
		var shoe_cells: Array[Vector2i] = _shoe_cells(vs, uv, bones, k, leg_bones) if recipe.has("shoes") else ([] as Array[Vector2i])
		if not shoe_cells.is_empty():
			from_to["shoes"] = [_cell_color(_atlas_image(), shoe_cells[0]), recipe["shoes"]]
		for v: int in uv.size():
			var b: int = bones[v * k]
			var tv: int = v - v % 3
			var foot: float = _foot_part(vs, uv, tv, shoe_cells) if not shoe_cells.is_empty() and b in leg_bones else 0.0
			if foot > 0.0:
				colors[v].a = foot
				continue
			if recipe.has("shirt") and b in shirt_bones and not bare.has(v) and _cell((uv[tv] + uv[tv + 1] + uv[tv + 2]) / 3.0) == info["shirt_cell"]:
				colors[v].r = 1.0
			elif recipe.has("legs") and b in leg_bones and not bare.has(v):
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
	for part: String in ["eyes", "mouth"]:
		if recipe.has(part):
			var to: Color = recipe[part]
			m.set_shader_parameter(part + "_to", Vector3(to.r, to.g, to.b))
	for part: String in from_to:
		var ft: Array = from_to[part]
		m.set_shader_parameter(part + "_from", Vector3(ft[0].r, ft[0].g, ft[0].b))
		m.set_shader_parameter(part + "_to", Vector3(ft[1].r, ft[1].g, ft[1].b))
	m.next_pass = _outline_material()
	mi.set_surface_override_material(0, m)



## Regiões com cor própria (COLOR.a; 1 = nenhuma). O kit_recolor.gdshader pinta cada uma.
const REGION_EYES: float = 0.25
const REGION_MOUTH: float = 0.5
const REGION_SHOES: float = 0.75
const REGION_SOLE: float = 0.9 # solado: fica branco quando a pessoa escolhe a cor do tênis
## Faixa da altura dos olhos no rosto (abaixo é a boca, acima as sobrancelhas, que ficam).
const EYES_LOW: float = 0.45
const EYES_HIGH: float = 0.535
const EYES_TOP: float = 0.52 # um canto acima disto não é olho
const EYES_BOTTOM: float = 0.448 # nem abaixo disto (o olho mais baixo, da Cabeça 12, começa em 0,452)


## Olho ou boca: o desenho na frente do rosto que não é pele. O cabelo (barba, bigode) fica
## fora, a não ser na faixa dos olhos, onde o preto do olho às vezes é o mesmo do cabelo.
static func _face_feature(c: Vector3, cell: Vector2i, info: Dictionary, area: float, span: Vector2 = Vector2.ZERO) -> float:
	if c.z < 0.14 or absf(c.x) > 0.15 or c.y < HEAD_BASE or c.y > EYES_HIGH or cell in info["skin_cells"]:
		return 0.0
	# O olho é um desenho solto entre 0,462 e 0,511 em todas as cabeças. Ponta da franja,
	# sobrancelha, tapa-olho, armação e ponta do bigode passam disso e ficam com a cor de antes
	# (pedido do dono: o verde do olho pegava um pedaço do cabelo).
	if c.y >= EYES_LOW and (span.y > EYES_TOP or span.x < EYES_BOTTOM):
		return 0.0
	if c.y >= EYES_LOW:
		return REGION_EYES if absf(c.x) > 0.035 and absf(c.x) < 0.115 else 0.0 # sem o nariz e as hastes desenhadas
	# Boca do mesmo preto do cabelo: é pequena; a barba e o bigode são grandes
	if cell == info["hair_cell"] and (info.get("hair_fixed", false) or (area >= SMALL and (c.z > 0.176 or absf(c.x) > 0.09))):
		return 0.0 # barba e bigode saem do rosto; a boca é desenhada nele
	return REGION_MOUTH


## Altura (mais baixo, mais alto) de cada pedaço desenhado na frente do rosto: triângulos da
## mesma cor que se tocam são um pedaço só. A chave é o primeiro vértice do triângulo.
static func _feature_spans(vs: PackedVector3Array, uv: PackedVector2Array, info: Dictionary) -> Dictionary:
	var tris: Array[int] = []
	var cells: Array[Vector2i] = []
	for t: int in range(0, uv.size(), 3):
		var c: Vector3 = (vs[t] + vs[t + 1] + vs[t + 2]) / 3.0
		var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
		if c.z < 0.12 or absf(c.x) > 0.2 or c.y < HEAD_BASE or cell in info["skin_cells"]:
			continue
		tris.append(t)
		cells.append(cell)
	var up: Array[int] = []
	up.resize(tris.size())
	for i: int in tris.size():
		up[i] = i
	var seen: Dictionary = {} # [ponto, faixa] -> primeiro triângulo com ele
	for i: int in tris.size():
		for j: int in 3:
			var key: Array = [Vector3i((vs[tris[i] + j] * 2000.0).round()), cells[i]]
			if not seen.has(key):
				seen[key] = i
				continue
			var a: int = _root(up, i)
			var b: int = _root(up, int(seen[key]))
			if a != b:
				up[a] = b
	var span: Dictionary = {}
	for i: int in tris.size():
		var r: int = _root(up, i)
		var s: Vector2 = span.get(r, Vector2(INF, -INF))
		for j: int in 3:
			s = Vector2(minf(s.x, vs[tris[i] + j].y), maxf(s.y, vs[tris[i] + j].y))
		span[r] = s
	var out: Dictionary = {}
	for i: int in tris.size():
		out[tris[i]] = span[_root(up, i)]
	return out


static func _root(up: Array[int], i: int) -> int:
	while up[i] != i:
		up[i] = up[up[i]]
		i = up[i]
	return i


## Outros tons do cabelo: faixas que não são pele e ficam onde há cabelo (acima das
## sobrancelhas ou por fora do crânio), com o mesmo matiz do cabelo. Prendedor e quepe têm outro
## matiz e ficam como estão.
static func _other_hair_tones(vs: PackedVector3Array, uv: PackedVector2Array, info: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var hair: Vector2i = info["hair_cell"]
	var img: Image = _atlas_image()
	var hc: Color = _cell_color(img, hair)
	for t: int in range(0, uv.size(), 3):
		var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
		if cell == hair or cell in out or cell in info["skin_cells"]:
			continue
		var c: Vector3 = (vs[t] + vs[t + 1] + vs[t + 2]) / 3.0
		var outside: bool = absf(c.x) > 0.232 or c.z < -0.177 or c.z > 0.173 or c.y > 0.676
		if not (outside or c.y > EYES_HIGH + 0.03):
			continue
		var cc: Color = _cell_color(img, cell)
		var dh: float = absf(cc.h - hc.h)
		dh = minf(dh, 1.0 - dh)
		var same: bool = (cc.s < 0.15 and hc.s < 0.15) if (cc.s < 0.15 or hc.s < 0.15) else dh < 0.06
		if same:
			out.append(cell)
	return out

## O cabelo chega ao alto da cabeça? Então o alto da cabeça da cor da pele é cabelo também.
static func _hair_on_top(vs: PackedVector3Array, uv: PackedVector2Array, hair: Vector2i) -> bool:
	if hair.x < 0:
		return false
	for t: int in range(0, uv.size(), 3):
		var c: Vector3 = (vs[t] + vs[t + 1] + vs[t + 2]) / 3.0
		if c.y > 0.655 and absf(c.x) < 0.15 and _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0) == hair:
			return true
	return false


## Faixas do tênis (a primeira, a de mais área, dá o tom de origem): as que só existem no pé.
## Se nenhuma for só do pé (bota e calça do mesmo preto, no policial), vale a de mais área ali.
## Pé descalço (da cor da pele) também vira tênis: a pessoa escolheu uma cor para ele.
static func _shoe_cells(vs: PackedVector3Array, uv: PackedVector2Array, bones: PackedInt32Array, k: int, legs: Array[int]) -> Array[Vector2i]:
	var area: Dictionary = {}
	var above: Dictionary = {}
	for t: int in range(0, uv.size(), 3):
		if not bones[t * k] in legs:
			continue
		var cell: Vector2i = _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0)
		var top: float = maxf(vs[t].y, maxf(vs[t + 1].y, vs[t + 2].y))
		if top > SHOE_TOP + 0.006:
			above[cell] = true
		elif top > SOLE_TOP:
			area[cell] = float(area.get(cell, 0.0)) + (vs[t + 1] - vs[t]).cross(vs[t + 2] - vs[t]).length()
	var out: Array[Vector2i] = []
	var best := Vector2i(-1, -1)
	for cell: Vector2i in area:
		if best.x < 0 or float(area[cell]) > float(area[best]):
			best = cell
		if not above.has(cell):
			out.append(cell)
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return float(area[a]) > float(area[b]))
	if out.is_empty() and best.x >= 0:
		out.append(best)
	return out


## Parte do pé de um triângulo da perna: o solado (a fatia de baixo, em todos os 13), a parte
## de cima do tênis ou nada (0).
static func _foot_part(vs: PackedVector3Array, uv: PackedVector2Array, t: int, shoe: Array[Vector2i]) -> float:
	var top: float = maxf(vs[t].y, maxf(vs[t + 1].y, vs[t + 2].y))
	if top <= SOLE_TOP:
		return REGION_SOLE
	if top <= SHOE_TOP and _cell((uv[t] + uv[t + 1] + uv[t + 2]) / 3.0) in shoe:
		return REGION_SHOES
	return 0.0


const SOLE_TOP: float = 0.031 # o solado vai de 0 a 0,019 ou 0,029
const SHOE_TOP: float = 0.093 # o tênis vai até 0,080 ou 0,090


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
			# Boné justo: a copa tem o formato da cabeça (um cubo de cantos redondos), cobre o
			# cabelo que sobra dos lados e a aba sai da testa (pedido do dono: não sobrar para fora)
			var col: Color = shirt if bool(ctx.get("shirt_set", false)) else Color(0.85, 0.15, 0.15)
			if id == "cap_back":
				col = Color(0.85, 0.15, 0.15) # boné virado: sempre vermelho, com a frente branca
			var fit: Dictionary = _head_fit(ctx, CAP_LOW, 0.7, 0.008)
			var crown_top: float = maxf(float(ctx.get("top", SKULL_TOP)), SKULL_TOP) + 0.022
			var shell := _rounded_box(fit["hx"], fit["zf"], fit["zb"], 0.075, CAP_LOW, crown_top, 0.088)
			_add(root, shell, _mat(col), Vector3.ZERO)
			# Costura do meio e o botão no alto
			var seam := _round_ring(fit["hx"] + 0.001, fit["zf"] + 0.001, fit["zb"] - 0.001, 0.076, CAP_LOW, CAP_LOW + 0.016, 0.004)
			_add(root, seam, _mat(col.darkened(0.3)), Vector3.ZERO, false)
			var button := SphereMesh.new()
			button.radius = 0.022
			button.height = 0.028
			_add(root, button, _mat(col.darkened(0.25)), Vector3(0, crown_top + 0.004, (fit["zf"] + fit["zb"]) * 0.5))
			var z: float = -1.0 if id == "cap_back" else 1.0
			var edge: float = fit["zf"] if z > 0 else fit["zb"]
			if id == "cap_back":
				# Fecho de trás, que agora fica na testa: abertura com a tira por cima
				var strap := BoxMesh.new()
				strap.size = Vector3(0.11, 0.022, 0.012)
				_add(root, strap, _mat(Color(0.95, 0.95, 0.92)), Vector3(0, CAP_LOW + 0.03, fit["zf"] + 0.004), false)
			var visor := _visor(fit["hx"] * 0.82, 0.15, 0.018)
			var vi := _add(root, visor, _mat(col.darkened(0.25)), Vector3(0, CAP_LOW + 0.008, edge - z * 0.02))
			vi.rotation = Vector3(0.14 * z, 0.0 if z > 0 else PI, 0)
		"beanie":
			var col := Color(0.2, 0.55, 0.85)
			var fit: Dictionary = _head_fit(ctx, BEANIE_LOW, 0.7, 0.014)
			var crown_top: float = maxf(float(ctx.get("top", SKULL_TOP)), SKULL_TOP) + 0.03
			_add(root, _rounded_box(fit["hx"], fit["zf"], fit["zb"], 0.085, BEANIE_LOW, crown_top, 0.1), _mat(col), Vector3.ZERO)
			# Barra dobrada, um pouco mais grossa
			_add(root, _round_ring(fit["hx"] + 0.012, fit["zf"] + 0.012, fit["zb"] - 0.012, 0.09, BEANIE_LOW - 0.004, BEANIE_LOW + 0.06, 0.02), _mat(col.darkened(0.2)), Vector3.ZERO)
			var pom := SphereMesh.new()
			pom.radius = 0.055
			pom.height = 0.11
			_add(root, pom, _mat(Color(0.97, 0.97, 0.95)), Vector3(0, crown_top + 0.035, (fit["zf"] + fit["zb"]) * 0.5))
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
			# Coroa de ouro do formato da cabeça (pedido do dono: nada de aro quadrado): aro com
			# filetes em cima e embaixo, oito pontas com bolinhas, pedras nas quatro faces
			var gold := _mat(Color(1.0, 0.78, 0.2))
			gold.metallic = 0.25
			gold.roughness = 0.35
			var deep := _mat(Color(0.9, 0.6, 0.12))
			deep.metallic = 0.25
			deep.roughness = 0.4
			var low: float = CROWN_LOW
			var fit: Dictionary = _head_fit(ctx, low, low + 0.06, 0.012, 0.2)
			var r: float = 0.08
			_add(root, _round_ring(fit["hx"], fit["zf"], fit["zb"], r, low, low + 0.065, 0.014), gold, Vector3.ZERO)
			_add(root, _round_ring(fit["hx"] + 0.006, fit["zf"] + 0.006, fit["zb"] - 0.006, r + 0.006, low - 0.004, low + 0.012, 0.02), deep, Vector3.ZERO)
			_add(root, _round_ring(fit["hx"] + 0.004, fit["zf"] + 0.004, fit["zb"] - 0.004, r + 0.004, low + 0.056, low + 0.068, 0.018), deep, Vector3.ZERO)
			var path: Array = _rrect_points(fit["hx"], fit["zf"], fit["zb"], r)
			var spots: int = 8
			for i: int in spots:
				var at: Array = _along(path, (float(i) + 0.5) / spots)
				var p: Vector2 = at[0]
				var n: Vector2 = at[1]
				var tall: bool = i % 2 == 0
				var spike := _spike(0.05 if tall else 0.04, 0.085 if tall else 0.06, 0.012)
				var sp := _add(root, spike, gold, Vector3(p.x - n.x * 0.006, low + 0.066, p.y - n.y * 0.006))
				sp.rotation.y = atan2(n.x, n.y)
				var ball := SphereMesh.new()
				ball.radius = 0.014
				ball.height = 0.028
				ball.radial_segments = 8
				ball.rings = 4
				_add(root, ball, gold, Vector3(p.x - n.x * 0.006, low + 0.066 + (0.085 if tall else 0.06) + 0.006, p.y - n.y * 0.006), false)
			# Pedras: vermelha na testa, azuis dos lados, verde atrás
			for g: Array in [[0.25, Color(0.95, 0.12, 0.22), 0.022], [0.0, Color(0.2, 0.45, 1.0), 0.016],
					[0.75, Color(0.2, 0.8, 0.35), 0.016], [0.5, Color(0.2, 0.45, 1.0), 0.016]]:
				var at: Array = _along(path, _face_t(path, g[0]))
				var p: Vector2 = at[0]
				var n: Vector2 = at[1]
				var gem := SphereMesh.new()
				gem.radius = g[2]
				gem.height = g[2] * 2.0
				gem.radial_segments = 8
				gem.rings = 4
				var gm := _add(root, gem, _glow_mat(g[1], 1.1), Vector3(p.x + n.x * 0.012, low + 0.034, p.y + n.y * 0.012), false)
				gm.scale = Vector3(1, 1, 0.55)
				gm.rotation.y = atan2(n.x, n.y)
		"headband":
			# Faixa na testa, por fora do cabelo, com o formato da cabeça (pedido do dono)
			var red := _mat(Color(0.88, 0.16, 0.2))
			var fit: Dictionary = _head_fit(ctx, HEADBAND_LOW, HEADBAND_LOW + 0.05, 0.01, 0.22)
			_add(root, _round_ring(fit["hx"], fit["zf"], fit["zb"], 0.08, HEADBAND_LOW, HEADBAND_LOW + 0.05, 0.016), red, Vector3.ZERO)
			_add(root, _round_ring(fit["hx"] + 0.002, fit["zf"] + 0.002, fit["zb"] - 0.002, 0.082, HEADBAND_LOW + 0.019, HEADBAND_LOW + 0.031, 0.006), _mat(Color(0.97, 0.97, 0.95)), Vector3.ZERO, false)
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
			# Corrente de ouro de elos, que dá a volta no pescoço e desce num U no peito, com o
			# medalhão por cima de qualquer roupa, também da barriga (pedido do dono)
			var gold := _mat(Color(1.0, 0.8, 0.25))
			gold.metallic = 0.7
			gold.roughness = 0.3
			var parts: Array = ctx.get("parts", [])
			var over: float = CHEST_Z + 0.012
			for p: String in parts:
				if PARTS.get(p, {}).get("slot", "") == "top":
					over = CHEST_Z + 0.026
			var belly: bool = "belly" in parts
			var front := func(y: float) -> float:
				var z: float = over
				if belly:
					z = maxf(z, _belly_front(y) + 0.014)
				return z
			var pts: Array[Vector3] = []
			var half: Array[Vector3] = [Vector3(0.0, 0.357, -0.075), Vector3(0.056, 0.358, -0.05), Vector3(0.072, 0.358, 0.0),
				Vector3(0.07, 0.352, 0.06), Vector3(0.064, 0.338, front.call(0.338)), Vector3(0.05, 0.305, front.call(0.305)),
				Vector3(0.028, 0.279, front.call(0.279)), Vector3(0.0, 0.27, front.call(0.27))]
			for i: int in half.size():
				pts.append(Vector3(-half[i].x, half[i].y, half[i].z))
			for i: int in range(half.size() - 2, 0, -1):
				pts.append(half[i])
			_add(root, _chain_links(pts, 0.017), gold, Vector3.ZERO, false)
			# Medalhão: aro, moeda e uma estrela em relevo, preso por uma argola
			var my: float = 0.236
			var mz: float = front.call(my) + 0.004
			var tilt: float = 0.25 if belly else 0.0 # na barriga ele deita um pouco, olhando para cima
			var medal := Node3D.new()
			root.add_child(medal)
			medal.position = Vector3(0, my, mz)
			medal.rotation.x = -tilt
			var coin := _add(medal, _cyl(0.036, 0.036, 0.012, 18), gold, Vector3.ZERO)
			coin.rotation.x = PI * 0.5
			var rim := TorusMesh.new()
			rim.inner_radius = 0.03
			rim.outer_radius = 0.04
			rim.rings = 18
			rim.ring_segments = 6
			var deep := _mat(Color(0.85, 0.58, 0.12))
			deep.metallic = 0.7
			deep.roughness = 0.35
			var rm := _add(medal, rim, deep, Vector3(0, 0, 0.002), false)
			rm.rotation.x = PI * 0.5
			var star := _add(medal, _spike(0.02, 0.022, 0.006), deep, Vector3(0, -0.004, 0.008), false)
			star.scale = Vector3(1.0, 1.0, 1.0)
			var star2 := _add(medal, _spike(0.02, 0.022, 0.006), deep, Vector3(0, 0.004, 0.008), false)
			star2.rotation.z = PI
			var bail := TorusMesh.new()
			bail.inner_radius = 0.006
			bail.outer_radius = 0.011
			bail.rings = 10
			bail.ring_segments = 5
			var bm := _add(medal, bail, gold, Vector3(0, 0.044, 0), false)
			bm.rotation.y = PI * 0.5
		"scarf":
			var wool := _mat(Color(0.9, 0.3, 0.2))
			_add(root, _torso_band(ctx, 0.3, 0.36, 0.022, 0.03), wool, Vector3.ZERO)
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
			# Dobrado por cima do ombro, com a curva acompanhando o ombro (pedido do dono: nada quadrado)
			var fold: Array[Vector2] = [Vector2(CHEST_Z + 0.016, 0.13), Vector2(CHEST_Z + 0.016, 0.31), Vector2(0.1, 0.345), Vector2(0.06, 0.366),
					Vector2(-0.03, 0.372), Vector2(-0.12, 0.366), Vector2(-0.165, 0.345), Vector2(-0.18, 0.31), Vector2(-0.18, 0.15)]
			_add(root, _fold(fold, 0.04, 0.17, 0.014), white, Vector3.ZERO)
			for sy: float in [0.165, 0.2]:
				for z: float in [CHEST_Z + 0.024, -0.188]:
					_add(root, _rounded_box(0.066, 0.004, -0.004, 0.003, sy, sy + 0.02, 0.0), blue, Vector3(0.105, 0, z), false)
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
			_add(root, _rounded_box(0.085, 0.007, -0.007, 0.006, 0.215, 0.335, 0.004), cloth, Vector3(0, 0, CHEST_Z + 0.008))
			_add(root, _rounded_box(0.14, 0.007, -0.007, 0.008, 0.085, 0.215, 0.004), cloth, Vector3(0, 0, CHEST_Z + 0.032))
			_add(root, _torso_band(ctx, 0.194, 0.216, 0.006, 0.01), cloth, Vector3.ZERO)
			_add(root, _round_ring(0.104, 0.092, -0.124, 0.045, 0.338, 0.352, 0.008), cloth, Vector3.ZERO) # alça em volta do pescoço
			# Laço da cintura na frente (tapa a fivela do cinto)
			for sx: float in [-1.0, 1.0]:
				var loop := SphereMesh.new()
				loop.radius = 0.02
				loop.height = 0.03
				loop.radial_segments = 8
				loop.rings = 4
				var lp := _add(root, loop, cloth, Vector3(sx * 0.022, 0.212, CHEST_Z + 0.048))
				lp.scale = Vector3(1.3, 1.0, 0.5)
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
			# Gola em pé em volta da nuca, sem quinas
			_add(root, _round_ring(0.118, 0.096, -0.134, 0.05, 0.33, 0.378, 0.016), leather, Vector3.ZERO)
		"jersey_r", "jersey_m":
			# Uniforme da dupla campeã: ombros azuis, faixa vermelha e a letra no peito.
			# O Rex (capitão) tem a braçadeira amarela com C no braço esquerdo.
			var blue := _mat(Color(0.12, 0.25, 0.7))
			var red := _mat(Color(0.85, 0.15, 0.2))
			_add(root, _torso_band(ctx, 0.322, 0.35, 0.008, 0.012), blue, Vector3.ZERO) # gola azul
			_add(root, _torso_band(ctx, 0.2075, 0.2425, 0.006, 0.012), red, Vector3.ZERO)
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
			# Faixa do Kenji: dá a volta na cabeça (pedido do dono: era uma placa reta), um pouco
			# torta, com o nó atrás e as duas pontas soltas
			var cloth := _mat(Color(0.86, 0.12, 0.14))
			var band := Node3D.new()
			root.add_child(band)
			band.rotation.z = 0.035
			var low: float = HEADBAND_LOW - 0.005
			# O cabelo do Kenji é mais cheio de um lado: a faixa acompanha cada lado (sem sobrar)
			var fit: Dictionary = _head_fit(ctx, low - 0.015, low + 0.07, 0.018, 0.27) # folga: o contorno escuro do cabelo cobria a faixa
			var sides: Vector2 = _head_sides(ctx, low - 0.015, low + 0.07, 0.27)
			fit["hx"] = (sides.y - sides.x) * 0.5 + 0.018
			band.position.x = (sides.y + sides.x) * 0.5
			_add(band, _round_ring(fit["hx"], fit["zf"], fit["zb"], 0.08, low, low + 0.052, 0.016), cloth, Vector3.ZERO)
			var knot := SphereMesh.new()
			knot.radius = 0.026
			knot.height = 0.045
			knot.radial_segments = 10
			knot.rings = 5
			var kn := _add(band, knot, cloth, Vector3(0.035, low + 0.026, fit["zb"] - 0.008))
			kn.scale = Vector3(1.0, 1.0, 0.6)
			for i: int in 2:
				var tail := Node3D.new()
				band.add_child(tail)
				tail.position = Vector3(0.035, low + 0.02, fit["zb"] - 0.012)
				tail.rotation = Vector3(-0.35, 0.0, 0.2 - i * 0.55)
				var strip := _rounded_box(0.018, 0.005, -0.005, 0.004, -0.16, 0.0, 0.003)
				_add(tail, strip, cloth, Vector3.ZERO)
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
			_add(root, _torso_band(ctx, 0.17, 0.23, 0.008, 0.014), trim, Vector3.ZERO)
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
			# Capa da Aoi (pedido do dono: "apenas no máximo ali atrás e talvez alguma coisa passando
			# no pescoço"): o manto só nas costas, uma camada curta de penas nos ombros, também atrás,
			# e a gola fina em volta do pescoço com o broche na frente
			var dark := _mat(Color(0.08, 0.07, 0.12))
			dark.cull_mode = BaseMaterial3D.CULL_DISABLED
			var sheen := _mat(Color(0.2, 0.17, 0.36))
			sheen.roughness = 0.35
			sheen.cull_mode = BaseMaterial3D.CULL_DISABLED
			_add(root, _drape(0.36, 0.09, 0.15, 0.2, 0.15, 0.22, 1.05, 0.04), dark, Vector3.ZERO)
			_add(root, _drape(0.375, 0.25, 0.16, 0.18, 0.165, 0.19, 1.15, 0.03), sheen, Vector3.ZERO)
			_add(root, _round_ring(0.112, 0.093, -0.128, 0.05, 0.335, 0.37, 0.014), dark, Vector3.ZERO)
			var clasp := _add(root, _cyl(0.017, 0.017, 0.008, 12), _mat(Color(0.75, 0.75, 0.8)), Vector3(0, 0.352, 0.097), false)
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
			_add(root, _torso_band(ctx, 0.17, 0.23, 0.008, 0.014), band, Vector3.ZERO)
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
			_add(root, _torso_band(ctx, 0.165, 0.235, 0.008, 0.014), _mat(Color(0.25, 0.24, 0.22)), Vector3.ZERO)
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
			_add(root, _round_ring(0.118, 0.096, -0.132, 0.05, 0.33, 0.372, 0.016), denim, Vector3.ZERO)
			_add(root, _torso_band(ctx, 0.19, 0.22, 0.007, 0.012), _mat(Color(0.22, 0.34, 0.55)), Vector3.ZERO)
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



# --- formas que acompanham a cabeça -------------------------------------------

## Alturas das peças que contornam a cabeça.
const CAP_LOW: float = 0.572
const BEANIE_LOW: float = 0.555
const CROWN_LOW: float = 0.615
const HEADBAND_LOW: float = 0.565
## Crânio sem cabelo: um cubo de cantos redondos (meia largura e frente).
const SKULL_HALF: float = 0.17


## Tamanho da cabeça (com o cabelo) entre as alturas y0 e y1: meia largura, frente e trás,
## com folga. O cabelo que passa de `most` (rabo de cavalo, coque do lado) fica de fora.
static func _head_fit(ctx: Dictionary, y0: float, y1: float, gap: float, most: float = 0.25) -> Dictionary:
	var hx: float = SKULL_HALF
	var zf: float = SKULL_HALF
	var zb: float = -SKULL_HALF
	var mesh: Mesh = ctx.get("mesh")
	if mesh != null:
		var vs: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v: Vector3 in vs:
			if v.y < y0 or v.y > y1:
				continue
			# A orelha fica abaixo; o que está nos cantos conta só se for cabelo do lado
			hx = maxf(hx, minf(absf(v.x), most))
			zf = maxf(zf, minf(v.z, most))
			zb = minf(zb, maxf(v.z, -most))
	return {"hx": hx + gap, "zf": zf + gap, "zb": zb - gap}


## O lado mais à esquerda e o mais à direita da cabeça (com o cabelo) entre y0 e y1.
static func _head_sides(ctx: Dictionary, y0: float, y1: float, most: float) -> Vector2:
	var lo: float = -SKULL_HALF
	var hi: float = SKULL_HALF
	var mesh: Mesh = ctx.get("mesh")
	if mesh != null:
		for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.y >= y0 and v.y <= y1:
				lo = minf(lo, maxf(v.x, -most))
				hi = maxf(hi, minf(v.x, most))
	return Vector2(lo, hi)


## Contorno de cantos redondos visto de cima: [ponto (x, z), normal para fora], na volta toda.
static func _rrect_points(hx: float, zf: float, zb: float, r: float, seg: int = 6) -> Array:
	var out: Array = []
	var hz: float = (zf - zb) * 0.5
	var zc: float = (zf + zb) * 0.5
	r = clampf(r, 0.004, minf(hx, hz) - 0.001)
	var corners: Array[Vector2] = [Vector2(hx - r, hz - r), Vector2(-(hx - r), hz - r), Vector2(-(hx - r), -(hz - r)), Vector2(hx - r, -(hz - r))]
	for q: int in 4:
		for s: int in seg + 1:
			var a: float = (q + float(s) / seg) * PI * 0.5
			var n := Vector2(cos(a), sin(a))
			out.append([corners[q] + n * r + Vector2(0, zc), n])
	return out


## Ponto e normal a uma fração t (0 a 1) da volta.
static func _along(path: Array, t: float) -> Array:
	var total: float = 0.0
	var lens: Array[float] = []
	for i: int in path.size():
		var l: float = ((path[(i + 1) % path.size()][0] as Vector2) - (path[i][0] as Vector2)).length()
		lens.append(l)
		total += l
	var want: float = fposmod(t, 1.0) * total
	for i: int in path.size():
		if want <= lens[i] or i == path.size() - 1:
			var k: float = want / maxf(lens[i], 0.00001)
			var j: int = (i + 1) % path.size()
			var p: Vector2 = (path[i][0] as Vector2).lerp(path[j][0], k)
			var n: Vector2 = ((path[i][1] as Vector2).lerp(path[j][1], k)).normalized()
			return [p, n]
		want -= lens[i]
	return [path[0][0], path[0][1]]


## Fração da volta onde fica o meio de uma face: 0 = direita, 0.25 = frente, 0.5 = esquerda,
## 0.75 = trás (a volta começa na direita e passa pela frente).
static func _face_t(path: Array, face: float) -> float:
	var target := Vector2(cos(face * TAU), sin(face * TAU))
	var best: float = 0.0
	var score: float = -2.0
	for i: int in 200:
		var t: float = i / 200.0
		var d: float = (_along(path, t)[1] as Vector2).dot(target)
		if d > score:
			score = d
			best = t
	# O meio da face plana (todas as frações com a mesma normal)
	var from: float = best
	var to: float = best
	while from > best - 0.25 and (_along(path, from - 0.005)[1] as Vector2).dot(target) > 0.999:
		from -= 0.005
	while to < best + 0.25 and (_along(path, to + 0.005)[1] as Vector2).dot(target) > 0.999:
		to += 0.005
	return (from + to) * 0.5


## Triângulo com a frente para o lado da normal (a Godot desenha a frente no sentido horário).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3) -> void:
	if (b - a).cross(c - a).dot(na + nb + nc) > 0.0:
		var t: Vector3 = b
		b = c
		c = t
		var tn: Vector3 = nb
		nb = nc
		nc = tn
	for v: Array in [[a, na], [b, nb], [c, nc]]:
		st.set_normal(v[1])
		st.add_vertex(v[0])


static func _quad_strip(st: SurfaceTool, lo: Array, hi: Array) -> void:
	for i: int in lo.size() - 1:
		_tri(st, lo[i][0], lo[i + 1][0], hi[i][0], lo[i][1], lo[i + 1][1], hi[i][1])
		_tri(st, lo[i + 1][0], hi[i + 1][0], hi[i][0], lo[i + 1][1], hi[i + 1][1], hi[i][1])


static func _ring_at(path: Array, y: float, grow: float, up: float = 0.0, flip: bool = false) -> Array:
	var out: Array = []
	for p: Array in path:
		var n2: Vector2 = p[1]
		var pos: Vector2 = (p[0] as Vector2) + n2 * grow
		var n := Vector3(n2.x, 0, n2.y) * (1.0 - absf(up)) + Vector3(0, up, 0)
		out.append([Vector3(pos.x, y, pos.y), (-n if flip else n).normalized()])
	out.append(out[0])
	return out


## Copa de cantos redondos: lados retos de y0 a top - bevel, borda arredondada e tampa em top.
## Aberta embaixo (fica encostada na cabeça).
static func _rounded_box(hx: float, zf: float, zb: float, r: float, y0: float, top: float, bevel: float) -> ArrayMesh:
	var path: Array = _rrect_points(hx, zf, zb, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y1: float = maxf(y0 + 0.01, top - bevel)
	var rings: Array = [_ring_at(path, y0, 0.0), _ring_at(path, y1, 0.0)]
	var steps: int = 4
	for i: int in range(1, steps + 1):
		var a: float = float(i) / steps * PI * 0.5
		var inset: float = minf(bevel, minf(hx, (zf - zb) * 0.5) - 0.01) * (1.0 - cos(a))
		rings.append(_ring_at(path, y1 + (top - y1) * sin(a), -inset, sin(a)))
	for i: int in rings.size() - 1:
		_quad_strip(st, rings[i], rings[i + 1])
	var last: Array = rings[rings.size() - 1]
	var mid := Vector3(0, top, (zf + zb) * 0.5)
	for i: int in last.size() - 1:
		_tri(st, last[i][0], last[i + 1][0], mid, Vector3.UP, Vector3.UP, Vector3.UP)
	return st.commit()


## Manto preso nos ombros, só nas costas: um arco em volta das costas que abre para baixo (de
## y0 até y1, raio de w0/d0 até w1/d1, de -spread a +spread radianos a partir de trás) e termina em
## pontas de pena (`tip` mais longas uma sim, uma não).
static func _drape(y0: float, y1: float, w0: float, w1: float, d0: float, d1: float, spread: float, tip: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 14
	var rows: int = 6
	var grid: Array = []
	for r: int in rows + 1:
		var k: float = float(r) / rows
		var line: Array = []
		for c: int in cols + 1:
			var a: float = lerpf(-spread, spread, float(c) / cols)
			var w: float = lerpf(w0, w1, k)
			var d: float = lerpf(d0, d1, k)
			var y: float = lerpf(y0, y1, k)
			if r == rows:
				y -= tip if c % 2 == 1 else 0.0
			var p := Vector3(sin(a) * w, y, -cos(a) * d - 0.02)
			var n := Vector3(sin(a) * d, 0.0, -cos(a) * w).normalized()
			line.append([p, n])
		grid.append(line)
	for r: int in rows:
		_quad_strip(st, grid[r], grid[r + 1])
	return st.commit()


## Faixa em volta do tronco entre y0 e y1, do tamanho do tronco deste corpo (sem quinas sobrando).
static func _torso_band(ctx: Dictionary, y0: float, y1: float, gap: float, thick: float) -> ArrayMesh:
	var hx: float = 0.0
	var zf: float = -1.0
	var zb: float = 1.0
	var mesh: Mesh = ctx.get("body_mesh")
	var bone: int = int(ctx.get("torso_bone", -1))
	if mesh != null and bone >= 0:
		var a: Array = mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var k: int = maxi(1, bones.size() / maxi(1, vs.size()))
		for i: int in vs.size():
			if bones[i * k] != bone or vs[i].y < y0 - 0.02 or vs[i].y > y1 + 0.02:
				continue
			hx = maxf(hx, absf(vs[i].x))
			zf = maxf(zf, vs[i].z)
			zb = minf(zb, vs[i].z)
	if hx < 0.05 or zf <= zb:
		hx = 0.151
		zf = CHEST_Z
		zb = -0.163
	# Bolsa, coldre e mochila de alguns corpos passam do tronco: a faixa fica no tronco
	hx = minf(hx, 0.156)
	zf = minf(zf, 0.12)
	zb = maxf(zb, -0.17)
	return _round_ring(hx + gap, zf + gap, zb - gap, 0.03, y0, y1, thick)


## Pano dobrado: o caminho (z, y) de lado, de x0 a x1, com espessura. Caixa com as curvas do caminho.
static func _fold(path: Array[Vector2], x0: float, x1: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var out: Array = []
	var inn: Array = []
	for i: int in path.size():
		var t: Vector2 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var n := Vector2(t.y, -t.x)
		if n.dot(path[i] - Vector2(-0.03, 0.25)) < 0.0:
			n = -n
		out.append([path[i] + n * thick * 0.5, n])
		inn.append([path[i] - n * thick * 0.5, -n])
	for side: Array in [out, inn]:
		var a: Array = []
		var b: Array = []
		for p: Array in side:
			var q: Vector2 = p[0]
			var n3 := Vector3(0, (p[1] as Vector2).y, (p[1] as Vector2).x)
			a.append([Vector3(x0, q.y, q.x), n3])
			b.append([Vector3(x1, q.y, q.x), n3])
		_quad_strip(st, a, b)
	for x: float in [x0, x1]:
		var n := Vector3(signf(x - (x0 + x1) * 0.5), 0, 0)
		for i: int in path.size() - 1:
			var o0: Vector2 = out[i][0]
			var o1: Vector2 = out[i + 1][0]
			var i0: Vector2 = inn[i][0]
			var i1: Vector2 = inn[i + 1][0]
			_tri(st, Vector3(x, o0.y, o0.x), Vector3(x, o1.y, o1.x), Vector3(x, i0.y, i0.x), n, n, n)
			_tri(st, Vector3(x, o1.y, o1.x), Vector3(x, i1.y, i1.x), Vector3(x, i0.y, i0.x), n, n, n)
	return st.commit()


## Aro fechado de cantos redondos (faixa, coroa): parede de fora, de dentro e as duas bordas.
static func _round_ring(hx: float, zf: float, zb: float, r: float, y0: float, y1: float, thick: float) -> ArrayMesh:
	var path: Array = _rrect_points(hx, zf, zb, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o0: Array = _ring_at(path, y0, 0.0)
	var o1: Array = _ring_at(path, y1, 0.0)
	var i0: Array = _ring_at(path, y0, -thick, 0.0, true)
	var i1: Array = _ring_at(path, y1, -thick, 0.0, true)
	_quad_strip(st, o0, o1)
	_quad_strip(st, i0, i1)
	var up: Array = []
	var down: Array = []
	for k: int in o1.size():
		up.append([[o1[k][0], Vector3.UP], [i1[k][0], Vector3.UP]])
		down.append([[o0[k][0], Vector3.DOWN], [i0[k][0], Vector3.DOWN]])
	for lip: Array in [up, down]:
		for k: int in lip.size() - 1:
			var a: Array = lip[k]
			var b: Array = lip[k + 1]
			_tri(st, a[0][0], b[0][0], a[1][0], a[0][1], b[0][1], a[1][1])
			_tri(st, b[0][0], b[1][0], a[1][0], b[0][1], b[1][1], a[1][1])
	return st.commit()


## Aba do boné: meia elipse achatada que sai para a frente (z positivo), de largura 2 * half.
static func _visor(half: float, depth: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg: int = 14
	var top: Array = []
	var bot: Array = []
	for i: int in seg + 1:
		var a: float = PI * float(i) / seg
		var p := Vector3(cos(a) * half, 0, sin(a) * depth)
		var n := Vector3(cos(a) / half, 0, sin(a) / depth).normalized()
		top.append([p + Vector3(0, thick * 0.5, 0), n])
		bot.append([p - Vector3(0, thick * 0.5, 0), n])
	_quad_strip(st, bot, top)
	var c := Vector3.ZERO
	for i: int in seg:
		_tri(st, top[i][0], top[i + 1][0], c + Vector3(0, thick * 0.5, 0), Vector3.UP, Vector3.UP, Vector3.UP)
		_tri(st, bot[i][0], bot[i + 1][0], c - Vector3(0, thick * 0.5, 0), Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
	return st.commit()


## Ponta achatada (coroa, estrela): triângulo com espessura, de pé, base em y = 0, de frente
## para z positivo.
static func _spike(width: float, height: float, thick: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = thick * 0.5
	var a := Vector3(-width * 0.5, 0, 0)
	var b := Vector3(width * 0.5, 0, 0)
	var c := Vector3(0, height, 0)
	var f := Vector3(0, 0, h)
	_tri(st, a + f, b + f, c + f, Vector3.BACK, Vector3.BACK, Vector3.BACK)
	_tri(st, a - f, b - f, c - f, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
	for e: Array in [[a, c], [c, b], [b, a]]:
		var p: Vector3 = e[0]
		var q: Vector3 = e[1]
		var n: Vector3 = (q - p).cross(Vector3.BACK).normalized()
		if n.dot((p + q) * 0.5 - (a + b + c) / 3.0) < 0.0:
			n = -n
		_tri(st, p + f, q + f, q - f, n, n, n)
		_tri(st, p + f, q - f, p - f, n, n, n)
	return st.commit()


## Corrente: elos (anéis alongados) um depois do outro ao longo da curva, cada um girado 90°
## do anterior, numa malha só.
static func _chain_links(points: Array[Vector3], step: float) -> ArrayMesh:
	var curve := Curve3D.new()
	curve.bake_interval = 0.004
	for i: int in points.size():
		var prev: Vector3 = points[maxi(i - 1, 0)]
		var next: Vector3 = points[mini(i + 1, points.size() - 1)]
		var tan: Vector3 = (next - prev) * 0.22
		curve.add_point(points[i], -tan, tan)
	var link := TorusMesh.new()
	link.inner_radius = 0.0055
	link.outer_radius = 0.0105
	link.rings = 10
	link.ring_segments = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length: float = curve.get_baked_length()
	var count: int = int(length / step)
	for i: int in count + 1:
		var d: float = minf(i * step, length)
		var pos: Vector3 = curve.sample_baked(d)
		var ahead: Vector3 = curve.sample_baked(minf(d + 0.004, length))
		var behind: Vector3 = curve.sample_baked(maxf(d - 0.004, 0.0))
		var tangent: Vector3 = (ahead - behind).normalized()
		var side: Vector3 = tangent.cross(Vector3.UP if absf(tangent.y) < 0.9 else Vector3.BACK).normalized()
		var normal: Vector3 = side.cross(tangent).normalized()
		if i % 2 == 1:
			var t: Vector3 = side
			side = normal
			normal = -t
		# O toro da Godot fica deitado (eixo y): o eixo dele vira "normal", o comprido a tangente
		var basis := Basis(tangent * 1.45, normal, side)
		st.append_from(link, 0, Transform3D(basis, pos))
	return st.commit()


## Frente da barriga (peça "belly") na altura y, ou -1 fora dela.
static func _belly_front(y: float) -> float:
	var cy: float = 0.222
	var ry: float = 0.15 * 0.6
	var dy: float = (y - cy) / ry
	if absf(dy) >= 1.0:
		return -1.0
	return CHEST_Z - 0.04 + 0.15 * 0.55 * sqrt(1.0 - dy * dy)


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
				# No alto, o cabelo entra na curva da copa (não fura o boné e o gorro na borda de cima)
				var fit: float = SKULL_HALF + 0.004 - maxf(0.0, verts[i].y - (SKULL_TOP - 0.07)) * 0.9
				if verts[i].y > SKULL_TOP - 0.07:
					verts[i].x = clampf(verts[i].x, -fit, fit)
					verts[i].z = clampf(verts[i].z, -fit - 0.4, fit)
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
	for part: String in ["shirt", "legs", "shoes"]:
		var c: String = str(d.get(part, ""))
		if c in COLORS:
			out[part] = c
	if str(d.get("eyes", "")) in EYE_COLORS:
		out["eyes"] = str(d["eyes"])
	if str(d.get("mouth", "")) in MOUTH_COLORS:
		out["mouth"] = str(d["mouth"])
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
	for part: String in ["shirt", "legs", "shoes", "eyes", "mouth"]:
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
