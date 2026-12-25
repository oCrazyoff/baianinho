class_name PlayerProfile
extends RefCounted
## Perfil local do jogador (nome, nível, moedas, personagem). Salvo em user://.

const PATH := "user://profile.cfg"

## false nas ferramentas de teste: nada é gravado no aparelho.
static var persist: bool = true

var name: String = "Jogador"
var level: int = 1
var xp: int = 0
var coins: int = 0
var character: int = 0
var top_color: int = -1
## Roupa e peças escolhidas (CharacterKit.sanitize): cabeça, cores e acessórios.
var outfit: Dictionary = {}
## Personagem da história com que joga (id de Story.PEOPLE), ou "" para o montado acima. Com
## ele, só o taco e a mesa são seus (HERO_KEEPS); o resto fica como na história.
var hero: String = ""
const HERO_KEEPS: Array[String] = ["cue", "table"]
var music_volume: float = 0.7
var sfx_volume: float = 0.9
var ui_volume: float = 0.9
var aim_sensitivity: float = 1.0
var cards_on: bool = true # modo Caótico (com cartas) ou Normal (só sinuca)
## Poder escolhido. Quais dá para escolher sai de `story_step` (veja `powers`).
var power: String = CardLibrary.FIRST_POWER
## Último mapa escolhido nas partidas rápidas.
var map: String = "neon"
var bought_maps: Array[String] = []
## O que já comprou na loja (ids do ShopCatalog) e o que já viu lá, para o aviso de novidade.
var owned_items: Array[String] = []
var seen_items: Array[String] = []
var runs_won: int = 0
## Próximo confronto da história (quantos já venceu, na ordem de `Story`).
var story_step: int = 0
## Quantos atos já tiveram a chegada mostrada e quantos já tiveram o final comemorado.
var story_intros: int = 0
var story_acts_done: int = 0
## Até que ato o fecho ("outro") já foi contado.
var story_outros: int = 0
## O deck que você montou (`Deck`), usado em toda partida com cartas.
var deck: Array[String] = Deck.BASE.duplicate()
## O deck e o poder do online, enquanto lá tudo está liberado (`Unlocks.online_open`). Quem usa passa por
## `deck_in` e `power_in`, que sabem quando os dois são os mesmos da história.
var online_deck: Array[String] = Deck.BASE.duplicate()
var online_power: String = CardLibrary.FIRST_POWER
## Usar o mesmo deck e o mesmo poder na história, no Solo e no online (pedido do dono). É um terceiro deck, só com
## o que a história liberou: os outros dois ficam guardados e voltam ao desligar.
var one_deck: bool = false
var shared_deck: Array[String] = []
var shared_power: String = ""
## Até que vitória as cartas novas já foram anunciadas no mapa e já foram vistas na tela do deck.
var cards_told: int = 0
var cards_seen: int = 0
## Vitórias, bolas, cartas usadas... (a tela é `ui/profile_screen.gd`)
var stats: PlayerStats = PlayerStats.unpack({})
## Conquistas entregues (id -> dia) e o título escolhido (id de `Titles`; "" = o da reputação, sempre o maior).
var achievements: Dictionary = {}
var title: String = ""
## O último nível de `Reputation` já avisado e quantas novidades ainda não foram vistas no perfil.
var reputation_seen: int = 0
var awards_unseen: int = 0


static func load_or_create() -> PlayerProfile:
	var p := PlayerProfile.new()
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		p.name = cfg.get_value("player", "name", p.name)
		p.level = cfg.get_value("player", "level", p.level)
		p.xp = cfg.get_value("player", "xp", p.xp)
		p.coins = cfg.get_value("player", "coins", p.coins)
		p.character = cfg.get_value("player", "character", p.character)
		p.top_color = cfg.get_value("player", "top_color", p.top_color)
		p.outfit = CharacterKit.sanitize(cfg.get_value("player", "outfit", {}))
		p.hero = str(cfg.get_value("player", "hero", ""))
		p.music_volume = cfg.get_value("settings", "music_volume", p.music_volume)
		p.sfx_volume = cfg.get_value("settings", "sfx_volume", p.sfx_volume)
		p.ui_volume = cfg.get_value("settings", "ui_volume", p.ui_volume)
		p.aim_sensitivity = cfg.get_value("settings", "aim_sensitivity", p.aim_sensitivity)
		p.cards_on = cfg.get_value("settings", "cards_on", p.cards_on)
		p.map = cfg.get_value("player", "map", p.map)
		p.power = cfg.get_value("player", "power", p.power)
		p.bought_maps.assign(cfg.get_value("player", "bought_maps", []))
		p.story_step = cfg.get_value("player", "story_step", p.story_step)
		if not p.has_power(p.power):
			p.power = CardLibrary.FIRST_POWER # escolhido quando todos estavam liberados
		p.seen_items.assign(cfg.get_value("player", "seen_items", []))
		if cfg.has_section_key("player", "owned_items"):
			p.owned_items.assign(cfg.get_value("player", "owned_items"))
		p.keep_worn_items()
		p.story_intros = cfg.get_value("player", "story_intros", p.story_intros)
		p.story_acts_done = cfg.get_value("player", "story_acts_done", p.story_acts_done)
		p.story_outros = cfg.get_value("player", "story_outros", p.story_outros)
		p.runs_won = cfg.get_value("player", "runs_won", p.runs_won)
		p.deck = Deck.clean(cfg.get_value("player", "deck", Deck.BASE), p.cards())
		# Quem ainda não montou o do online começa com o que já usava
		p.online_deck = Deck.clean(cfg.get_value("player", "online_deck", p.deck), Story.cards_at(Story.total()))
		p.online_power = cfg.get_value("player", "online_power", p.power)
		if not CardLibrary.is_power(p.online_power):
			p.online_power = CardLibrary.FIRST_POWER
		p.one_deck = cfg.get_value("player", "one_deck", false)
		p.shared_deck = Deck.clean(cfg.get_value("player", "shared_deck", []), p.cards())
		p.shared_power = cfg.get_value("player", "shared_power", "")
		if p.shared_power != "" and not p.has_power(p.shared_power):
			p.shared_power = CardLibrary.FIRST_POWER
		p.cards_told = cfg.get_value("player", "cards_told", p.cards_told)
		p.cards_seen = cfg.get_value("player", "cards_seen", p.cards_seen)
		p.stats = PlayerStats.unpack(cfg.get_value("stats", "all", {}))
		p.achievements = cfg.get_value("stats", "achievements", {})
		p.title = cfg.get_value("stats", "title", "")
		p.reputation_seen = cfg.get_value("stats", "reputation_seen", 0)
		p.awards_unseen = cfg.get_value("stats", "awards_unseen", 0)
	return p


func save() -> void:
	if not persist:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", name)
	cfg.set_value("player", "level", level)
	cfg.set_value("player", "xp", xp)
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "character", character)
	cfg.set_value("player", "top_color", top_color)
	cfg.set_value("player", "outfit", outfit)
	cfg.set_value("player", "hero", hero)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "ui_volume", ui_volume)
	cfg.set_value("settings", "aim_sensitivity", aim_sensitivity)
	cfg.set_value("settings", "cards_on", cards_on)
	cfg.set_value("player", "map", map)
	cfg.set_value("player", "power", power)
	cfg.set_value("player", "bought_maps", bought_maps)
	cfg.set_value("player", "owned_items", owned_items)
	cfg.set_value("player", "seen_items", seen_items)
	cfg.set_value("player", "runs_won", runs_won)
	cfg.set_value("player", "story_step", story_step)
	cfg.set_value("player", "story_intros", story_intros)
	cfg.set_value("player", "story_acts_done", story_acts_done)
	cfg.set_value("player", "story_outros", story_outros)
	cfg.set_value("player", "deck", deck)
	cfg.set_value("player", "online_deck", online_deck)
	cfg.set_value("player", "online_power", online_power)
	cfg.set_value("player", "one_deck", one_deck)
	cfg.set_value("player", "shared_deck", shared_deck)
	cfg.set_value("player", "shared_power", shared_power)
	cfg.set_value("player", "cards_told", cards_told)
	cfg.set_value("player", "cards_seen", cards_seen)
	cfg.set_value("stats", "all", stats.pack())
	cfg.set_value("stats", "achievements", achievements)
	cfg.set_value("stats", "title", title)
	cfg.set_value("stats", "reputation_seen", reputation_seen)
	cfg.set_value("stats", "awards_unseen", awards_unseen)
	cfg.save(PATH)


func look() -> Dictionary:
	return hero_look(hero) if hero_ready() else custom_look()


## O personagem que a pessoa montou (corpo, cabeça, roupa e peças).
func custom_look() -> Dictionary:
	var l: Dictionary = CharacterPresets.get_look(character, top_color)
	if not outfit.is_empty():
		l["outfit"] = outfit.duplicate()
	return l


## Personagens da história que aparecem na aba Personagens: os rivais dos atos abertos, na
## ordem em que se enfrenta (pedido do dono). Cada um abre quando é vencido.
static func heroes() -> Array[String]:
	var list: Array[String] = []
	for i: int in Story.playable():
		for id: String in Story.fight(i)["rivals"]:
			if not id in list:
				list.append(id)
	return list


func hero_open(id: String) -> bool:
	return Story.PEOPLE.has(id) and ShopCatalog.fight_of(id) < mini(story_step, Story.playable())


## Está jogando com um personagem da história (e ele continua liberado)?
func hero_ready() -> bool:
	return hero != "" and hero_open(hero)


## A aparência pronta do personagem da história. Dele mesmo só não vêm o taco e a mesa,
## que continuam os seus (o taco dele é vendido na loja).
func hero_look(id: String) -> Dictionary:
	var p: Dictionary = Story.PEOPLE[id]
	var o: Dictionary = (p.get("outfit", {}) as Dictionary).duplicate()
	for slot: String in HERO_KEEPS:
		if outfit.has(slot):
			o[slot] = outfit[slot]
	return CharacterKit.look_for(int(p["look"]), o)


## O que vai para a partida e para o online: o personagem da história ou o montado.
func worn_character() -> int:
	return int(Story.PEOPLE[hero]["look"]) if hero_ready() else character


func worn_outfit() -> Dictionary:
	return (look().get("outfit", {}) as Dictionary).duplicate()


func xp_to_next() -> int:
	return 100 + (level - 1) * 50


## Soma moedas e XP. Devolve o que mudou, uma linha por novidade (nível e mapas novos).
func add_rewards(p_coins: int, p_xp: int) -> PackedStringArray:
	var news: PackedStringArray = []
	var old_level: int = level
	coins += p_coins
	xp += p_xp
	while xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
	if level > old_level:
		news.append("Subiu para o nível %d!" % level)
		if Unlocks.all_open:
			return news
		for m: Dictionary in MapCatalog.MAPS:
			if int(m["level"]) > old_level and int(m["level"]) <= level and not String(m["id"]) in bought_maps:
				news.append("Mapa novo: %s" % m["name"])
	return news


## O online tem deck e poder próprios?
func split_online(online: bool) -> bool:
	return online and Unlocks.online_open and not one_deck


## Está valendo o deck único?
func shares_deck() -> bool:
	return one_deck and Unlocks.online_open


## Liga ou desliga o deck único. Na primeira vez, ele começa igual ao da história.
func set_one_deck(on: bool) -> void:
	if on and shared_power == "":
		shared_deck = deck.duplicate()
		shared_power = power
	one_deck = on


## Até que vitória da história conta para liberar cartas e poderes. É o que o jogo diz a quem hospeda
## a sala, então vale também com quem está numa versão que ainda confere pela história.
func unlock_step(online: bool = false) -> int:
	return Story.total() if online and Unlocks.online_open else story_step


## Os poderes que dá para usar: o primeiro e os dos chefes da história já vencidos (pedido do dono:
## ao contrário dos mapas, isto vale já antes da 1.0). No online, veja `Unlocks.online_open`.
func powers(online: bool = false) -> Array[String]:
	return Story.powers_at(Story.total() if split_online(online) else story_step)


func has_power(id: String, online: bool = false) -> bool:
	return id in powers(online)


func power_in(online: bool) -> String:
	return shared_power if shares_deck() else online_power if split_online(online) else power


func set_power(id: String, online: bool) -> void:
	if shares_deck():
		shared_power = id
	elif split_online(online):
		online_power = id
	else:
		power = id


## O próprio deck, não uma cópia: a tela mexe nele direto.
func deck_in(online: bool) -> Array[String]:
	return shared_deck if shares_deck() else online_deck if split_online(online) else deck


## Venceu o confronto `index` da história: anda no mapa (se era o próximo) e ganha o poder do
## chefe. Devolve o id do poder, ou "" se não ganhou um novo.
func win_story(index: int) -> String:
	if index != story_step:
		return ""
	story_step += 1
	return Story.fight(index).get("power", "")


## As cartas que dá para pôr no deck: as base e as dos adversários vencidos.
func cards(online: bool = false) -> Array[String]:
	return Story.cards_at(Story.total() if split_online(online) else story_step)


## As que ainda não viu na tela do deck.
func new_cards() -> Array[String]:
	return cards().slice(Story.cards_at(cards_seen).size())


func has_map(id: String) -> bool:
	return Unlocks.all_open or level >= int(MapCatalog.get_map(id)["level"]) or id in bought_maps


func buy_map(id: String) -> bool:
	var price: int = int(MapCatalog.get_map(id)["price"])
	if has_map(id) or coins < price:
		return false
	coins -= price
	bought_maps.append(id)
	return true


# --- loja ------------------------------------------------------------------------

## Dá para usar? Peça que não está na loja é livre.
func owns(id: String) -> bool:
	return id in owned_items or ShopCatalog.find(id).is_empty()


## Quem já usava uma peça de quando ela era livre fica com ela, se for dos Atos 1 a 3. As dos
## Atos 4 e 5 (chifres, anéis e Vazio) saem do corpo: ninguém venceu os donos ainda.
func keep_worn_items() -> void:
	for slot: String in outfit.keys():
		var id: String = str(outfit[slot])
		if owns(id):
			continue
		if ShopCatalog.fight_of(ShopCatalog.find(id)["owner"]) < Story.first_of(3):
			owned_items.append(id)
		else:
			outfit.erase(slot)


func buy_item(id: String) -> bool:
	var it: Dictionary = ShopCatalog.find(id)
	if it.is_empty() or id in owned_items or not ShopCatalog.is_open(it, story_step) or coins < int(it["price"]):
		return false
	coins -= int(it["price"])
	owned_items.append(id)
	return true


func is_wearing(it: Dictionary) -> bool:
	return str(outfit.get(ShopCatalog.slot_of(it), "")) == it["id"]


## Põe (ou tira) um item que já é seu.
func wear(it: Dictionary, on: bool) -> void:
	if on and owns(it["id"]):
		outfit[ShopCatalog.slot_of(it)] = it["id"]
	elif not on:
		outfit.erase(ShopCatalog.slot_of(it))
	outfit = CharacterKit.sanitize(outfit)


## Itens já liberados que a pessoa ainda não viu na loja.
func new_items() -> Array[String]:
	var out: Array[String] = []
	for it: Dictionary in ShopCatalog.on_display():
		if ShopCatalog.is_open(it, story_step) and not it["id"] in owned_items and not it["id"] in seen_items:
			out.append(it["id"])
	return out
