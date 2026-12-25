class_name Reputation
extends RefCounted
## Reputação: sobe jogando a história, e cada nível dá um título (pedido do dono). Só dados e a conta, que
## sai do próprio progresso: quem já venceu confrontos antes dela existir começa com a reputação deles.
##
## Os nomes não citam lugar nem personagem, porque cada ato só aparece ao terminar o anterior.
## Não mude o "id" de um nível que já foi ao ar: é ele que fica salvo quando vira o título em uso.
## Ao abrir um ato: ele vale mais 500 pontos; ponha níveis novos no fim da lista.

const WIN: int = 100 # vencer alguém pela primeira vez
const BOSS: int = 200
const REPLAY: int = 20 # vencer de novo quem já foi vencido

## O primeiro nível, de quem ainda não venceu ninguém, não dá título.
const LEVELS: Array[Dictionary] = [
	{"id": "rep_0", "points": 0, "name": "Desconhecido"},
	{"id": "rep_1", "points": 100, "name": "Cara Conhecida"},
	{"id": "rep_2", "points": 300, "name": "Fama no Bairro"},
	{"id": "rep_3", "points": 500, "name": "Respeito no Pano"},
	{"id": "rep_4", "points": 700, "name": "Nome que Corre"},
	{"id": "rep_5", "points": 1000, "name": "Assunto da Rodada"},
	{"id": "rep_6", "points": 1200, "name": "Pesadelo das Mesas"},
	{"id": "rep_7", "points": 1500, "name": "Lenda Torta"},
	{"id": "rep_8", "points": 2000, "name": "Mito da Sinuca"},
]


## O que vale vencer o confronto `index` da história.
static func worth(index: int, first_time: bool) -> int:
	if not first_time:
		return REPLAY
	return BOSS if Story.locate(index)["boss"] else WIN


static func points(profile: PlayerProfile) -> int:
	var sum: int = profile.stats.count("story_replays") * REPLAY
	for i: int in mini(profile.story_step, Story.total()):
		sum += worth(i, true)
	return sum


static func level(profile: PlayerProfile) -> int:
	var have: int = points(profile)
	var n: int = 0
	while n + 1 < LEVELS.size() and have >= int(LEVELS[n + 1]["points"]):
		n += 1
	return n


## O próximo nível; {} se já está no último.
static func next(profile: PlayerProfile) -> Dictionary:
	var n: int = level(profile) + 1
	return LEVELS[n] if n < LEVELS.size() else {}


## De 0 a 1, do nível de agora até o próximo.
static func progress(profile: PlayerProfile) -> float:
	var goal: Dictionary = next(profile)
	if goal.is_empty():
		return 1.0
	var from: int = LEVELS[level(profile)]["points"]
	return float(points(profile) - from) / float(int(goal["points"]) - from)
