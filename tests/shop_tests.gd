class_name ShopTests
extends RefCounted
## Testes da loja (chamados pelo run_tests.gd).


static func catalog() -> String:
	var ids: Dictionary = {}
	for it: Dictionary in ShopCatalog.ITEMS:
		if ids.has(it["id"]) or int(it["price"]) <= 0 or it["name"] == "" or it["about"] == "":
			return "item repetido ou incompleto: %s" % it["id"]
		ids[it["id"]] = true
		if not Story.PEOPLE.has(it["owner"]) or ShopCatalog.fight_of(it["owner"]) >= Story.total():
			return "%s é de quem não se enfrenta" % it["id"]
		if it["type"] != ShopCatalog.PART and not ShopCatalog.is_made(it):
			return "%s não tem desenho" % it["id"]
	for id: String in CueModels.SKINS.keys() + TableSkins.SKINS.keys():
		if id != "" and not ids.has(id):
			return "%s não está à venda" % id
	# Em todo ato aberto, cada adversário deixa alguma coisa, e o primeiro item sai logo
	for i: int in Story.playable():
		for who: String in Story.fight(i)["rivals"]:
			if not ShopCatalog.on_display().any(func(it: Dictionary) -> bool: return it["owner"] == who):
				return "%s não tem nada na loja" % who
	# Vencer cada confronto abre exatamente os itens de quem estava nele
	var p := PlayerProfile.new()
	for i: int in Story.playable():
		var had: Array[String] = p.new_items()
		p.win_story(i)
		for it: Dictionary in ShopCatalog.on_display():
			if (it["id"] in p.new_items() and not it["id"] in had) != (it["owner"] in Story.fight(i)["rivals"]):
				return "%s abriu na hora errada (confronto %d)" % [it["id"], i]
	for it: Dictionary in ShopCatalog.on_display():
		if ShopCatalog.fight_of(it["owner"]) >= Story.playable():
			return "%s é de um ato fechado" % it["id"]
	return "" if ShopCatalog.find("pen_ear")["price"] <= 100 else "o primeiro item custa mais de duas vitórias"


static func buying() -> String:
	var p := PlayerProfile.new()
	p.coins = 1000
	if p.buy_item("apron") or p.owns("apron") or p.coins != 1000:
		return "comprou antes de vencer o dono"
	if not p.owns("straw_hat") or not p.owns(""):
		return "peça livre ficou trancada"
	p.win_story(0)
	if not "apron" in p.new_items() or "towel" in p.new_items():
		return "novidades erradas: %s" % [p.new_items()]
	p.coins = 119
	if p.buy_item("apron") or p.coins != 119:
		return "comprou sem ter moedas"
	p.coins = 130
	if not p.buy_item("apron") or p.coins != 10 or p.buy_item("apron") or p.coins != 10:
		return "cobrou errado"
	p.wear(ShopCatalog.find("apron"), true)
	p.wear(ShopCatalog.find("cue_beto"), true) # não comprou
	if p.outfit != {"top": "apron"} or not p.is_wearing(ShopCatalog.find("apron")):
		return "vestiu errado: %s" % p.outfit
	p.wear(ShopCatalog.find("apron"), false)
	return "" if p.outfit.is_empty() and not p.buy_item("nada") else "não tirou a peça"


static func old_save() -> String:
	var p := PlayerProfile.new()
	p.outfit = {"hat": "cap_back", "neck": "chain", "shirt": "e23b3b"}
	p.keep_worn_items()
	if p.owned_items != (["cap_back"] as Array[String]):
		return "ficou com %s" % [p.owned_items]
	# As peças dos Atos 4 e 5 eram livres: quem usava volta para o visual comum
	p.outfit = {"skin": "void", "aura": "halo_rings", "hat": "horns", "top": "gi", "neck": "chain", "hair": "gray", "cue": "cue_ze"}
	p.keep_worn_items()
	if p.outfit != {"top": "gi", "neck": "chain", "hair": "gray", "cue": "cue_ze"}:
		return "a roupa ficou %s" % p.outfit
	return "" if p.owned_items == (["cap_back", "gi", "cue_ze"] as Array[String]) else "ficou com %s" % [p.owned_items]


## Toda peça de adversário tem de estar no catálogo; livre, só o que está nesta lista.
static func free_parts() -> String:
	var free: Array[String] = ["straw_hat", "cap", "beanie", "top_hat", "cowboy", "crown", "headband", "glasses", "sunglasses",
		"mustache", "beard", "bow_tie", "chain", "scarf", "belly"]
	for slot: String in CharacterKit.OUTFIT_SLOTS:
		for id: String in CharacterKit.OUTFIT_SLOTS[slot]:
			if id != "" and ShopCatalog.find(id).is_empty() != (id in free):
				return "%s devia estar %s" % [id, "livre" if id in free else "no catálogo"]
	var p := PlayerProfile.new()
	p.story_step = Story.playable()
	p.coins = 99999
	for id: String in ["void", "halo_rings", "horns"]:
		var it: Dictionary = ShopCatalog.find(id)
		if p.owns(id) or p.buy_item(id) or it in ShopCatalog.on_display() or it in ShopCatalog.on_display("", ShopCatalog.fight_of(it["owner"])):
			return "%s apareceu antes da hora" % id
		p.story_step = ShopCatalog.fight_of(it["owner"]) + 1
		if not p.buy_item(id):
			return "%s não liberou ao vencer o dono" % id
		p.story_step = Story.playable()
	return ""


static func rival_cues() -> String:
	for id: String in Story.PEOPLE:
		var look: Dictionary = Story.look_of(id, 0)
		var cue: String = (look.get("outfit", {}) as Dictionary).get("cue", "")
		if cue != ShopCatalog.cue_of(id):
			return "%s com o taco %s" % [id, cue]
	return "" if ShopCatalog.cue_of("ze") == "cue_ze" and not Story.PEOPLE["ze"]["outfit"].has("cue") else "mexeu nos dados da história"


static func rival_tables() -> String:
	for i: int in Story.first_of(3): # o Ato 3 já tem as mesas, mesmo fechado
		var table: Dictionary = ShopCatalog.find(Story.table_of(i))
		if table.is_empty() or not table["owner"] in Story.fight(i)["rivals"]:
			return "o confronto %d não é na mesa do adversário: %s" % [i, Story.table_of(i)]
	return "" if Story.table_of(Story.first_of(2) - 1) == "table_rex" else "a final não é na Mesa dos Campeões"


static func online() -> String:
	var o: Dictionary = CharacterKit.sanitize({"cue": "cue_ze", "table": "table_ze", "hat": "cap"})
	if o != {"cue": "cue_ze", "table": "table_ze", "hat": "cap"}:
		return "a roupa perdeu o taco ou a mesa: %s" % o
	if CharacterKit.sanitize({"cue": "../x", "table": 7}) != {}:
		return "aceitou um taco que não existe"
	var main: GDScript = load("res://game/main.gd")
	var host: Dictionary = {"seat": 1, "outfit": {"table": "table_ze"}}
	var guest: Dictionary = {"seat": 2, "outfit": {"table": "table_beto"}}
	if main.call("_shared_table", [guest, host]) != "table_ze":
		return "não valeu a mesa de quem criou a sala"
	if main.call("_shared_table", [guest, {"seat": 1, "outfit": {}}]) != "":
		return "quem criou a sala joga na mesa comum"
	return "" if main.call("_shared_table", [guest, {"seat": 0}]) == "table_beto" else "sem quem criou, vale a do primeiro"


## Personagens da história no Personalizar: trancados até vencer, prontos (só taco e mesa são
## seus), e escolher um não dá as peças dele de graça nem apaga o personagem montado.
static func heroes() -> String:
	var list: Array[String] = PlayerProfile.heroes()
	if list.is_empty() or list[0] != Story.fight(0)["rivals"][0]:
		return "a lista começa errado: %s" % [list]
	for id: String in list:
		if ShopCatalog.fight_of(id) >= Story.playable():
			return "%s é de um ato fechado" % id
	var p := PlayerProfile.new()
	p.character = 4
	p.outfit = {"shirt": "e23b3b", "hat": "cap", "cue": "cue_beto"}
	var mine: Dictionary = p.look()
	var first: String = list[0]
	p.hero = first
	if p.hero_ready() or p.look() != mine:
		return "personagem trancado foi usado"
	p.story_step = ShopCatalog.fight_of(first) + 1
	if not p.hero_ready():
		return "vencido e não liberou"
	var worn: Dictionary = p.worn_outfit()
	if worn.get("cue", "") != "cue_beto" or worn.has("hat") and worn["hat"] == "cap":
		return "a roupa do personagem ficou %s" % worn
	if p.worn_character() != int(Story.PEOPLE[first]["look"]):
		return "corpo errado"
	var hero_parts: Array = (Story.PEOPLE[first].get("outfit", {}) as Dictionary).values()
	p.keep_worn_items()
	for id: Variant in hero_parts:
		if str(id) in p.owned_items:
			return "ganhou %s de graça" % id
	p.hero = ""
	return "" if p.look() == mine else "perdeu o personagem montado"


## Personalizar: cada quadro dos Acessórios veste a própria peça, com o próprio nome, e nunca
## troca o corpo (a Barriga e a Lâmina viravam "Corpo 1" e trocavam o corpo).
static func inventory_taps() -> String:
	var owns_all := func(_id: String) -> bool: return true
	var owns_none := func(_id: String) -> bool: return false
	var start: Dictionary = {"head": "male-b"}
	for slot: String in CharacterKit.OUTFIT_SLOTS:
		for id: String in CharacterKit.OUTFIT_SLOTS[slot]:
			if id == "":
				continue
			var r: Dictionary = Hud.tile_change(slot, id, 4, start, owns_all)
			if r["shop"] or int(r["character"]) != 4 or str(r["outfit"].get(slot, "")) != id or str(r["outfit"].get("head", "")) != "male-b":
				return "%s/%s vestiu errado: %s" % [slot, id, r]
			var off: Dictionary = Hud.tile_change(slot, id, 4, r["outfit"], owns_all)
			if (off["outfit"] as Dictionary).has(slot):
				return "%s/%s: clicar de novo não tirou" % [slot, id]
			if Hud.tile_name(slot, id).begins_with("Roupa ") or Hud.tile_name(slot, id).begins_with("Cabeça "):
				return "%s/%s com nome de corpo: %s" % [slot, id, Hud.tile_name(slot, id)]
			if not Hud.tile_change(slot, id, 4, start, owns_none)["shop"]:
				return "%s/%s sem comprar não levou à loja" % [slot, id]
	var b: Dictionary = Hud.tile_change("@body", "2", 4, start, owns_none)
	if int(b["character"]) != 2 or str(b["outfit"].get("head", "")) != "male-b":
		return "roupa não trocou só o corpo: %s" % b
	return ""


## Cores novas (olhos, boca, tênis): o perfil guarda só as da lista, a receita leva todas e o
## que já estava salvo continua igual. Na aba Cores o boneco grande tira chapéu e óculos.
static func color_keys() -> String:
	var old: Dictionary = {"head": "female-f", "shirt": "e23b3b", "hair": "blue", "hat": "cap", "face": "sunglasses"}
	if CharacterKit.sanitize(old) != old:
		return "roupa salva antes mudou: %s" % CharacterKit.sanitize(old)
	var o: Dictionary = CharacterKit.sanitize({"eyes": "3fbf6a", "mouth": "e23b3b", "shoes": "3b6fe2"})
	if o.size() != 3:
		return "cores novas não ficaram: %s" % o
	var bad: Dictionary = CharacterKit.sanitize({"eyes": "123456", "mouth": "zz", "shoes": "fff"})
	if not bad.is_empty():
		return "cor fora da lista passou: %s" % bad
	var r: Dictionary = CharacterKit.recipe(o)
	for k: String in ["eyes", "mouth", "shoes"]:
		if not r.get(k) is Color:
			return "receita sem %s" % k
	var look: Dictionary = {"model": "male-a", "outfit": old.duplicate()}
	var hair: Dictionary = Hud.preview_without(look, "hair")
	if hair["outfit"].has("hat") or not hair["outfit"].has("face"):
		return "cabelo: a prévia devia tirar só o chapéu"
	var eyes: Dictionary = Hud.preview_without(look, "eyes")
	if eyes["outfit"].has("face"):
		return "olhos: a prévia devia tirar os óculos"
	if not look["outfit"].has("hat"):
		return "a prévia mexeu na roupa de verdade"
	return ""


## A cor da blusa e da calça pinta só a roupa, com qualquer pele: com a pele do mesmo verde da
## camisa original, os braços e as mãos ficavam da cor da blusa.
static func skin_keeps_color() -> String:
	for i: int in CharacterPresets.PRESETS.size():
		var plain: int = _painted(i, "")
		if plain == 0:
			return "Roupa %d: a blusa não pintou nada" % (i + 1)
		for tone: String in CharacterKit.SKIN_TONES:
			if _painted(i, tone) != plain:
				return "Roupa %d com pele %s: pintou %d em vez de %d" % [i + 1, tone, _painted(i, tone), plain]
	return ""


## Quantos cantos de triângulo do corpo levam a cor da blusa.
static func _painted(preset: int, tone: String) -> int:
	var o: Dictionary = {"shirt": "ffd23f", "legs": "e23b3b"}
	if tone != "":
		o["skin_tone"] = tone
	var ch := ChibiCharacter.new({"model": CharacterPresets.PRESETS[preset]["model"], "outfit": o})
	ch.rebuild()
	var n: int = 0
	for mi: MeshInstance3D in ch.find_children("body*", "MeshInstance3D", true, false):
		var colors: Variant = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		if colors is PackedColorArray:
			for c: Color in colors:
				n += int(c.r > 0.5)
	ch.free()
	return n


## A cor dos olhos pega só os olhos (pedido do dono: pegava a ponta da franja, o bigode e o
## tapa-olho) e a do tênis deixa o solado branco, nas 13 cabeças e nos 13 corpos.
static func eyes_and_soles() -> String:
	for i: int in CharacterPresets.PRESETS.size():
		var ch := ChibiCharacter.new({"model": CharacterPresets.PRESETS[i]["model"], "outfit": {"eyes": "3fbf6a", "shoes": "3b6fe2"}})
		ch.rebuild()
		var eyes: int = 0
		var shoes: int = 0
		var soles: int = 0
		var wrong: String = ""
		for mi: MeshInstance3D in ch.find_children("*", "MeshInstance3D", true, false):
			if mi.mesh == null or mi.mesh.get_surface_count() == 0:
				continue
			var a: Array = mi.mesh.surface_get_arrays(0)
			if not a[Mesh.ARRAY_COLOR] is PackedColorArray:
				continue
			var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for v: int in colors.size():
				var region: float = colors[v].a
				if absf(region - CharacterKit.REGION_EYES) < 0.02:
					eyes += 1
					if vs[v].y > CharacterKit.EYES_TOP or vs[v].y < CharacterKit.EYES_BOTTOM:
						wrong = "olho fora do lugar, na altura %.3f" % vs[v].y
				elif absf(region - CharacterKit.REGION_SHOES) < 0.02:
					shoes += 1
				elif absf(region - CharacterKit.REGION_SOLE) < 0.02:
					soles += 1
		ch.free()
		if wrong != "":
			return "Cabeça %d: %s" % [i + 1, wrong]
		if eyes == 0 or shoes == 0 or soles == 0:
			return "Personagem %d: olhos %d, tênis %d, solado %d" % [i + 1, eyes, shoes, soles]
	return ""
