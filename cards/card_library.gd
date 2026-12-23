class_name CardLibrary
extends RefCounted
## Todas as cartas do jogo, lidas de cards/data/. Para criar uma carta nova,
## basta pôr um .tres na pasta.

const DIR := "res://cards/data/"

static var _cards: Dictionary = {} # id -> CardData


static func _load() -> void:
	if not _cards.is_empty():
		return
	var files: PackedStringArray = ResourceLoader.list_directory(DIR)
	files.sort()
	for f: String in files:
		if f.ends_with(".tres"):
			var c := load(DIR + f) as CardData
			if c != null and c.effect != null:
				_cards[c.id] = c


static func get_card(id: String) -> CardData:
	_load()
	return _cards.get(id)


## Ids em ordem fixa: nível em que desbloqueia, depois nome do arquivo.
static func all_ids() -> Array[String]:
	_load()
	var out: Array[String] = []
	out.assign(_cards.keys())
	out.sort_custom(func(a: String, b: String) -> bool:
		var la: int = _cards[a].unlock_level
		var lb: int = _cards[b].unlock_level
		return a < b if la == lb else la < lb)
	return out


static func unlocked_ids(level: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in all_ids():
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
		CardData.Rarity.LEGENDARY:
			return 0.04 + luck * 0.25
	return 1.0
