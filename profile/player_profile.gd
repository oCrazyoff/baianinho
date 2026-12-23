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
var music_volume: float = 0.7
var sfx_volume: float = 0.9
var ui_volume: float = 0.9
var aim_sensitivity: float = 1.0
var cards_on: bool = true # modo Caótico (com cartas) ou Normal (só sinuca)
## Poder escolhido e os que a pessoa já conquistou (na história, derrotando quem tem).
var power: String = CardLibrary.FIRST_POWER
var won_powers: Array[String] = []
## Último mapa escolhido nas partidas rápidas.
var map: String = "neon"
var bought_maps: Array[String] = []
var runs_won: int = 0
## Próximo confronto da história (quantos já venceu, na ordem de `Story`).
var story_step: int = 0
## Quantos atos já tiveram a chegada mostrada e quantos já tiveram o final comemorado.
var story_intros: int = 0
var story_acts_done: int = 0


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
		p.music_volume = cfg.get_value("settings", "music_volume", p.music_volume)
		p.sfx_volume = cfg.get_value("settings", "sfx_volume", p.sfx_volume)
		p.ui_volume = cfg.get_value("settings", "ui_volume", p.ui_volume)
		p.aim_sensitivity = cfg.get_value("settings", "aim_sensitivity", p.aim_sensitivity)
		p.cards_on = cfg.get_value("settings", "cards_on", p.cards_on)
		p.map = cfg.get_value("player", "map", p.map)
		p.power = cfg.get_value("player", "power", p.power)
		p.won_powers.assign(cfg.get_value("player", "won_powers", []))
		if not p.has_power(p.power):
			p.power = CardLibrary.FIRST_POWER
		p.bought_maps.assign(cfg.get_value("player", "bought_maps", []))
		p.story_step = cfg.get_value("player", "story_step", p.story_step)
		p.story_intros = cfg.get_value("player", "story_intros", p.story_intros)
		p.story_acts_done = cfg.get_value("player", "story_acts_done", p.story_acts_done)
		p.runs_won = cfg.get_value("player", "runs_won", p.runs_won)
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
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.set_value("settings", "ui_volume", ui_volume)
	cfg.set_value("settings", "aim_sensitivity", aim_sensitivity)
	cfg.set_value("settings", "cards_on", cards_on)
	cfg.set_value("player", "map", map)
	cfg.set_value("player", "power", power)
	cfg.set_value("player", "won_powers", won_powers)
	cfg.set_value("player", "bought_maps", bought_maps)
	cfg.set_value("player", "runs_won", runs_won)
	cfg.set_value("player", "story_step", story_step)
	cfg.set_value("player", "story_intros", story_intros)
	cfg.set_value("player", "story_acts_done", story_acts_done)
	cfg.save(PATH)


func look() -> Dictionary:
	var l: Dictionary = CharacterPresets.get_look(character, top_color)
	if not outfit.is_empty():
		l["outfit"] = outfit.duplicate()
	return l


func xp_to_next() -> int:
	return 100 + (level - 1) * 50


## Soma moedas e XP. Devolve o que mudou, uma linha por novidade (nível, cartas e mapas novos).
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
		for id: String in CardLibrary.unlocked_ids(level):
			if CardLibrary.get_card(id).unlock_level > old_level:
				news.append("Carta nova: %s" % CardLibrary.get_card(id).title)
		for m: Dictionary in MapCatalog.MAPS:
			if int(m["level"]) > old_level and int(m["level"]) <= level and not String(m["id"]) in bought_maps:
				news.append("Mapa novo: %s" % m["name"])
	return news


func has_power(id: String) -> bool:
	return CardLibrary.is_power(id) and (Unlocks.all_open or id == CardLibrary.FIRST_POWER or id in won_powers)


## Conquistou o poder de um adversário. Devolve true se é novidade.
func win_power(id: String) -> bool:
	if not CardLibrary.is_power(id) or id == CardLibrary.FIRST_POWER or id in won_powers:
		return false
	won_powers.append(id)
	return true


## Venceu o confronto `index` da história: anda no mapa (se era o próximo) e ganha o poder do
## chefe. Devolve o id do poder, ou "" se não ganhou um novo.
func win_story(index: int) -> String:
	if index == story_step:
		story_step += 1
	var prize: String = Story.fight(index).get("power", "")
	return prize if prize != "" and win_power(prize) else ""


func has_map(id: String) -> bool:
	return Unlocks.all_open or level >= int(MapCatalog.get_map(id)["level"]) or id in bought_maps


func buy_map(id: String) -> bool:
	var price: int = int(MapCatalog.get_map(id)["price"])
	if has_map(id) or coins < price:
		return false
	coins -= price
	bought_maps.append(id)
	return true
