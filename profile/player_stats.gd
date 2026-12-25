class_name PlayerStats
extends RefCounted
## O que o jogador já fez, contado neste aparelho: partidas, bolas, cartas e poderes. Código puro: quem
## avisa é o `main.gd` (veja `_counts_for_me`), e tudo é salvo junto do perfil. Nada disto vai para a rede.
## Os números só crescem (menos `streak`), então servem de base para as conquistas (`Achievements`).
##
## Estatística nova: ponha a chave em KEYS e some no lugar certo. Quem já jogava começa do zero nela.

const KEYS: Array[String] = [
	"matches", "wins", "streak", "best_streak", # streak = vitórias seguidas agora
	"story_matches", "story_wins", "bots_matches", "bots_wins", "cup_matches", "cup_wins", "online_matches", "online_wins",
	"cups", "golden_wins", "seconds",
	"shots", "hits", "balls", "fouls", "best_run", "best_shot", # best_run = bolas sem errar; best_shot = numa tacada só
	"cards_stolen", "attacks_stopped",
	"story_replays", # vitórias contra quem já tinha sido vencido na história (vale `Reputation`)
]

## Dia em que a contagem começou neste aparelho ("2026-12-24").
var since: String = ""
var _counts: Dictionary = {} # chave de KEYS -> quantos
var _cards: Dictionary = {} # id da carta -> quantas vezes usou
var _powers: Dictionary = {} # id do poder -> quantas vezes usou
var _run: int = 0 # bolas seguidas agora
var _part: float = 0.0 # o pedaço de segundo que ainda não entrou na conta


func count(key: String) -> int:
	return int(_counts.get(key, 0))


func add(key: String, amount: int = 1) -> void:
	if amount != 0:
		_counts[key] = count(key) + amount


func _raise(key: String, value: int) -> void:
	_counts[key] = maxi(count(key), value)


# --- o que acontece na partida ----------------------------------------------------------

func add_time(delta: float) -> void:
	_part += delta
	add("seconds", int(_part))
	_part -= int(_part)


func begin_match() -> void:
	_run = 0


## `mode`: "story", "bots", "cup" (campeonato do Solo) ou "online" (contra gente).
func end_match(mode: String, won: bool, golden: bool = false) -> void:
	add("matches")
	add(mode + "_matches")
	_run = 0
	if not won:
		_counts["streak"] = 0
		return
	add("wins")
	add(mode + "_wins")
	add("streak")
	_raise("best_streak", count("streak"))
	if golden:
		add("golden_wins")


## Uma tacada sua, com o resultado das regras (`Rules.resolve_shot`). A disputa da tacada de ouro não
## conta, nem o fim de partida sem tacada (alguém desistiu).
func add_shot(result: Dictionary, golden: bool) -> void:
	var pocketed: Array = result["pocketed"]
	if golden or (result["game_over"] and not 8 in pocketed):
		return
	add("shots")
	if result.get("rewind", false):
		return # a Segunda Chance desfez a tacada
	if result["foul"]:
		add("fouls")
	var balls: int = int(result["own_pocketed"])
	if result["game_over"]: # as regras não contam a 8 como bola sua
		balls = 1 if not result["foul"] else 0
	if balls == 0:
		_run = 0
		return
	add("hits")
	add("balls", balls)
	_run += balls
	_raise("best_run", _run)
	_raise("best_shot", balls)


## Uma carta ou um poder na partida (`play` como em MatchState.last_play), visto pelo jogador `me`.
func add_play(play: Dictionary, me: int) -> void:
	var id: String = play["id"]
	if int(play["by"]) == me:
		var uses: Dictionary = _powers if CardLibrary.is_power(id) else _cards
		uses[id] = int(uses.get(id, 0)) + 1
		if play.get("how", "") == "":
			add("cards_stolen", (play.get("taken", []) as Array).size())
	elif int(play.get("to", -1)) == me and play.get("how", "") in ["blocked", "reflected"]:
		add("attacks_stopped")


# --- contas prontas ---------------------------------------------------------------------

func cards_used() -> int:
	return _sum(_cards)


func powers_used() -> int:
	return _sum(_powers)


## Quantas cartas diferentes já usou.
func cards_tried() -> int:
	return _cards.size()


func legendaries_used() -> int:
	var total: int = 0
	for id: String in _cards:
		if CardLibrary.is_legendary(id):
			total += int(_cards[id])
	return total


## {"id", "uses"} da carta mais usada; {} se ainda não usou nenhuma. No empate, a que veio primeiro.
func favorite_card() -> Dictionary:
	return _favorite(_cards)


func favorite_power() -> Dictionary:
	return _favorite(_powers)


## De 0 a 100, ou -1 se ainda não há o que dividir.
func percent(part: String, whole: String) -> int:
	return roundi(100.0 * count(part) / count(whole)) if count(whole) > 0 else -1


static func _sum(uses: Dictionary) -> int:
	var total: int = 0
	for id: String in uses:
		total += int(uses[id])
	return total


static func _favorite(uses: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	for id: String in uses:
		if best.is_empty() or int(uses[id]) > int(best["uses"]):
			best = {"id": id, "uses": int(uses[id])}
	return best


# --- salvar -----------------------------------------------------------------------------

func pack() -> Dictionary:
	return {"since": since, "counts": _counts, "cards": _cards, "powers": _powers}


## Lê o que foi salvo. Chave que não existe mais (carta tirada do jogo, por exemplo) fica de fora.
static func unpack(d: Dictionary) -> PlayerStats:
	var s := PlayerStats.new()
	s.since = str(d.get("since", ""))
	if s.since == "":
		s.since = Time.get_date_string_from_system()
	var powers: Array[String] = CardLibrary.power_ids()
	s._counts = _clean(d.get("counts"), func(k: String) -> bool: return k in KEYS)
	s._cards = _clean(d.get("cards"), func(k: String) -> bool: return CardLibrary.get_card(k) != null and not k in powers)
	s._powers = _clean(d.get("powers"), func(k: String) -> bool: return k in powers)
	return s


static func _clean(saved: Variant, known: Callable) -> Dictionary:
	var out: Dictionary = {}
	if saved is Dictionary:
		for k: Variant in saved:
			if known.call(str(k)) and (saved[k] is int or saved[k] is float) and int(saved[k]) > 0:
				out[str(k)] = int(saved[k])
	return out
