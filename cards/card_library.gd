class_name CardLibrary
extends RefCounted
## Todas as cartas do jogo, lidas de cards/data/. Para criar uma carta nova,
## basta pôr um .tres na pasta.

const DIR := "res://cards/data/"
## Poderes da barra: mesmos efeitos das cartas, mas não entram em baralho nenhum.
const POWER_DIR := "res://cards/powers/"
## Efeitos da mesa inteira, sem dono (o gelo da Bola de Gelo): também usam `CardData`, mas ninguém joga nem ganha.
const TABLE_DIR := "res://cards/table/"
## O poder com que todo mundo começa.
const FIRST_POWER := "master_hand"

static var _cards: Dictionary = {} # id -> CardData
static var _powers: Array[String] = []
static var _table: Array[String] = []


static func _load() -> void:
	if not _cards.is_empty():
		return
	for dir: String in [DIR, POWER_DIR, TABLE_DIR]:
		var files: PackedStringArray = ResourceLoader.list_directory(dir)
		files.sort()
		for f: String in files:
			if f.ends_with(".tres"):
				var c := load(dir + f) as CardData
				if c != null and c.effect != null:
					_cards[c.id] = c
					if dir == POWER_DIR:
						_powers.append(c.id)
					elif dir == TABLE_DIR:
						_table.append(c.id)
	_powers.sort_custom(func(a: String, b: String) -> bool: return _cards[a].unlock_level < _cards[b].unlock_level)


static func get_card(id: String) -> CardData:
	_load()
	return _cards.get(id)


## Ids em ordem fixa: nível em que desbloqueia, depois nome do arquivo.
static func all_ids() -> Array[String]:
	_load()
	var out: Array[String] = []
	for id: String in _cards:
		if not id in _powers and not id in _table:
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		var la: int = _cards[a].unlock_level
		var lb: int = _cards[b].unlock_level
		return a < b if la == lb else la < lb)
	return out


static func is_power(id: String) -> bool:
	_load()
	return id in _powers


## Os poderes, do primeiro ao último.
static func power_ids() -> Array[String]:
	_load()
	return _powers.duplicate()


static func legendary_ids() -> Array[String]:
	return all_ids().filter(func(id: String) -> bool: return is_legendary(id))


static func is_legendary(id: String) -> bool:
	return get_card(id).rarity == CardData.Rarity.LEGENDARY


## Cartas que entram em baralho e em prêmio. As lendárias ficam de fora: só saem na sorte,
## ao comprar carta (`CardPace` "legendary").
static func unlocked_ids(level: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in all_ids():
		if is_legendary(id):
			continue
		if Unlocks.all_open or get_card(id).unlock_level <= level:
			out.append(id)
	return out


## Sorteia `count` cartas diferentes de `pool`. `luck` (0..1) puxa para as raras.
static func roll(pool: Array[String], count: int, luck: float, rng: RandomNumberGenerator) -> Array[String]:
	var left: Array[String] = pool.duplicate()
	var out: Array[String] = []
	while out.size() < count and not left.is_empty():
		var total: float = 0.0
		for id: String in left:
			total += _weight(id, luck)
		var pick: float = rng.randf() * total
		var chosen: int = left.size() - 1
		for i: int in left.size():
			pick -= _weight(left[i], luck)
			if pick <= 0.0:
				chosen = i
				break
		out.append(left[chosen])
		left.remove_at(chosen)
	return out


static func _weight(id: String, luck: float) -> float:
	match get_card(id).rarity:
		CardData.Rarity.RARE:
			return 0.5 + luck * 0.6
		CardData.Rarity.EPIC:
			return 0.18 + luck * 0.7
	return 1.0
