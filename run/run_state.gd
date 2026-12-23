class_name RunState
extends RefCounted
## Jornada (modo roguelike). Código puro: não conhece cenas nem interface.
##
## Os capítulos (atos) e as partidas de cada um vêm de `Campaign`. Na Jornada são 3 atos
## de 3 partidas: duas em que você escolhe entre um adversário comum e um casca-grossa,
## e o chefe. Ganhar dá uma carta nova
## (escolha 1 de 3) e fichas; chefe dá também um amuleto. Perder custa uma vida
## e você tenta de novo. Sem vidas, a jornada acaba e você começa outra do zero.

enum Step { ROUTE, CARD_REWARD, AMULET_REWARD, WON, LOST }

const PATH := "user://run.json"
const VERSION: int = 1
const START_LIVES: int = 3
const MAX_LIVES: int = 5
const MIN_DECK: int = 5
const START_DECK: Array[String] = ["long_aim", "long_aim", "shaky_hand", "one_eye", "blocked_pocket", "extra_chalk"]
const HEAL_COST: int = 35
const REMOVE_COST: int = 20
const SKIP_CHIPS: int = 12

## false nas ferramentas de teste: nada é gravado no aparelho.
static var persist: bool = true

## Qual campanha é esta (veja Campaign).
var campaign: String = Campaign.DEFAULT
var stage: int = 0
var lives: int = START_LIVES
var chips: int = 0
var deck: Array[String] = []
var amulets: Array[String] = []
var step: int = Step.ROUTE
## Ids dos adversários para escolher agora (1 quando é o chefe).
var routes: Array[String] = []
var current_opponent: String = ""
## Cartas ou amuletos oferecidos como prêmio.
var offers: Array[String] = []
var shop: Array[String] = []
var wins: int = 0
var unlock_level: int = 1
var _beaten: Array[String] = []
var _rng := RandomNumberGenerator.new()


static func create(seed_value: int, level: int, campaign_id: String = Campaign.DEFAULT) -> RunState:
	var r := RunState.new()
	r.campaign = campaign_id
	r._rng.seed = seed_value
	r.unlock_level = level
	r.deck.assign(START_DECK)
	r._open_stage()
	return r


# --- onde estamos -----------------------------------------------------------------

func act() -> int:
	return Campaign.locate(campaign, stage)["chapter"]


func is_boss_stage() -> bool:
	return Campaign.locate(campaign, stage)["boss"]


func chapter() -> Dictionary:
	return Campaign.chapters(campaign)[act()]


func map_id() -> String:
	return chapter()["map"]


func balls_per_group() -> int:
	return chapter()["balls"][Campaign.locate(campaign, stage)["match"]]


func is_over() -> bool:
	return step == Step.WON or step == Step.LOST


func total_stages() -> int:
	return Campaign.total_stages(campaign)


func _open_stage() -> void:
	step = Step.ROUTE
	offers.clear()
	current_opponent = ""
	routes.clear()
	if is_boss_stage():
		routes.append(Opponents.pick(act(), 2, _rng, [], campaign))
	else:
		routes.append(Opponents.pick(act(), 0, _rng, _beaten, campaign))
		routes.append(Opponents.pick(act(), 1, _rng, _beaten, campaign))
	shop = CardLibrary.roll(CardLibrary.unlocked_ids(unlock_level), 2, 0.4, _rng)


# --- partida ------------------------------------------------------------------------

func choose_route(index: int) -> bool:
	if step != Step.ROUTE or index < 0 or index >= routes.size():
		return false
	current_opponent = routes[index]
	return true


## Liga as cartas, os amuletos e a mania do adversário na partida.
## O jogador é o 0 e o adversário é o 1.
func setup_match(state: MatchState, seed_value: int, power: String = CardLibrary.FIRST_POWER) -> void:
	var opp: Dictionary = Opponents.get_opponent(current_opponent)
	var quirk: Dictionary = Opponents.TRAITS[opp["trait"]]
	var mine: Dictionary = Amulets.total_perks(amulets)
	mine["power"] = power
	var theirs: Dictionary = (quirk.get("perks", {}) as Dictionary).duplicate()
	theirs["power"] = opp.get("power", CardLibrary.FIRST_POWER)
	CardSystem.setup(state, [deck, opp["deck"]], [mine, theirs], seed_value)
	if quirk.has("table_card"):
		CardSystem.add_modifier(state, quirk["table_card"], -1, -1)
	if quirk.has("player_card"):
		CardSystem.add_modifier(state, quirk["player_card"], 0, -1)


## Fim da partida. Devolve {"chips": fichas ganhas, "lost_life": bool}.
func report_result(won: bool) -> Dictionary:
	if step != Step.ROUTE or current_opponent == "":
		return {"chips": 0, "lost_life": false}
	if not won:
		lives -= 1
		if lives <= 0:
			step = Step.LOST
		current_opponent = ""
		return {"chips": 0, "lost_life": true}
	var level: int = int(Opponents.get_opponent(current_opponent)["level"])
	var gained: int = [15, 25, 35][level] + act() * 5
	chips += gained
	wins += 1
	_beaten.append(current_opponent)
	if stage >= total_stages() - 1:
		step = Step.WON
		return {"chips": gained, "lost_life": false}
	step = Step.CARD_REWARD
	offers = CardLibrary.roll(CardLibrary.unlocked_ids(unlock_level), 3, [0.0, 0.6, 1.0][level], _rng)
	return {"chips": gained, "lost_life": false}


# --- prêmios ------------------------------------------------------------------------

## Pega a carta `index` oferecida, ou -1 para trocar por fichas.
func take_card(index: int) -> void:
	if step != Step.CARD_REWARD:
		return
	if index >= 0 and index < offers.size():
		deck.append(offers[index])
	else:
		chips += SKIP_CHIPS
	if is_boss_stage():
		_offer_amulets()
	else:
		_next_stage()


func _offer_amulets() -> void:
	step = Step.AMULET_REWARD
	var left: Array[String] = []
	for a: Dictionary in Amulets.ALL:
		if not String(a["id"]) in amulets:
			left.append(a["id"])
	offers.clear()
	while offers.size() < 2 and not left.is_empty():
		var i: int = _rng.randi_range(0, left.size() - 1)
		offers.append(left[i])
		left.remove_at(i)


func take_amulet(index: int) -> void:
	if step != Step.AMULET_REWARD or index < 0 or index >= offers.size():
		return
	var id: String = offers[index]
	amulets.append(id)
	lives = mini(lives + int(Amulets.get_amulet(id).get("lives", 0)), MAX_LIVES)
	_next_stage()


func _next_stage() -> void:
	stage += 1
	_open_stage()


# --- balcão (loja entre as partidas) --------------------------------------------------

static func card_price(id: String) -> int:
	return [20, 32, 45][CardLibrary.get_card(id).rarity]


func buy_card(index: int) -> bool:
	if step != Step.ROUTE or index < 0 or index >= shop.size() or chips < card_price(shop[index]):
		return false
	chips -= card_price(shop[index])
	deck.append(shop[index])
	shop.remove_at(index)
	return true


func can_heal() -> bool:
	return step == Step.ROUTE and chips >= HEAL_COST and lives < MAX_LIVES


func heal() -> bool:
	if not can_heal():
		return false
	chips -= HEAL_COST
	lives += 1
	return true


func can_remove() -> bool:
	return step == Step.ROUTE and chips >= REMOVE_COST and deck.size() > MIN_DECK


func remove_card(id: String) -> bool:
	if not can_remove() or not id in deck:
		return false
	chips -= REMOVE_COST
	deck.erase(id)
	return true


# --- salvar -------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {
		"version": VERSION, "campaign": campaign, "stage": stage, "lives": lives, "chips": chips, "deck": deck, "amulets": amulets,
		"step": step, "routes": routes, "offers": offers, "shop": shop, "wins": wins,
		"unlock_level": unlock_level, "beaten": _beaten, "rng_seed": str(_rng.seed), "rng_state": str(_rng.state),
	}


## Devolve null se o arquivo é de outra versão ou cita algo que não existe mais.
static func from_dict(d: Dictionary) -> RunState:
	if int(d.get("version", 0)) != VERSION:
		return null
	var r := RunState.new()
	r.campaign = String(d.get("campaign", Campaign.DEFAULT)) # antes da campanha existir só havia a Jornada
	if not Campaign.exists(r.campaign):
		return null
	r.stage = int(d["stage"])
	r.lives = int(d["lives"])
	r.chips = int(d["chips"])
	r.step = int(d["step"])
	r.wins = int(d["wins"])
	r.unlock_level = int(d["unlock_level"])
	r.deck.assign(d["deck"])
	r.amulets.assign(d["amulets"])
	r.routes.assign(d["routes"])
	r.offers.assign(d["offers"])
	r.shop.assign(d["shop"])
	r._beaten.assign(d["beaten"])
	r._rng.seed = String(d["rng_seed"]).to_int()
	r._rng.state = String(d["rng_state"]).to_int()
	for id: String in r.deck + r.shop:
		if CardLibrary.get_card(id) == null:
			return null
	for id: String in r.routes:
		if Opponents.get_opponent(id).is_empty():
			return null
	return r


func save() -> void:
	if not persist:
		return
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict()))


static func load_saved() -> RunState:
	if not persist or not FileAccess.file_exists(PATH):
		return null
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return from_dict(data) if data is Dictionary else null


static func delete_saved() -> void:
	if persist and FileAccess.file_exists(PATH):
		DirAccess.remove_absolute(PATH)
