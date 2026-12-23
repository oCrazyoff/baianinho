class_name CardSystem
extends RefCounted
## Liga as cartas à partida. Código puro sobre o MatchState (vai rodar igual no
## servidor): mão, baralho, giz e os efeitos ativos.
##
## Como funciona:
##  - Cada jogador tem um baralho, uma mão e giz (a "energia" das cartas).
##  - Começo da vez: giz (e cartas) conforme `state.pace` (CardPace). Encaçapou bola sua: +1 carta por bola.
##  - Na sua vez, dá para jogar quantas cartas o giz deixar, antes da tacada.
##  - Cartas que atrapalham só valem enquanto alguém do outro time joga, com o giz que você
##    guardou: pegam a tacada que ele está preparando ou, com as bolas rolando, a próxima.
##    Os bots jogam as deles no comecinho da vez do inimigo, para não mexer na mira no meio.
##  - Carta usada vai para o descarte; acabou o baralho, o descarte volta embaralhado.

const MAX_HAND: int = 5
const MAX_CHALK: int = 5


# --- preparação ------------------------------------------------------------------

## Liga as cartas nesta partida. `decks[i]` é o baralho do jogador i e `perks[i]`
## os bônus dele: {"chalk", "chalk_gain", "hand", "guide", "capture"}. O ritmo sai de
## `state.pace`: para mudar, troque antes de chamar.
static func setup(state: MatchState, decks: Array, perks: Array, seed_value: int) -> void:
	state.card_rng.seed = seed_value
	state.card_slots.clear()
	state.modifiers.clear()
	state.turn_started = false
	for i: int in state.players.size():
		var perk: Dictionary = perks[i] if i < perks.size() else {}
		var deck: Array[String] = []
		deck.assign(decks[i])
		_shuffle(deck, state.card_rng)
		var hand: Array[String] = []
		state.card_slots.append({
			"deck": deck,
			"hand": hand,
			"discard": [] as Array[String],
			"chalk": int(state.pace["start_chalk"]) + int(perk.get("chalk", 0)),
			"perks": perk.duplicate(),
		})
		draw(state, i, int(state.pace["start_hand"]) + int(perk.get("hand", 0)))


static func enabled(state: MatchState) -> bool:
	return not state.card_slots.is_empty()


static func _shuffle(list: Array[String], rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: String = list[i]
		list[i] = list[j]
		list[j] = t


# --- mão, baralho e giz -----------------------------------------------------------

static func hand(state: MatchState, player: int) -> Array[String]:
	if not enabled(state):
		return []
	return state.card_slots[player]["hand"]


static func chalk(state: MatchState, player: int) -> int:
	return int(state.card_slots[player]["chalk"]) if enabled(state) else 0


static func add_chalk(state: MatchState, player: int, amount: int) -> void:
	var slot: Dictionary = state.card_slots[player]
	slot["chalk"] = clampi(int(slot["chalk"]) + amount, 0, MAX_CHALK)


## Compra até `count` cartas. Devolve quantas vieram.
static func draw(state: MatchState, player: int, count: int) -> int:
	var slot: Dictionary = state.card_slots[player]
	var deck: Array[String] = slot["deck"]
	var in_hand: Array[String] = slot["hand"]
	var discard: Array[String] = slot["discard"]
	var drawn: int = 0
	while drawn < count and in_hand.size() < MAX_HAND:
		if deck.is_empty():
			if discard.is_empty():
				break
			deck.append_array(discard)
			discard.clear()
			_shuffle(deck, state.card_rng)
		in_hand.append(deck.pop_back())
		drawn += 1
	return drawn


## Por que não dá para jogar esta carta agora ("" = dá). `enemy` é o inimigo escolhido;
## -1 = serve qualquer um deles.
static func why_not(state: MatchState, player: int, index: int, enemy: int = -1) -> String:
	if not enabled(state) or state.is_over():
		return "Cartas desligadas"
	var cards: Array[String] = hand(state, player)
	if index < 0 or index >= cards.size():
		return "Carta não encontrada"
	var card: CardData = CardLibrary.get_card(cards[index])
	if card.effect.can_react():
		if not state.one_screen and not is_enemy_turn(state, player):
			return "Só na vez do adversário"
	else:
		if player != state.turn_index:
			return "Só na sua vez"
		if state.shot_running:
			return "Espere as bolas pararem"
	if card.cost > chalk(state, player):
		return "Falta giz (custa %d)" % card.cost
	if not card.effect.needs_enemy():
		return _why_not_on(state, player, card, -1)
	var reason: String = "Escolha um inimigo"
	for e: int in enemies(state, player):
		if enemy < 0 or enemy == e:
			reason = _why_not_on(state, player, card, e)
			if reason == "":
				break
	return reason


static func _why_not_on(state: MatchState, player: int, card: CardData, enemy: int) -> String:
	if _already_active(state, target_player(state, player, card, enemy), card):
		return "Este efeito já está ativo"
	return "" if card.effect.can_play(state, player, enemy) else "Não adianta usar agora"


## Em quem a carta `index` vai cair: o inimigo escolhido ou, sem escolha, o primeiro a jogar
## que ela possa atingir (ou um sorteado, em `random_enemy`). -1 se a carta não é contra um inimigo.
static func victim(state: MatchState, player: int, index: int, enemy: int = -1) -> int:
	if not CardLibrary.get_card(hand(state, player)[index]).effect.needs_enemy():
		return -1
	if enemy >= 0:
		return enemy
	var able: Array[int] = []
	for e: int in enemies(state, player):
		if why_not(state, player, index, e) == "":
			able.append(e)
	if able.is_empty():
		return next_enemy(state, player)
	if CardLibrary.get_card(hand(state, player)[index]).effect.random_enemy():
		return able[state.card_rng.randi_range(0, able.size() - 1)]
	return able[0]


## Joga a carta `index` da mão. `pocket` é a caçapa escolhida, nas cartas que pedem uma
## (-1 = a mais útil), e `enemy`, o inimigo (-1 = o próximo a jogar). Devolve o id da
## carta, ou "" se não podia.
static func play(state: MatchState, player: int, index: int, pocket: int = -1, enemy: int = -1) -> String:
	if why_not(state, player, index, enemy) != "" or pocket < -1 or pocket >= SimTable.pockets().size():
		return ""
	var slot: Dictionary = state.card_slots[player]
	var cards: Array[String] = slot["hand"]
	var card: CardData = CardLibrary.get_card(cards[index])
	enemy = victim(state, player, index, enemy)
	cards.remove_at(index)
	if not card.once_per_match:
		(slot["discard"] as Array[String]).append(card.id)
	slot["chalk"] = int(slot["chalk"]) - card.cost
	card.effect.on_play(state, player, enemy)
	if card.effect.target != CardEffect.Target.INSTANT:
		var who: int = target_player(state, player, card, enemy)
		# Contra quem acabou de tacar: esta tacada já foi, vale a próxima
		var late: int = 1 if state.shot_running and who == state.turn_index else 0
		add_modifier(state, card.id, who, card.effect.shots + late)
		if card.effect.needs_pocket():
			if pocket < 0:
				pocket = BlockedPocketEffect.best_pocket(state, int(state.players[who]["side"]))
			state.modifiers[-1]["data"] = {"pocket": pocket, "chosen": true}
	return card.id


static func _already_active(state: MatchState, who: int, card: CardData) -> bool:
	if card.effect.target == CardEffect.Target.INSTANT:
		return false
	for m: Dictionary in state.modifiers:
		# Efeito que acaba com a tacada que está rolando não impede outro para a próxima
		if state.shot_running and int(m["player"]) == state.turn_index and int(m["shots"]) == 1:
			continue
		if m["card"] == card.id and int(m["player"]) in [who, -1]:
			return true
	return false


## Quem é afetado: você, o inimigo escolhido (sem escolha, o próximo a jogar) ou todos (-1).
static func target_player(state: MatchState, player: int, card: CardData, enemy: int = -1) -> int:
	if card.effect.needs_enemy():
		return enemy if enemy >= 0 else next_enemy(state, player)
	match card.effect.target:
		CardEffect.Target.SELF:
			return player
	return -1


## O inimigo que joga agora ou, se não for a vez de um, o próximo a jogar.
static func next_enemy(state: MatchState, player: int) -> int:
	var list: Array[int] = enemies(state, player)
	return player if list.is_empty() else list[0]


## Os inimigos do jogador, na ordem em que vão jogar.
static func enemies(state: MatchState, player: int) -> Array[int]:
	var out: Array[int] = []
	var n: int = state.players.size()
	for step: int in n:
		var i: int = (state.turn_index + step) % n
		if int(state.players[i]["side"]) != int(state.players[player]["side"]):
			out.append(i)
	return out


## De quem o jogador está escolhendo uma carta para roubar (-1 = de ninguém).
static func stealing_from(state: MatchState, player: int) -> int:
	return int(state.card_slots[player].get("stealing", -1)) if enabled(state) else -1


## Rouba a carta escolhida ("" = uma qualquer). Devolve o id, ou "" se ela não está mais lá:
## aí a escolha continua aberta, a não ser que a mão tenha acabado.
static func steal(state: MatchState, player: int, card_id: String = "") -> String:
	var from: int = stealing_from(state, player)
	if from < 0:
		return ""
	var theirs: Array[String] = hand(state, from)
	var i: int = theirs.find(card_id)
	if card_id == "" and not theirs.is_empty():
		i = state.card_rng.randi_range(0, theirs.size() - 1)
	if i < 0 and not theirs.is_empty():
		return ""
	state.card_slots[player].erase("stealing")
	if i < 0:
		return ""
	var id: String = theirs[i]
	theirs.remove_at(i)
	hand(state, player).append(id)
	return id


## Quem está na vez é do outro time?
static func is_enemy_turn(state: MatchState, player: int) -> bool:
	return int(state.players[player]["side"]) != state.current_side()


## Tem carta que dá para jogar agora, fora da vez?
static func can_react(state: MatchState, player: int) -> bool:
	for i: int in hand(state, player).size():
		if CardLibrary.get_card(hand(state, player)[i]).effect.can_react() and why_not(state, player, i) == "":
			return true
	return false


# --- efeitos ativos -----------------------------------------------------------------

## `shots` = -1 deixa o efeito ligado a partida toda.
static func add_modifier(state: MatchState, card_id: String, player: int, shots: int) -> void:
	state.modifiers.append({"card": card_id, "player": player, "shots": shots, "data": {}})


## Modificadores que valem para o jogador.
static func active_for(state: MatchState, player: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in state.modifiers:
		if int(m["player"]) in [player, -1]:
			out.append(m)
	return out


static func _effect(mod: Dictionary) -> CardEffect:
	return CardLibrary.get_card(mod["card"]).effect


## Começo de cada tacada. Só dá giz quando a vez é nova (não ao continuar jogando).
static func begin_turn(state: MatchState) -> void:
	if not enabled(state):
		return
	var me: int = state.turn_index
	if not state.turn_started:
		state.turn_started = true
		add_chalk(state, me, int(state.pace["chalk_per_turn"]) + int(state.card_slots[me]["perks"].get("chalk_gain", 0)))
		draw(state, me, int(state.pace["cards_per_turn"]))
		# Quem ficou sem cartas não fica de mãos abanando
		if hand(state, me).is_empty():
			draw(state, me, 1)
	for m: Dictionary in active_for(state, me):
		_effect(m).on_turn_start(state, m)


## Intenção -> tacada de verdade, com os efeitos aplicados.
static func resolve_intent(state: MatchState, angle: float, power: float, spin: Vector2, elevation: float = 0.0) -> Dictionary:
	var shot := {"angle": angle, "power": power, "spin": spin, "elevation": elevation}
	for m: Dictionary in active_for(state, state.turn_index):
		_effect(m).modify_shot(shot, state, m)
	return shot


## Física da próxima tacada de quem está na vez.
static func shot_params(state: MatchState) -> ShotParams:
	var p := ShotParams.new()
	if enabled(state):
		p.capture_scale = 1.0 + float(state.card_slots[state.turn_index]["perks"].get("capture", 0.0))
	for m: Dictionary in active_for(state, state.turn_index):
		_effect(m).modify_params(p, state, m)
	return p


static func aim_flags(state: MatchState, player: int) -> Dictionary:
	var out: Dictionary = {}
	if enabled(state) and int(state.card_slots[player]["perks"].get("guide", 0)) > 0:
		out["guide"] = 1
	for m: Dictionary in active_for(state, player):
		var flags: Dictionary = _effect(m).aim_flags()
		for k: String in flags:
			out[k] = maxi(int(out.get(k, 0)), int(flags[k]))
	return out


static func bot_error_scale(state: MatchState, player: int) -> float:
	var s: float = 1.0
	for m: Dictionary in active_for(state, player):
		s *= _effect(m).bot_error_scale()
	return s


## Chamado pelas regras antes de decidir se a vez passa.
static func modify_result(state: MatchState, result: Dictionary) -> void:
	for m: Dictionary in active_for(state, state.turn_index):
		_effect(m).modify_result(result, state, m)


## Depois da tacada: gasta os efeitos usados e dá carta por bola encaçapada.
static func after_shot(state: MatchState, shooter: int, result: Dictionary) -> void:
	if not enabled(state):
		return
	var kept: Array[Dictionary] = []
	for m: Dictionary in state.modifiers:
		if int(m["player"]) in [shooter, -1] and int(m["shots"]) > 0:
			m["shots"] = int(m["shots"]) - 1
		if int(m["shots"]) != 0:
			kept.append(m)
	state.modifiers = kept
	if not result["foul"]:
		result["cards_drawn"] = draw(state, shooter, int(result.get("own_pocketed", 0)))
	if not result["continue_turn"]:
		state.turn_started = false


# --- bots ---------------------------------------------------------------------------

## O bot joga as cartas dele. Devolve os ids jogados, na ordem.
static func bot_play(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Array[String]:
	var played: Array[String] = []
	if not enabled(state):
		return played
	var me: int = state.turn_index
	var max_cards: int = 1 if difficulty == 0 else 2
	var eagerness: float = [0.45, 0.7, 0.9][clampi(difficulty, 0, 2)]
	while played.size() < max_cards and rng.randf() < eagerness:
		var best: int = -1
		var best_value: float = 0.0
		for i: int in hand(state, me).size():
			if why_not(state, me, i) != "":
				continue
			var v: float = CardLibrary.get_card(hand(state, me)[i]).effect.bot_value(state, me) * rng.randf_range(0.6, 1.0)
			if v > best_value:
				best_value = v
				best = i
		if best < 0:
			break
		played.append(play(state, me, best))
	return played


## Começou a vez de alguém: os bots do outro time podem atrapalhar, no máximo uma carta cada.
## Devolve [{"player", "id"}], na ordem.
static func bots_react(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var played: Array[Dictionary] = []
	if not enabled(state):
		return played
	for bot: int in enemies(state, state.turn_index):
		if not bool(state.players[bot]["is_bot"]) or rng.randf() > [0.3, 0.5, 0.7][clampi(difficulty, 0, 2)]:
			continue
		var best: int = -1
		var enemy: int = -1
		var best_value: float = 0.0
		for i: int in hand(state, bot).size():
			var effect: CardEffect = CardLibrary.get_card(hand(state, bot)[i]).effect
			if not effect.can_react() or why_not(state, bot, i, state.turn_index) != "":
				continue
			var v: float = effect.bot_value(state, bot) * rng.randf_range(0.6, 1.0)
			if v > best_value:
				best_value = v
				best = i
				enemy = -1 if effect.random_enemy() else state.turn_index
		if best >= 0:
			played.append({"player": bot, "id": play(state, bot, best, -1, enemy)})
	return played
