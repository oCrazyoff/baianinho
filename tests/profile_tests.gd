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
	p.stats.end_match("bots", true)
	if Achievements.released or not Achievements.check(p).is_empty() or not p.achievements.is_empty():
		return "entregou com tudo desligado"
	Achievements.released = true
	var fresh: Array[Dictionary] = Achievements.check(p)
	var again: Array[Dictionary] = Achievements.check(p)
	Achievements.released = false
	if fresh.size() != 1 or fresh[0]["id"] != "first_win" or not again.is_empty():
		return "entregou errado: %s" % [fresh]
	if Achievements.title_of(p) != "":
		return "título sem escolher"
	p.title = "wins_100"
	if Achievements.title_of(p) != "":
		return "usou um título que não ganhou"
	p.title = "first_win"
	return "" if Achievements.title_of(p) == "Calouro" and Achievements.titles(p) == (["Calouro"] as Array[String]) else "título errado"
