class_name CardSystem
extends RefCounted
## Liga as cartas à partida. Código puro sobre o MatchState (vai rodar igual no
## servidor): mão, baralho, giz e os efeitos ativos.
##
## Como funciona:
##  - Cada jogador tem um baralho, uma mão e giz (a "energia" das cartas).
##  - Começo da vez: giz (e cartas) conforme `state.pace` (CardPace). Encaçapou bola sua: +1 carta por bola
##    (giz no lugar de cada carta que não veio, por mão cheia ou deck vazio, também na carta do começo da vez).
##  - Quem começa a vez sem nada que dê para jogar recebe uma carta que dá (pedido do dono: quase
##    sempre deve dar para jogar uma).
##  - Na sua vez, dá para jogar quantas cartas o giz deixar, antes da tacada.
##  - Cartas que atrapalham só valem enquanto alguém do outro time joga, com o giz que você
##    guardou: pegam a tacada que ele está preparando ou, com as bolas rolando, a próxima.
##    Os bots jogam as deles no comecinho da vez do inimigo, para não mexer na mira no meio.
##  - Carta usada descansa até o fim da tacada e vai para o descarte; acabou o baralho, o descarte volta
##    embaralhado. Sem o descanso, com 5 cartas dava para repetir a mesma sem parar na mesma vez.
##  - Lendária não se mistura no baralho: cada carta comprada tem a chance `pace.legendary` de ser a do
##    deck. Usou, foi embora até o fim da partida.
##  - Carta roubada volta para o deck do dono depois de usada.
##  - Na sua vez, dá para vender carta da mão pelo giz que ela custa (`sell`).
##  - Defesa (Escudo, Espelho): só uma por vez, e em segredo. O outro time não vê a jogada, o efeito, nem
##    a carta e o giz gastos (`is_secret`, `seen_hand`, `seen_chalk`) até ela segurar alguma coisa. Tem prazo em
##    rodadas (`GuardEffect.rounds`), que também acaba em segredo.

const MAX_HAND: int = 5
const MAX_CHALK: int = 5
const CHALK_FOR_CARD: int = 1 ## giz por carta ganha que não veio
const GUARDED: String = "Você já está protegido"


# --- preparação ------------------------------------------------------------------

## Liga as cartas nesta partida. `decks[i]` é o baralho do jogador i e `perks[i]`
## os bônus dele: {"chalk", "chalk_gain", "hand", "guide", "capture", "power": id do poder,
## "plan": inimigo que usa todas as cartas (RivalPlan)}. O ritmo sai de
## `state.pace`: para mudar, troque antes de chamar.
static func setup(state: MatchState, decks: Array, perks: Array, seed_value: int) -> void:
	state.card_rng.seed = seed_value
	state.card_slots.clear()
	state.modifiers.clear()
	state.turn_started = false
	for i: int in state.players.size():
		var perk: Dictionary = perks[i] if i < perks.size() else {}
		var deck: Array[String] = []
		var legends: Array[String] = []
		for id: String in decks[i]:
			(legends if CardLibrary.is_legendary(id) else deck).append(id)
		_shuffle(deck, state.card_rng)
		state.card_slots.append({
			"deck": deck,
			"hand": [] as Array[String],
			"discard": [] as Array[String],
			"resting": [] as Array[String], # usadas nesta tacada
			"legends": legends,
			"borrowed": [], # roubadas que ainda não usou: [carta, dono]
			"chalk": int(state.pace["start_chalk"]) + int(perk.get("chalk", 0)),
			"perks": perk.duplicate(),
			"power": String(perk.get("power", CardLibrary.FIRST_POWER)),
			"charge": 0,
			"misses": 0,
			"played": false, # já teve a primeira vez dele
			"turns": 0, # vezes que ele já terminou
		})
		if perk.get("plan", false):
			RivalPlan.setup(state.card_slots[i], decks[i])
		draw(state, i, int(state.pace["start_hand"]) + int(perk.get("hand", 0)))
	if state.pace["specials"]:
		SpecialBalls.deal(state)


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
	if not enabled(state) or player < 0: # -1 = só está assistindo
		return []
	return state.card_slots[player]["hand"]


static func chalk(state: MatchState, player: int) -> int:
	return int(state.card_slots[player]["chalk"]) if enabled(state) and player >= 0 else 0


static func add_chalk(state: MatchState, player: int, amount: int) -> void:
	var slot: Dictionary = state.card_slots[player]
	slot["chalk"] = clampi(int(slot["chalk"]) + amount, 0, MAX_CHALK)


## A lendária já pode aparecer? Só depois de `pace.legendary_after` rodadas completas, em que todos na mesa
## jogaram (pedido do dono): antes disso, uma só acabava com a partida sem o outro lado ter jogado.
static func legends_out(state: MatchState) -> bool:
	return state.card_slots.all(func(slot: Dictionary) -> bool: return int(slot["turns"]) >= int(state.pace["legendary_after"]))


## Quantas bolas a mais que o outro lado o jogador ainda tem na mesa (0 = empatado ou na frente, até 5).
static func behind(state: MatchState, player: int) -> int:
	var side: int = int(state.players[player]["side"])
	if state.side_groups[side] == MatchState.Group.NONE:
		return 0
	return clampi(state.remaining_in_group(state.side_groups[side]) - state.remaining_in_group(state.side_groups[1 - side]), 0, 5)


## Quem está perdendo compra cartas melhores (pedido do dono): quanto maior a desvantagem, maior a chance de
## vir a mais rara do baralho, em vez da de cima. O topo é o fim da lista.
static func _take_top(state: MatchState, player: int, deck: Array[String]) -> String:
	var best: int = deck.size() - 1
	if state.card_rng.randf() < behind(state, player) * float(state.pace["luck"]):
		for i: int in range(deck.size() - 1, -1, -1):
			if CardLibrary.get_card(deck[i]).rarity > CardLibrary.get_card(deck[best]).rarity:
				best = i
	return deck.pop_at(best)


## Compra até `count` cartas. Devolve quantas vieram.
static func draw(state: MatchState, player: int, count: int) -> int:
	var slot: Dictionary = state.card_slots[player]
	var deck: Array[String] = slot["deck"]
	var in_hand: Array[String] = slot["hand"]
	var discard: Array[String] = slot["discard"]
	var drawn: int = 0
	var legends: Array[String] = slot["legends"]
	var chance: float = 0.0
	if not legends.is_empty() and legends_out(state):
		chance = float(state.pace["legendary"]) * (1.0 + behind(state, player) * float(state.pace["legendary_luck"]))
	while drawn < count and in_hand.size() < MAX_HAND:
		if not legends.is_empty() and state.card_rng.randf() < chance:
			in_hand.append(legends.pop_back())
			drawn += 1
			continue
		if deck.is_empty():
			if discard.is_empty():
				break
			deck.append_array(discard)
			discard.clear()
			_shuffle(deck, state.card_rng)
		in_hand.append(_take_top(state, player, deck))
		drawn += 1
	return drawn


## Tem carta para comprar? (a chance de vir a lendária não conta)
static func can_draw(state: MatchState, player: int) -> bool:
	var slot: Dictionary = state.card_slots[player]
	return not (slot["deck"].is_empty() and slot["discard"].is_empty())


## O resto do baralho, fora a mão, a lendária e as que descansam: o que a Carta na Manga mostra. Em ordem de nome, para
## não contar qual vem primeiro.
static func pile(state: MatchState, player: int) -> Array[String]:
	var out: Array[String] = []
	out.append_array(state.card_slots[player]["deck"])
	out.append_array(state.card_slots[player]["discard"])
	out.sort()
	return out


## As cartas entre as quais `player` está escolhendo: a mão do inimigo (Mão Leve) ou o próprio baralho.
static func steal_options(state: MatchState, player: int) -> Array[String]:
	var from: int = stealing_from(state, player)
	return [] as Array[String] if from < 0 else pile(state, player) if from == player else hand(state, from)


## Tira da mão de `player` para a pilha certa do dono: a usada (`used`) descansa, a trocada vai direto
## para o descarte.
static func put_away(state: MatchState, player: int, id: String, used: bool) -> void:
	var owner: int = _take_loan(state, player, id)
	var slot: Dictionary = state.card_slots[owner if owner >= 0 else player]
	if CardLibrary.is_legendary(id):
		if not used:
			(slot["legends"] as Array[String]).append(id)
		return
	(slot["resting" if used else "discard"] as Array[String]).append(id)


## Se `player` está com esta carta por roubo, encerra o empréstimo e diz de quem ela é (-1 = é dele).
static func _take_loan(state: MatchState, player: int, id: String) -> int:
	var loans: Array = state.card_slots[player]["borrowed"]
	for i: int in loans.size():
		if loans[i][0] == id:
			return int(loans.pop_at(i)[1])
	return -1


## Por que não dá para vender esta carta agora ("" = dá).
static func why_not_sell(state: MatchState, player: int, index: int) -> String:
	if not enabled(state) or state.is_over() or index < 0 or index >= hand(state, player).size():
		return "Não dá para vender"
	if player != state.turn_index:
		return "Só na sua vez"
	if state.shot_running:
		return "Espere as bolas pararem"
	if CardLibrary.get_card(hand(state, player)[index]).cost <= 0:
		return "Custa 0: não rende giz"
	if chalk(state, player) >= MAX_CHALK:
		return "Seu giz já está cheio"
	return ""


## Quanto giz a carta `index` rende: o que ela custa, até encher.
static func sell_value(state: MatchState, player: int, index: int) -> int:
	return mini(CardLibrary.get_card(hand(state, player)[index]).cost, MAX_CHALK - chalk(state, player))


## Vende a carta `index` da mão: ela vira o giz que custa (pedido do dono). É como se tivesse sido usada:
## descansa até o fim da tacada, a lendária não volta mais e a roubada vai para o dono. Assim, vender,
## comprar e vender de novo na mesma tacada não rende giz sem fim. Devolve o giz ganho (0 = não podia).
static func sell(state: MatchState, player: int, index: int) -> int:
	if why_not_sell(state, player, index) != "":
		return 0
	var gain: int = sell_value(state, player, index)
	put_away(state, player, hand(state, player).pop_at(index), true)
	add_chalk(state, player, gain)
	return gain


static func _can_play_any(state: MatchState, player: int) -> bool:
	for i: int in hand(state, player).size():
		if why_not(state, player, i) == "":
			return true
	return false


## Compra a primeira carta do baralho que dá para jogar agora. false = mão cheia ou não tem nenhuma.
static func _draw_playable(state: MatchState, player: int) -> bool:
	var slot: Dictionary = state.card_slots[player]
	var in_hand: Array[String] = slot["hand"]
	if in_hand.size() >= MAX_HAND:
		return false
	for pile: String in ["deck", "discard"]:
		var cards: Array[String] = slot[pile]
		for i: int in range(cards.size() - 1, -1, -1):
			in_hand.append(cards[i])
			if why_not(state, player, in_hand.size() - 1) == "":
				cards.remove_at(i)
				return true
			in_hand.pop_back()
	return false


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
		if state.shot_running and card.effect.changes_table():
			return "Espere as bolas pararem"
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
	if card.effect.guards() != "" and guard_on(state, player) != "":
		return "%s: %s" % [GUARDED, CardLibrary.get_card(guard_on(state, player)).title]
	if _already_active(state, target_player(state, player, card, enemy), card):
		return "Este efeito já está ativo"
	return "" if card.effect.can_play(state, player, enemy) else card.effect.why_not(state, player, enemy)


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
## (-1 = a mais útil), `enemy`, o inimigo (-1 = o próximo a jogar) e `balls`, as bolas
## escolhidas (vazio = as melhores). Devolve o id da carta, ou "" se não podia; o que
## aconteceu com ela fica em `state.last_play`.
static func play(state: MatchState, player: int, index: int, pocket: int = -1, enemy: int = -1, balls: Array[int] = []) -> String:
	if why_not(state, player, index, enemy) != "" or pocket < -1 or pocket >= SimTable.pockets().size():
		return ""
	var slot: Dictionary = state.card_slots[player]
	var cards: Array[String] = slot["hand"]
	var card: CardData = CardLibrary.get_card(cards[index])
	if card.effect.needs_balls() > 0:
		if balls.is_empty():
			balls = card.effect.pick_balls(state, player)
		if not _balls_valid(state, player, card, balls):
			return ""
	enemy = victim(state, player, index, enemy)
	cards.remove_at(index)
	put_away(state, player, card.id, true)
	RivalPlan.used(state, player, card.id)
	slot["chalk"] = int(slot["chalk"]) - card.cost
	state.last_play = _new_play(card.id, player, enemy, target_player(state, player, card, enemy))
	var by: int = player
	if enemy >= 0:
		var how: String = _spend_guard(state, enemy)
		if how == "":
			add_charge(state, enemy, CHARGE_HIT)
		state.last_play["how"] = how
		if how == "blocked":
			# O Escudo fica com o giz que a carta custou
			var before: int = chalk(state, enemy)
			add_chalk(state, enemy, card.cost)
			state.last_play["count"] = chalk(state, enemy) - before
			return card.id
		if how == "reflected":
			by = enemy
			enemy = player
			state.last_play["on"] = player
			if not card.effect.can_play(state, by, enemy):
				state.last_play["hit"] = false
				return card.id # não há o que devolver (roubar de quem não tem carta, por exemplo)
	_apply(state, card, by, enemy, pocket, balls)
	return card.id


static func _new_play(id: String, by: int, to: int, on: int) -> Dictionary:
	return {"id": id, "by": by, "to": to, "on": on, "how": "", "hit": true, "count": -1, "taken": [], "extra": [], "extra_on": []}


static func _balls_valid(state: MatchState, player: int, card: CardData, balls: Array[int]) -> bool:
	if balls.size() != card.effect.needs_balls():
		return false
	for i: int in balls.size():
		if balls[i] < 1 or balls[i] == 8 or balls.find(balls[i]) != i:
			return false
		var b: SimBall = state.ball(balls[i])
		if b == null or b.pocketed:
			return false
	if balls.size() == 2 and not card.effect.pair_ok(state, player, balls[0], balls[1]):
		return false
	return balls.all(func(id: int) -> bool: return card.effect.ball_ok(state, player, id))


## A defesa que está protegendo o jogador ("" = nenhuma).
static func guard_on(state: MatchState, player: int) -> String:
	for m: Dictionary in state.modifiers:
		if int(m["player"]) == player and _effect(m).guards() != "":
			return m["card"]
	return ""


## Quantas rodadas a defesa do jogador ainda dura (0 = acaba no fim desta vez).
static func guard_rounds(state: MatchState, player: int) -> int:
	for m: Dictionary in state.modifiers:
		if int(m["player"]) == player and _effect(m) is GuardEffect:
			return (_effect(m) as GuardEffect).rounds_left(m)
	return 0


## Os dois são do mesmo time? `viewer` -1 = só assistindo: de nenhum.
static func same_side(state: MatchState, viewer: int, player: int) -> bool:
	return viewer >= 0 and int(state.players[viewer]["side"]) == int(state.players[player]["side"])


## Este efeito é segredo para `viewer`? As defesas, para quem não é do time: senão ninguém jogaria
## carta contra quem está protegido (pedido do dono).
static func is_secret(state: MatchState, mod: Dictionary, viewer: int) -> bool:
	return _effect(mod).guards() != "" and not same_side(state, viewer, int(mod["player"]))


## A jogada `play` (como em `MatchState.last_play`) é segredo para `viewer`?
static func is_secret_play(state: MatchState, play: Dictionary, viewer: int) -> bool:
	return CardLibrary.get_card(play["id"]).effect.guards() != "" and not same_side(state, viewer, int(play["by"]))


## As jogadas que `viewer` pode ver.
static func seen_plays(state: MatchState, plays: Array[Dictionary], viewer: int) -> Array[Dictionary]:
	return plays.filter(func(p: Dictionary) -> bool: return not is_secret_play(state, p, viewer))


## Quantas cartas `viewer` acha que `player` tem: a defesa escondida ainda conta como na mão.
static func seen_hand(state: MatchState, viewer: int, player: int) -> int:
	var hidden: int = 0
	for m: Dictionary in state.modifiers:
		if int(m["player"]) == player and is_secret(state, m, viewer):
			hidden += 1
	return mini(hand(state, player).size() + hidden, MAX_HAND)


## Quanto giz `viewer` acha que `player` tem: sem contar o que a defesa escondida custou.
static func seen_chalk(state: MatchState, viewer: int, player: int) -> int:
	var hidden: int = 0
	for m: Dictionary in state.modifiers:
		if int(m["player"]) == player and is_secret(state, m, viewer):
			hidden += CardLibrary.get_card(m["card"]).cost
	return mini(chalk(state, player) + hidden, MAX_CHALK)


## Gasta o Escudo ou o Espelho de quem ia levar a carta. Devolve o que ele fez ("" = não tem).
static func _spend_guard(state: MatchState, who: int) -> String:
	for i: int in state.modifiers.size():
		var how: String = _effect(state.modifiers[i]).guards()
		if how != "" and int(state.modifiers[i]["player"]) == who:
			state.modifiers.remove_at(i)
			return how
	return ""


## Põe o efeito na mesa. `player` é de quem ele parte (com o Espelho, quem ia levar).
static func _apply(state: MatchState, card: CardData, player: int, enemy: int, pocket: int = -1, balls: Array[int] = []) -> void:
	card.effect.on_play(state, player, enemy)
	if card.effect.target == CardEffect.Target.INSTANT:
		if not balls.is_empty():
			card.effect.on_balls(state, balls)
		return
	var who: int = target_player(state, player, card, enemy)
	# Contra quem acabou de tacar: esta tacada já foi, vale a próxima
	var late: int = 1 if state.shot_running and who == state.turn_index and card.effect.shots > 0 else 0
	add_modifier(state, card.id, who, card.effect.shots + late)
	var data: Dictionary = card.effect.new_data(state, who)
	if card.effect.turns > 0:
		data["turns"] = card.effect.turns
		if state.shot_running and who == state.turn_index:
			data["late"] = 1 # a tacada que está rolando não conta: se ela acabar com a vez, vale a próxima
	if card.effect.needs_side():
		data["side"] = pocket if pocket >= 0 and pocket < 4 else card.effect.pick_side(state, who)
	if card.effect.needs_pocket():
		data = data.merged( {"pocket": pocket if pocket >= 0 else BlockedPocketEffect.best_pocket(state, int(state.players[who]["side"])), "chosen": true})
	for i: int in balls.size():
		data["ball%d" % i] = balls[i]
	state.modifiers[-1]["data"] = data
	state.modifiers[-1]["by"] = player
	if card.effect.always_on(): # outra na mesma caçapa: ela passa a ser de quem jogou por último
		var newest: Dictionary = state.modifiers.pop_back()
		state.modifiers = state.modifiers.filter(func(m: Dictionary) -> bool:
			return m["card"] != card.id or m["data"].get("pocket", -1) != data["pocket"])
		state.modifiers.append(newest)


## Solta o efeito da carta `id` sem gastar nada (Baralho Maluco, Maldição): em quem jogou,
## se ela ajuda, ou em `enemy`, se atrapalha. Não repete o que a pessoa já está sofrendo.
static func apply_free(state: MatchState, id: String, player: int, enemy: int) -> void:
	var card: CardData = CardLibrary.get_card(id)
	if not _already_active(state, target_player(state, player, card, enemy), card):
		var balls: Array[int] = []
		if card.effect.needs_balls() > 0:
			balls = card.effect.pick_balls(state, player)
		_apply(state, card, player, enemy, -1, balls)


# --- barra de poder ------------------------------------------------------------------

const FULL_CHARGE: int = 100
const CHARGE_MISS: int = 15
const CHARGE_FOUL: int = 22
const CHARGE_POCKET: int = 5
const CHARGE_HIT: int = 8 # levou carta de um inimigo
const CHARGE_STREAK: int = 5 # a mais por erro seguido, até 3
const CHARGE_BEHIND: float = 0.3 # a mais por bola que você tem a mais que o inimigo


static func has_power(state: MatchState) -> bool:
	return enabled(state) and bool(state.pace["power"])


static func charge(state: MatchState, player: int) -> int:
	return int(state.card_slots[player]["charge"]) if has_power(state) and player >= 0 else 0


static func power(state: MatchState, player: int) -> String:
	return state.card_slots[player]["power"] if has_power(state) and player >= 0 else ""


## Quantas vezes mais rápido a barra enche: cada bola que você tem a mais na mesa acelera.
static func charge_speed(state: MatchState, player: int) -> float:
	return 1.0 + CHARGE_BEHIND * behind(state, player)


static func add_charge(state: MatchState, player: int, amount: int) -> void:
	if has_power(state):
		var slot: Dictionary = state.card_slots[player]
		slot["charge"] = mini(int(slot["charge"]) + roundi(amount * charge_speed(state, player)), FULL_CHARGE)


## Errar enche bastante, errar seguido enche mais; acertar enche só um pouquinho.
static func _charge_after(state: MatchState, shooter: int, result: Dictionary) -> void:
	var slot: Dictionary = state.card_slots[shooter]
	if int(result["own_pocketed"]) > 0 and not result["foul"]:
		slot["misses"] = 0
		add_charge(state, shooter, CHARGE_POCKET)
		return
	var streak: int = mini(int(slot["misses"]), 3)
	slot["misses"] = int(slot["misses"]) + 1
	add_charge(state, shooter, (CHARGE_FOUL if result["foul"] else CHARGE_MISS) + streak * CHARGE_STREAK)


## Por que não dá para usar o poder agora ("" = dá).
static func why_not_power(state: MatchState, player: int) -> String:
	if not has_power(state) or state.is_over():
		return "Poder desligado"
	if player != state.turn_index:
		return "Só na sua vez"
	if state.shot_running:
		return "Espere as bolas pararem"
	if charge(state, player) < FULL_CHARGE:
		return "Erre, leve cartas ou fique para trás para encher"
	var card: CardData = CardLibrary.get_card(power(state, player))
	var enemy: int = next_enemy(state, player)
	return "" if card.effect.can_play(state, player, enemy) else card.effect.why_not(state, player, enemy)


## Usa o poder com a barra cheia. Escudo e Espelho não param poder. Devolve o id ou "".
static func use_power(state: MatchState, player: int) -> String:
	if why_not_power(state, player) != "":
		return ""
	var card: CardData = CardLibrary.get_card(power(state, player))
	state.card_slots[player]["charge"] = 0
	state.last_play = _new_play(card.id, player, power_victim(state, player, card.id), player)
	_apply(state, card, player, next_enemy(state, player))
	return card.id


## Em quem cai o poder `id` de `player` (-1 = não é contra ninguém).
static func power_victim(state: MatchState, player: int, id: String) -> int:
	return next_enemy(state, player) if CardLibrary.get_card(id).effect.hits_enemy() else -1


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
	return int(state.card_slots[player].get("stealing", -1)) if enabled(state) and player >= 0 else -1


## Rouba a carta escolhida ("" = uma qualquer). Devolve o id, ou "" se ela não está mais lá:
## aí a escolha continua aberta, a não ser que a mão tenha acabado.
static func steal(state: MatchState, player: int, card_id: String = "") -> String:
	var from: int = stealing_from(state, player)
	if from < 0:
		return ""
	var theirs: Array[String] = steal_options(state, player)
	var i: int = theirs.find(card_id)
	if card_id == "" and not theirs.is_empty():
		i = state.card_rng.randi_range(0, theirs.size() - 1)
	if i < 0 and not theirs.is_empty():
		return ""
	state.card_slots[player].erase("stealing")
	if i < 0:
		return ""
	if from == player: # do próprio baralho (Carta na Manga)
		for name: String in ["deck", "discard"]:
			if theirs[i] in state.card_slots[player][name]:
				(state.card_slots[player][name] as Array[String]).erase(theirs[i])
				break
		hand(state, player).append(theirs[i])
		return theirs[i]
	return take_card(state, player, from, i)


## Passa a carta `index` da mão de `from` para a de `player`, e lembra de quem ela é. Devolve o id.
static func take_card(state: MatchState, player: int, from: int, index: int) -> String:
	var id: String = hand(state, from).pop_at(index)
	hand(state, player).append(id)
	var owner: int = _take_loan(state, from, id)
	if owner != player:
		(state.card_slots[player]["borrowed"] as Array).append([id, owner if owner >= 0 else from])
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
		for m: Dictionary in state.modifiers:
			if int(m["player"]) == me:
				_effect(m).on_new_turn(m)
		add_chalk(state, me, int(state.pace["chalk_per_turn"]) + int(state.card_slots[me]["perks"].get("chalk_gain", 0)))
		var slot: Dictionary = state.card_slots[me]
		var due: int = int(state.pace["cards_per_turn"]) if slot["played"] else 0
		slot["played"] = true
		if not _can_play_any(state, me) and _draw_playable(state, me):
			due -= 1
		due -= draw(state, me, due)
		if due > 0:
			add_chalk(state, me, due * CHALK_FOR_CARD)
		if hand(state, me).is_empty():
			draw(state, me, 1)
	for m: Dictionary in active_for(state, me):
		_effect(m).on_turn_start(state, m)


## Intenção -> tacada de verdade, com os efeitos aplicados.
static func resolve_intent(state: MatchState, angle: float, power: float, spin: Vector2, elevation: float = 0.0) -> Dictionary:
	var shot := {"angle": angle, "power": power, "spin": spin, "elevation": elevation}
	state.before_shot.clear()
	for b: SimBall in state.balls:
		state.before_shot.append([b.id, b.pos, b.pocketed])
	for m: Dictionary in active_for(state, state.turn_index):
		_effect(m).modify_shot(shot, state, m)
	return shot


## Física da próxima tacada de quem está na vez.
static func shot_params(state: MatchState) -> ShotParams:
	var p := ShotParams.new()
	if enabled(state):
		p.capture_scale = 1.0 + float(state.card_slots[state.turn_index]["perks"].get("capture", 0.0))
		SpecialBalls.add_hooks(state, p)
	for m: Dictionary in state.modifiers:
		if int(m["player"]) in [state.turn_index, -1] or _effect(m).always_on():
			_effect(m).modify_params(p, state, m)
	return p


## A Segunda Chance está valendo nesta tacada?
static func can_rewind(state: MatchState) -> bool:
	for m: Dictionary in active_for(state, state.turn_index):
		if _effect(m) is SecondChanceEffect:
			return true
	return false


## O que cair nesta tacada não conta? (Maldição)
static func voids_pockets(state: MatchState) -> bool:
	return active_for(state, state.turn_index).any(func(m: Dictionary) -> bool: return _effect(m).voids_pockets())


## Um efeito desta tacada impede de perder pela 8? (Mesa Torta)
static func saves_eight(state: MatchState) -> bool:
	for m: Dictionary in active_for(state, state.turn_index):
		if _effect(m).saves_eight():
			return true
	return false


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
		if int(m["player"]) == shooter and (m["data"] as Dictionary).has("turns"):
			if not (m["data"] as Dictionary).erase("late") and not result["continue_turn"]:
				m["data"]["turns"] = int(m["data"]["turns"]) - 1
		if int(m["shots"]) != 0 and not (int(m["player"]) == shooter and not result["continue_turn"] and _effect(m).is_spent(m)):
			kept.append(m)
	state.modifiers = kept
	if result.get("frozen", false):
		add_modifier(state, "ice_table", -1, 2)
	for slot: Dictionary in state.card_slots:
		(slot["discard"] as Array[String]).append_array(slot["resting"])
		slot["resting"].clear()
	if not result["foul"]:
		var won: int = int(result.get("own_pocketed", 0)) + int(result.get("gold", 0))
		var drawn: int = draw(state, shooter, won)
		result["cards_drawn"] = drawn
		if drawn < won:
			var before: int = chalk(state, shooter)
			add_chalk(state, shooter, (won - drawn) * CHALK_FOR_CARD)
			result["chalk_gained"] = chalk(state, shooter) - before
		if int(result.get("own_pocketed", 0)) > 0:
			add_chalk(state, shooter, int(state.pace.get("chalk_per_hit", 0)))
	if has_power(state) and not result.get("rewind", false):
		_charge_after(state, shooter, result)
	if not result["continue_turn"]:
		state.turn_started = false
		state.card_slots[shooter]["turns"] = int(state.card_slots[shooter]["turns"]) + 1


# --- bots ---------------------------------------------------------------------------

## O bot joga as cartas dele. Devolve as jogadas na ordem, como em `MatchState.last_play`.
static func bot_play(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var played: Array[Dictionary] = []
	if not enabled(state):
		return played
	var me: int = state.turn_index
	if why_not_power(state, me) == "" and CardLibrary.get_card(power(state, me)).effect.bot_value(state, me) > 0.0:
		use_power(state, me)
		played.append(state.last_play)
	var max_cards: int = 1 if difficulty == 0 else 2
	var eagerness: float = [0.45, 0.7, 0.9][clampi(difficulty, 0, 2)]
	var used: int = 0
	while used < RivalPlan.per_turn(state):
		var planned: int = RivalPlan.next(state, me, false)
		if planned < 0 or play(state, me, planned) == "":
			break
		used += 1
		played.append(state.last_play)
	while used < max_cards and rng.randf() < eagerness:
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
		used += 1
		if play(state, me, best) == "":
			break
		played.append(state.last_play)
	return played


## Começou a vez de alguém: os bots do outro time podem atrapalhar, no máximo uma carta cada.
## Devolve as jogadas na ordem, como em `MatchState.last_play`, com "player" (quem jogou).
static func bots_react(state: MatchState, difficulty: int, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var played: Array[Dictionary] = []
	if not enabled(state):
		return played
	for bot: int in enemies(state, state.turn_index):
		if not bool(state.players[bot]["is_bot"]):
			continue
		if not RivalPlan.todo(state, bot).is_empty() and (RivalPlan.is_late(state) or rng.randf() < RivalPlan.REACT_CHANCE):
			var planned: int = RivalPlan.next(state, bot, true, state.turn_index)
			if planned >= 0 and play(state, bot, planned, -1, state.turn_index) != "":
				played.append(state.last_play.merged({"player": bot}))
				continue
		if rng.randf() > [0.3, 0.5, 0.7][clampi(difficulty, 0, 2)]:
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
			var id: String = play(state, bot, best, -1, enemy)
			if id != "":
				played.append(state.last_play.merged({"player": bot}))
	return played
