class_name Achievements
extends RefCounted
## Conquistas e os títulos que elas dão: só dados e a conta. AINDA NÃO APARECE no jogo (`released`),
## porque o dono quer implementar mais para frente. O que cada uma mede já está sendo contado: ao
## ligar, `check` entrega de uma vez tudo o que a pessoa já fez.
##
## Para ligar: 1) o dono escolhe a lista; 2) `released = true`; 3) chamar `check` no fim da partida e ao
## abrir o jogo, com um aviso na tela; 4) mostrar a lista e a escolha do título no `ui/profile_screen.gd`;
## 5) mostrar o título aos outros no online (mensagem nova: suba o `NetProtocol.VERSION`).
##
## Não mude o "id" de uma conquista que já foi ao ar: é ele que fica salvo.

static var released: bool = false

## "stat": uma chave de `PlayerStats.KEYS` ou um nome de `value`; "goal": quanto precisa.
## Rascunho: a lista final é escolha do dono.
const LIST: Array[Dictionary] = [
	{"id": "first_win", "name": "Primeira de muitas", "text": "Vença uma partida", "stat": "wins", "goal": 1, "title": "Calouro"},
	{"id": "wins_25", "name": "Freguês da casa", "text": "Vença 25 partidas", "stat": "wins", "goal": 25, "title": "Freguês"},
	{"id": "wins_100", "name": "A mesa é sua", "text": "Vença 100 partidas", "stat": "wins", "goal": 100, "title": "Dono da Mesa"},
	{"id": "streak_5", "name": "Ninguém segura", "text": "Vença 5 partidas seguidas", "stat": "best_streak", "goal": 5, "title": "Pé-Quente"},
	{"id": "losses_25", "name": "Faz parte", "text": "Perca 25 partidas", "stat": "losses", "goal": 25, "title": "Bom Perdedor"},
	{"id": "hours_10", "name": "Pede a conta", "text": "Jogue por 10 horas", "stat": "hours", "goal": 10, "title": "Mora no Bar"},

	{"id": "run_4", "name": "Embalou", "text": "Encaçape 4 bolas sem errar", "stat": "best_run", "goal": 4, "title": "Mão Boa"},
	{"id": "run_7", "name": "Passou o pano", "text": "Encaçape 7 bolas sem errar", "stat": "best_run", "goal": 7, "title": "Faxineiro"},
	{"id": "shot_3", "name": "Isso é boliche?", "text": "Encaçape 3 bolas numa tacada só", "stat": "best_shot", "goal": 3, "title": "Boliche"},
	{"id": "balls_500", "name": "Caçapa cheia", "text": "Encaçape 500 bolas", "stat": "balls", "goal": 500, "title": "Caçapeiro"},
	{"id": "fouls_50", "name": "Foi o giz", "text": "Faça 50 faltas", "stat": "fouls", "goal": 50, "title": "Taco Cego"},
	{"id": "golden_3", "name": "Na pressão", "text": "Vença 3 partidas na tacada de ouro", "stat": "golden_wins", "goal": 3, "title": "Nervos de Ouro"},

	{"id": "cards_100", "name": "Embaralhou tudo", "text": "Use 100 cartas", "stat": "cards_used", "goal": 100, "title": "Carteador"},
	{"id": "cards_all", "name": "Provou de tudo", "text": "Use 30 cartas diferentes", "stat": "cards_tried", "goal": 30, "title": "Colecionador"},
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


## Entrega o que foi cumprido desde a última vez e devolve as conquistas novas. O que já foi entregue
## fica, mesmo que a meta mude depois. Desligado, não entrega nada.
static func check(profile: PlayerProfile) -> Array[Dictionary]:
	var fresh: Array[Dictionary] = []
	if not released:
		return fresh
	for a: Dictionary in LIST:
		if not profile.achievements.has(a["id"]) and value(profile, a["stat"]) >= int(a["goal"]):
			profile.achievements[a["id"]] = Time.get_date_string_from_system()
			fresh.append(a)
	return fresh


## Os títulos que a pessoa pode usar.
static func titles(profile: PlayerProfile) -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in LIST:
		if profile.achievements.has(a["id"]):
			out.append(a["title"])
	return out


## O título em uso ("" = nenhum). Guarda-se o id da conquista: o nome do título pode mudar.
static func title_of(profile: PlayerProfile) -> String:
	return find(profile.title).get("title", "") if profile.achievements.has(profile.title) else ""
