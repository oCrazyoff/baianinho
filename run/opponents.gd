class_name Opponents
extends RefCounted
## Adversários da jornada. Cada um tem um baralho e uma mania (regra especial).
## `act` é o capítulo dentro da campanha (`campaign`, sem ela é a Jornada).
## `power` é o poder da barra dele (sem o campo, é o primeiro).
## `level`: 0 = comum, 1 = casca-grossa (mais difícil, prêmio melhor), 2 = chefe.

## Manias: o que muda na partida contra ele.
const TRAITS: Dictionary = {
	"none": {"title": "Sem mania", "desc": "Joga limpo, só na técnica."},
	"stuffed_hand": {"title": "Mão Cheia", "desc": "Começa com 2 cartas a mais.", "perks": {"hand": 2}},
	"chalk_rich": {"title": "Bolso de Giz", "desc": "Ganha o dobro de giz por vez.", "perks": {"chalk_gain": 1}},
	"ice": {"title": "Noite Gelada", "desc": "A mesa fica de gelo a partida toda.", "table_card": "ice_table"},
	"lid": {"title": "Dono da Mesa", "desc": "Sua melhor caçapa está sempre fechada.", "player_card": "blocked_pocket"},
	"nerves": {"title": "Olhar que Gela", "desc": "Sua mira treme a partida toda.", "player_card": "shaky_hand"},
}

static var ALL: Array[Dictionary] = [
	# Ato 1: Salão Neon
	{"id": "caio", "name": "Caio Calouro", "look": 0, "act": 0, "level": 0, "difficulty": 0, "trait": "none", "deck": ["shaky_hand", "extra_chalk", "shaky_hand", "long_aim", "blocked_pocket"]},
	{"id": "lia", "name": "Lia Ligeira", "look": 4, "act": 0, "level": 0, "difficulty": 0, "trait": "none", "deck": ["one_eye", "extra_chalk", "long_aim", "double_shot", "shaky_hand"]},
	{"id": "beto", "name": "Beto Manha", "look": 3, "act": 0, "level": 1, "difficulty": 0, "trait": "stuffed_hand", "deck": ["one_eye", "blocked_pocket", "shaky_hand", "extra_chalk", "inverted_cue", "long_aim"]},
	{"id": "duda", "power": "heist", "name": "Duda do Giz", "look": 2, "act": 0, "level": 1, "difficulty": 0, "trait": "chalk_rich", "deck": ["double_shot", "one_eye", "long_aim", "blocked_pocket", "inverted_cue"]},
	{"id": "rubi", "power": "curse", "name": "Rubi Neon", "look": 1, "act": 0, "level": 2, "difficulty": 1, "trait": "stuffed_hand", "deck": ["inverted_cue", "one_eye", "double_shot", "extra_chalk", "shaky_hand", "long_aim", "blocked_pocket"]},
	# Ato 2: Praia
	{"id": "teo", "name": "Téo Maré", "look": 5, "act": 1, "level": 0, "difficulty": 1, "trait": "none", "deck": ["long_aim", "one_eye", "extra_chalk", "explosive_ball", "shaky_hand"]},
	{"id": "mel", "name": "Mel Brisa", "look": 8, "act": 1, "level": 0, "difficulty": 1, "trait": "none", "deck": ["blocked_pocket", "double_shot", "extra_chalk", "shaky_hand", "greedy_pockets"]},
	{"id": "gui", "name": "Gui Picolé", "look": 11, "act": 1, "level": 1, "difficulty": 1, "trait": "ice", "deck": ["one_eye", "long_aim", "inverted_cue", "extra_chalk", "double_shot"]},
	{"id": "fefa", "name": "Fefa Trovão", "look": 10, "act": 1, "level": 1, "difficulty": 1, "trait": "chalk_rich", "deck": ["explosive_ball", "inverted_cue", "greedy_pockets", "one_eye", "shaky_hand"]},
	{"id": "davi", "power": "whirlpool", "name": "Capitão Davi", "look": 7, "act": 1, "level": 2, "difficulty": 1, "trait": "lid", "deck": ["inverted_cue", "one_eye", "double_shot", "greedy_pockets", "extra_chalk", "shaky_hand", "light_fingers"]},
	# Ato 3: Chalé
	{"id": "nina", "name": "Nina Lareira", "look": 6, "act": 2, "level": 0, "difficulty": 1, "trait": "stuffed_hand", "deck": ["one_eye", "double_shot", "greedy_pockets", "shaky_hand", "extra_chalk"]},
	{"id": "juca", "name": "Juca Lenha", "look": 9, "act": 2, "level": 0, "difficulty": 1, "trait": "chalk_rich", "deck": ["explosive_ball", "inverted_cue", "blocked_pocket", "bribed_referee", "long_aim"]},
	{"id": "zeca", "power": "samurai_cut", "name": "Zeca Veterano", "look": 12, "act": 2, "level": 1, "difficulty": 2, "trait": "none", "deck": ["inverted_cue", "double_shot", "bribed_referee", "one_eye", "extra_chalk"]},
	{"id": "lia2", "name": "Lia Nevasca", "look": 4, "act": 2, "level": 1, "difficulty": 2, "trait": "ice", "deck": ["one_eye", "light_fingers", "greedy_pockets", "shaky_hand", "extra_chalk"]},
	{"id": "rei", "power": "hellfire", "name": "O Rei da Mesa", "look": 12, "act": 2, "level": 2, "difficulty": 2, "trait": "nerves", "deck": ["inverted_cue", "double_shot", "light_fingers", "one_eye", "greedy_pockets", "bribed_referee", "extra_chalk", "card_up_sleeve"]},
]


static func get_opponent(id: String) -> Dictionary:
	for o: Dictionary in ALL:
		if o["id"] == id:
			return o
	return {}


static func pick(act: int, level: int, rng: RandomNumberGenerator, avoid: Array[String] = [], campaign: String = Campaign.DEFAULT) -> String:
	var ids: Array[String] = []
	for o: Dictionary in ALL:
		if o.get("campaign", Campaign.DEFAULT) == campaign and int(o["act"]) == act and int(o["level"]) == level and not String(o["id"]) in avoid:
			ids.append(o["id"])
	if ids.is_empty():
		return "" if avoid.is_empty() else pick(act, level, rng, [], campaign)
	return ids[rng.randi_range(0, ids.size() - 1)]
