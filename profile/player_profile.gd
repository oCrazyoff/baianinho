class_name PlayerProfile
extends RefCounted
## Perfil local do jogador (nome, nível, moedas, personagem). Salvo em user://.

const PATH := "user://profile.cfg"

var name: String = "Jogador"
var level: int = 1
var xp: int = 0
var coins: int = 0
var character: int = 0
var top_color: int = -1
var music_volume: float = 0.7
var sfx_volume: float = 0.9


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
		p.music_volume = cfg.get_value("settings", "music_volume", p.music_volume)
		p.sfx_volume = cfg.get_value("settings", "sfx_volume", p.sfx_volume)
	return p


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "name", name)
	cfg.set_value("player", "level", level)
	cfg.set_value("player", "xp", xp)
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "character", character)
	cfg.set_value("player", "top_color", top_color)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sfx_volume", sfx_volume)
	cfg.save(PATH)


func look() -> Dictionary:
	return CharacterPresets.get_look(character, top_color)


func xp_to_next() -> int:
	return 100 + (level - 1) * 50
