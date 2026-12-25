class_name Achievements
extends RefCounted
## Conquistas (pedido do dono): só dados e a conta. Cada uma dá um título (`Titles`). O que elas medem vem
## de `PlayerStats` e do progresso; `Titles.collect` chama `check` ao abrir o jogo e no fim de cada partida.
##
## Conquista nova: ponha na LIST; quem já cumpriu ganha ao abrir o jogo. Não mude o "id" de uma que já foi
## ao ar: é ele que fica salvo.

## "stat": uma chave de `PlayerStats.KEYS` ou um nome de `value`; "goal": quanto precisa.
const LIST: Array[Dictionary] = [
	{"id": "first_win", "name": "Primeira de muitas", "text": "Vença uma partida", "stat": "wins", "goal": 1, "title": "Calouro"},
	{"id": "wins_25", "name": "Freguês da casa", "text": "Vença 25 partidas", "stat": "wins", "goal": 25, "title": "Freguês"},
	{"id": "wins_100", "name": "A mesa é sua", "text": "Vença 100 partidas", "stat": "wins", "goal": 100, "title": "Dono da Mesa"},
	{"id": "streak_5", "name": "Ninguém segura", "text": "Vença 5 partidas seguidas", "stat": "best_streak", "goal": 5, "title": "Pé-Quente"},
	{"id": "losses_25", "name": "Faz parte", "text": "Perca 25 partidas", "stat": "losses", "goal": 25, "title": "Bom Perdedor"},
	{"id": "hours_10", "name": "Pede a conta", "text": "Jogue por 10 horas", "stat": "hours", "goal": 10, "title": "Mora no Bar"},

	{"id": "run_4", "name": "Embalou", "text": "Encaçape 4 bolas sem errar", "stat": "best_run", "goal": 4, "title": "Mão Boa"},
	{"id": "run_7", "name": "Passou o pano", "text": "Encaçape 7 bolas sem errar", "stat": "best_run", "goal": 7, "title": "Faxineiro"},
	{"id": "shot_4", "name": "Isso é boliche?", "text": "Encaçape 4 bolas numa tacada só", "stat": "best_shot", "goal": 4, "title": "Boliche"},
	{"id": "balls_500", "name": "Caçapa cheia", "text": "Encaçape 500 bolas", "stat": "balls", "goal": 500, "title": "Caçapeiro"},
	{"id": "fouls_50", "name": "Foi o giz", "text": "Faça 50 faltas", "stat": "fouls", "goal": 50, "title": "Taco Cego"},
	{"id": "golden_3", "name": "Na pressão", "text": "Vença 3 partidas na tacada de ouro", "stat": "golden_wins", "goal": 3, "title": "Nervos de Ouro"},

	{"id": "cards_100", "name": "Embaralhou tudo", "text": "Use 100 cartas", "stat": "cards_used", "goal": 100, "title": "Carteador"},
	{"id": "cards_all", "name": "Provou de tudo", "text": "Use 25 cartas diferentes", "stat": "cards_tried", "goal": 25, "title": "Colecionador"},
	{"id": "stolen_20", "name": "Achado não é roubado", "text": "Roube 20 cartas", "stat": "cards_stolen", "goal": 20, "title": "Mão Leve"},
	{"id": "stopped_10", "name": "Aqui não", "text": "Segure 10 cartas do inimigo com o Escudo ou o Espelho", "stat": "attacks_stopped", "goal": 10, "title": "Intocável"},
	{"id": "legends_10", "name": "Só peça rara", "text": "Use 10 cartas lendárias", "stat": "legendaries_used", "goal": 10, "title": "Lenda Viva"},
	{"id": "powers_50", "name": "Ligado na tomada", "text": "Use o poder 50 vezes", "stat": "powers_used", "goal": 50, "title": "Fio Desencapado"},

	{"id": "act_1", "name": "Fechou o boteco", "text": "Termine o Ato 1 da história", "stat": "acts", "goal": 1, "title": "Rei do Boteco"},
	{"id": "act_2", "name": "Passaporte carimbado", "text": "Termine o Ato 2 da história", "stat": "acts", "goal": 2, "title": "Campeão da Liga"},
	{"id": "act_3", "name": "Reverência", "text": "Termine o Ato 3 da história", "stat": "acts", "goal": 3, "title": "Mestre do Taco"},
	{"id": "cup_1", "name": "Levantou a taça", "text": "Vença um campeonato", "stat": "cups", "goal": 1, "title": "Campeão"},
	{"id": "online_10", "name": "Bom de rede", "text": "Vença 10 partidas online", "stat": "online_wins", "goal": 10, "title": "Terror da Sala"},
]


static func find(id: String) -> Dictionary:
	for a: Dictionary in LIST:
		if a["id"] == id:
			return a
	return {}


## Quanto a pessoa já tem do que a conquista mede.
static func value(profile: PlayerProfile, stat: String) -> int:
	var s: PlayerStats = profile.stats
	match stat:
		"losses":
			return s.count("matches") - s.count("wins")
		"hours":
			return s.count("seconds") / 3600
		"cards_used":
			return s.cards_used()
		"cards_tried":
			return s.cards_tried()
		"legendaries_used":
			return s.legendaries_used()
		"powers_used":
			return s.powers_used()
		"acts":
			return Story.acts_won(profile.story_step)
	return s.count(stat)


## De 0 a 1, para a barrinha.
static func progress(profile: PlayerProfile, a: Dictionary) -> float:
	return clampf(float(value(profile, a["stat"])) / float(a["goal"]), 0.0, 1.0)


## Fala de um ato que a pessoa ainda não alcançou? Então a lista não mostra o nome nem o título.
static func is_secret(profile: PlayerProfile, a: Dictionary) -> bool:
	return a["stat"] == "acts" and int(a["goal"]) > Story.acts_won(profile.story_step) + 1


## Entrega o que foi cumprido desde a última vez e devolve as conquistas novas. O que já foi entregue
## fica, mesmo que a meta mude depois.
static func check(profile: PlayerProfile) -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	for a: Dictionary in LIST:
		if not profile.achievements.has(a["id"]) and value(profile, a["stat"]) >= int(a["goal"]):
			profile.achievements[a["id"]] = Time.get_date_string_from_system()
			fresh.append(a)
	return fresh
