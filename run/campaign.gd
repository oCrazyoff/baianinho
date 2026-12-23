class_name Campaign
extends RefCounted
## Campanhas do modo solo, só dados. O RunState cuida do andamento (vidas, fichas,
## prêmios) e lê daqui os capítulos: onde se joga e quantas partidas tem cada um.
## A última partida de cada capítulo é sempre a do chefe.
##
## Capítulo: {"name", "map" (id do MapCatalog), "balls": bolas por grupo em cada partida}.
## Adversários entram pelo capítulo em `Opponents.ALL` ("campaign" e "act").

const DEFAULT := "jornada"

static var ALL: Dictionary = {
	"jornada": {
		"title": "Jornada",
		"chapters": [
			{"name": "Salão Neon", "map": "neon", "balls": [2, 3, 4]},
			{"name": "Praia", "map": "beach", "balls": [3, 4, 5]},
			{"name": "Chalé", "map": "cabin", "balls": [4, 5, 7]},
		],
	},
}


static func exists(id: String) -> bool:
	return ALL.has(id)


static func chapters(id: String) -> Array:
	return ALL[id]["chapters"]


static func total_stages(id: String) -> int:
	var n: int = 0
	for c: Dictionary in chapters(id):
		n += (c["balls"] as Array).size()
	return n


## Em que capítulo cai a partida `stage` (contando do começo) e qual é ela dentro dele.
## Passou do fim: a última partida.
static func locate(id: String, stage: int) -> Dictionary:
	var list: Array = chapters(id)
	var left: int = clampi(stage, 0, total_stages(id) - 1)
	for i: int in list.size():
		var n: int = (list[i]["balls"] as Array).size()
		if left < n:
			return {"chapter": i, "match": left, "boss": left == n - 1}
		left -= n
	return {}
