class_name Amulets
extends RefCounted
## Amuletos da jornada: bônus que valem até o fim dela. Cada um soma nos
## "perks" do jogador (veja CardSystem.setup) ou age na hora de pegar ("lives").

const ALL: Array[Dictionary] = [
	{"id": "lucky_chalk", "title": "Giz da Sorte", "desc": "Comece cada partida com +1 de giz.", "perks": {"chalk": 1}},
	{"id": "firm_glove", "title": "Luva Firme", "desc": "Comece cada partida com +1 carta na mão.", "perks": {"hand": 1}},
	{"id": "rabbit_foot", "title": "Pé de Coelho", "desc": "As caçapas ficam 15% maiores para você.", "perks": {"capture": 0.15}},
	{"id": "glasses", "title": "Óculos de Mira", "desc": "Você sempre vê um tracejado curto na mira.", "perks": {"guide": 1}},
	{"id": "thermos", "title": "Garrafa de Café", "desc": "Ganhe +1 de giz por vez.", "perks": {"chalk_gain": 1}},
	{"id": "medal", "title": "Medalha Antiga", "desc": "Ganhe 2 vidas agora.", "lives": 2},
]


static func get_amulet(id: String) -> Dictionary:
	for a: Dictionary in ALL:
		if a["id"] == id:
			return a
	return {}


static func total_perks(ids: Array[String]) -> Dictionary:
	var out: Dictionary = {}
	for id: String in ids:
		var perks: Dictionary = get_amulet(id).get("perks", {})
		for k: String in perks:
			out[k] = out.get(k, 0) + perks[k]
	return out
