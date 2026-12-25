class_name ProfileTests
extends RefCounted
## Estatísticas do perfil e a base das conquistas.


static func _result(more: Dictionary = {}) -> Dictionary:
	var r: Dictionary = {"foul": false, "pocketed": [], "own_pocketed": 0, "game_over": false}
	r.merge(more, true)
	return r


static func shots() -> String:
	var s := PlayerStats.new()
	s.begin_match()
	s.add_shot(_result({"pocketed": [1, 2], "own_pocketed": 2}), false)
	s.add_shot(_result({"pocketed": [3], "own_pocketed": 1}), false)
	s.add_shot(_result({"foul": true, "pocketed": [0]}), false)
	s.add_shot(_result({"rewind": true}), false)
	s.add_shot(_result({"pocketed": [8], "game_over": true}), false) # venceu com a 8
	s.add_shot(_result({"game_over": true}), false) # o outro desistiu: não houve tacada
	s.add_shot(_result({"pocketed": [8]}), true) # disputa da tacada de ouro
	for pair: Array in [["shots", 5], ["hits", 3], ["balls", 4], ["fouls", 1], ["best_run", 3], ["best_shot", 2]]:
		if s.count(pair[0]) != pair[1]:
			return "%s deu %d, e não %d" % [pair[0], s.count(pair[0]), pair[1]]
	return ""


static func matches() -> String:
	var s := PlayerStats.new()
	for won: bool in [true, true, false, true]:
		s.end_match("story", won)
	s.end_match("online", true, true)
	for pair: Array in [["matches", 5], ["wins", 4], ["best_streak", 2], ["streak", 2], ["story_matches", 4], ["story_wins", 3], ["online_wins", 1], ["golden_wins", 1]]:
		if s.count(pair[0]) != pair[1]:
			return "%s deu %d, e não %d" % [pair[0], s.count(pair[0]), pair[1]]
	for i: int in 100:
		s.add_time(0.25)
	return "" if s.count("seconds") == 25 and s.percent("wins", "matches") == 80 and s.percent("hits", "shots") == -1 else "tempo ou porcentagem errados"


static func plays() -> String:
	var s := PlayerStats.new()
	var play := func(id: String, by: int, to: int, how: String = "", taken: Array = []) -> void:
		s.add_play({"id": id, "by": by, "to": to, "how": how, "taken": taken}, 0)
	play.call("turbo", 0, -1)
	play.call("long_aim", 0, -1)
	play.call("long_aim", 0, -1)
	play.call("shaky_hand", 1, 0) # do inimigo: não é sua
	play.call("shaky_hand", 1, 0, "blocked")
	play.call(CardLibrary.FIRST_POWER, 0, -1)
	play.call(CardLibrary.power_ids()[1], 0, 1, "", ["turbo", "turbo"])
	if s.cards_used() != 3 or s.powers_used() != 2 or s.cards_tried() != 2:
		return "contou %d cartas e %d poderes" % [s.cards_used(), s.powers_used()]
	if s.favorite_card() != {"id": "long_aim", "uses": 2}:
		return "favorita errada: %s" % s.favorite_card()
	return "" if s.count("attacks_stopped") == 1 and s.count("cards_stolen") == 2 else "ataques ou roubos errados"


## Quem já jogava começa do zero sem erro, e o que se salva volta igual, sem lixo.
static func saving() -> String:
	var old: PlayerStats = PlayerStats.unpack({})
	if old.count("wins") != 0 or old.since.length() != 10 or not old.favorite_card().is_empty():
		return "perfil antigo não começou do zero"
	old.end_match("bots", true)
	old.add_play({"id": "turbo", "by": 0, "to": -1}, 0)
	old.since = "2026-01-02"
	var cfg := ConfigFile.new()
	cfg.set_value("stats", "all", old.pack())
	var back := ConfigFile.new()
	back.parse(cfg.encode_to_text())
	var s: PlayerStats = PlayerStats.unpack(back.get_value("stats", "all"))
	if s.pack() != old.pack():
		return "voltou diferente: %s, e era %s" % [s.pack(), old.pack()]
	var bad: PlayerStats = PlayerStats.unpack({"counts": {"wins": -3, "nada": 9, "balls": "x"}, "cards": {"carta_velha": 5}, "powers": 7})
	return "" if bad.count("wins") == 0 and bad.cards_used() == 0 and bad.powers_used() == 0 else "aceitou lixo: %s" % bad.pack()


static func achievements() -> String:
	var p := PlayerProfile.new()
	var ids: Array = []
	var names: Array = []
	for a: Dictionary in Achievements.LIST:
		if a["id"] in ids or a["title"] in names:
			return "repetida: %s" % a["id"]
		ids.append(a["id"])
		names.append(a["title"])
		if not a["stat"] in PlayerStats.KEYS + ["losses", "hours", "cards_used", "cards_tried", "legendaries_used", "powers_used", "acts"]:
			return "%s mede algo que não existe" % a["id"]
		if a["stat"] == "acts" and int(a["goal"]) > Story.OPEN_ACTS:
			return "%s pede um ato fechado" % a["id"]
		if a["stat"] == "cards_tried" and int(a["goal"]) > Story.cards_at(Story.playable()).size():
			return "%s pede cartas demais" % a["id"]
	if not Achievements.check(p).is_empty():
		return "entregou sem ter feito nada"
	p.stats.end_match("bots", true)
	var fresh: Array[Dictionary] = Achievements.check(p)
	if fresh.size() != 1 or fresh[0]["id"] != "first_win" or not Achievements.check(p).is_empty():
		return "entregou errado: %s" % [fresh]
	# O nome da conquista de um ato só aparece quando a pessoa chega nele
	for act: int in Story.OPEN_ACTS:
		p.story_step = Story.first_of(act)
		for a: Dictionary in Achievements.LIST:
			if Achievements.is_secret(p, a) != (a["stat"] == "acts" and int(a["goal"]) > act + 1):
				return "segredo errado em %s no ato %d" % [a["id"], act + 1]
	return ""


static func reputation() -> String:
	var p := PlayerProfile.new()
	if Reputation.level(p) != 0 or Titles.worn(p) != "" or not Titles.collect(p).is_empty():
		return "começou com reputação"
	var last: int = 0
	for i: int in Story.playable():
		p.win_story(i)
		if Reputation.points(p) <= last:
			return "vencer o confronto %d não deu reputação" % i
		last = Reputation.points(p)
	if last != 1500 or Reputation.level(p) != Reputation.LEVELS.size() - 2 or not is_zero_approx(Reputation.progress(p)):
		return "fim da história com %d pontos, nível %d" % [last, Reputation.level(p)]
	for i: int in range(1, Reputation.LEVELS.size()):
		if int(Reputation.LEVELS[i]["points"]) <= int(Reputation.LEVELS[i - 1]["points"]):
			return "nível %d fora de ordem" % i
	p.stats.add("story_replays", 25) # vencer de novo quem já foi vencido também soma
	return "" if Reputation.level(p) == Reputation.LEVELS.size() - 1 and Reputation.next(p).is_empty() and Reputation.progress(p) == 1.0 else "não chegou ao topo"


static func titles() -> String:
	var names: Array[String] = []
	for list: Array in [Reputation.LEVELS, Achievements.LIST]:
		for a: Dictionary in list:
			var called: String = a.get("title", a["name"])
			if called in names or called.length() > 18:
				return "título repetido ou comprido: %s" % called
			names.append(called)
	var p := PlayerProfile.new()
	p.title = "wins_100"
	if Titles.worn(p) != "":
		return "usou um título que não ganhou"
	p.win_story(0)
	p.stats.end_match("story", true)
	var fresh: Array[Dictionary] = Titles.collect(p)
	if fresh.size() != 2 or fresh[0]["kind"] != "reputation" or fresh[1]["title"] != "Calouro" or p.awards_unseen != 2 or not Titles.collect(p).is_empty():
		return "avisou errado: %s" % [fresh]
	p.title = ""
	if Titles.worn(p) != "rep_1":
		return "sem escolher, devia valer o da reputação"
	p.win_story(1)
	p.win_story(2)
	if Titles.worn(p) != "rep_2":
		return "o título não subiu com a reputação"
	p.title = "first_win"
	return "" if Titles.text(Titles.worn(p)) == "Calouro" and Titles.owned(p) == (["rep_2", "rep_1", "first_win"] as Array[String]) else "título errado"
