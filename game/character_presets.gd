class_name CharacterPresets
extends RefCounted
## Personagens para escolher: modelos prontos da Kenney "Mini Characters" (CC0).
## `model` é o sufixo do arquivo assets/characters/mini/character-<model>.glb.

const PRESETS: Array[Dictionary] = [
	{"name": "Caio", "model": "male-a"},
	{"name": "Rubi", "model": "female-b"},
	{"name": "Duda", "model": "female-a"},
	{"name": "Beto", "model": "male-b"},
	{"name": "Lia", "model": "female-c"},
	{"name": "Téo", "model": "male-c"},
	{"name": "Nina", "model": "female-d"},
	{"name": "Davi", "model": "male-d"},
	{"name": "Mel", "model": "female-e"},
	{"name": "Juca", "model": "male-e"},
	{"name": "Fefa", "model": "female-f"},
	{"name": "Gui", "model": "male-f"},
	{"name": "Zeca", "model": "male-g"},
]


static func get_look(index: int, _top_color: int = -1) -> Dictionary:
	return PRESETS[clampi(index, 0, PRESETS.size() - 1)].duplicate()


## Os outros personagens, na ordem em que entram como adversários e parceiros.
static func others(mine: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in PRESETS.size():
		if i != mine:
			out.append(i)
	return out


## Aparência de um adversário que não pode ser igual à do jogador.
static func rival_look(index: int, mine: int) -> Dictionary:
	return get_look(index if index != mine else (index + 6) % PRESETS.size())
