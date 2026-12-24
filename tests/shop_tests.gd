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
