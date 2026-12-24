class_name RivalPlan
extends RefCounted
## O plano dos inimigos controlados pelo jogo, na história e no Solo (pedido do dono: "um pouco mais
## injusto"): usar cada carta do deck pelo menos uma vez na partida e, antes de tudo, a mais forte dele, que é a
## lendária se ele tem uma. A sorte não atrapalha: a carta que falta aparece na mão no lugar de outra, e o giz
## que faltar para ela aparece junto. Quem joga, o parceiro e os bots das salas online não têm nada disso.
##
## A lendária também espera as rodadas de `CardSystem.legends_out`: partida que acaba antes fica sem ela.
##
## Mora em `card_slots[i]["todo"]`: as cartas que faltam usar, da mais forte para a mais fraca.
## Código puro. Quem liga é o perk "plan" em `CardSystem.setup`; quem joga são `CardSystem.bot_play` e
## `bots_react`.

const CARDS_PER_TURN: int = 2 ## por tacada, na vez dele
const CARDS_IN_HURRY: int = 3 ## na dupla, em que cada um joga menos vezes, e com a partida acabando
const REACT_CHANCE: float = 0.6 ## de atrapalhar cada tacada sua, enquanto falta carta dessas
const GOOD: float = 0.5 ## a mais forte espera um momento com `bot_value` a partir daqui


static func setup(slot: Dictionary, deck: Array) -> void:
	var todo: Array[String] = []
	todo.assign(deck)
	todo.sort_custom(func(a: String, b: String) -> bool: return strength(a) > strength(b))
	slot["todo"] = todo
	slot["best"] = todo[0] if not todo.is_empty() else ""


static func strength(id: String) -> int:
	var card: CardData = CardLibrary.get_card(id)
	return card.rarity * 10 + card.cost


## As cartas que faltam para `player` (vazio = sem plano, ou já usou todas).
static func todo(state: MatchState, player: int) -> Array:
	return state.card_slots[player].get("todo", [])


static func used(state: MatchState, player: int, id: String) -> void:
	todo(state, player).erase(id)


## A partida está para acabar? Aí não dá mais para esperar o melhor momento.
static func is_late(state: MatchState) -> bool:
	return state.side_groups.any(func(g: int) -> bool: return g != MatchState.Group.NONE and state.remaining_in_group(g) <= 1)


static func per_turn(state: MatchState) -> int:
	return CARDS_IN_HURRY if state.players.size() > 2 or is_late(state) else CARDS_PER_TURN


## Põe na mão a próxima carta do plano que dá para jogar agora, com o giz dela. Devolve o lugar na mão
## (-1 = nenhuma). `react`: as de atrapalhar, na vez do outro lado.
static func next(state: MatchState, player: int, react: bool, enemy: int = -1) -> int:
	for id: String in todo(state, player):
		var card: CardData = CardLibrary.get_card(id)
		if card.effect.can_react() != react or not _is_time(state, player, card):
			continue
		var i: int = _fetch(state, player, id, enemy)
		if i >= 0:
			return i
	return -1


static func _is_time(state: MatchState, player: int, card: CardData) -> bool:
	var value: float = card.effect.bot_value(state, player)
	if state.is_break and not card.effect.can_react():
		# Na saída, só o que não se perde: efeito na hora, defesa ou o que ajuda a espalhar
		return not CardLibrary.is_legendary(card.id) \
			and (card.effect.target == CardEffect.Target.INSTANT or card.effect.guards() != "" or value > 1.0)
	return value > 0.0 and (value >= GOOD or is_late(state) or card.id != state.card_slots[player]["best"])


## Traz `id` para a mão, no lugar de uma que não faz falta, se der para jogar agora. Não deu, fica tudo como estava.
static func _fetch(state: MatchState, player: int, id: String, enemy: int) -> int:
	var slot: Dictionary = state.card_slots[player]
	var cards: Array[String] = slot["hand"]
	var chalk: int = slot["chalk"]
	var at: int = cards.find(id)
	var out: String = "" # a que cedeu o lugar
	var pile: Array[String] = []
	if at < 0:
		for name: String in ["legends", "deck", "discard"]:
			if name == "legends" and not CardSystem.legends_out(state):
				continue
			if id in slot[name]:
				pile = slot[name]
				break
		if not id in pile:
			return -1 # roubaram, ou descansa até o fim da tacada
		for i: int in cards.size():
			if not cards[i] in slot["todo"] or i == cards.size() - 1:
				out = cards[i]
				at = i
				break
		if at < 0:
			at = 0
			cards.append(id)
		else:
			cards[at] = id
	slot["chalk"] = maxi(chalk, CardLibrary.get_card(id).cost)
	if CardSystem.why_not(state, player, at, enemy) != "":
		slot["chalk"] = chalk
		if not pile.is_empty():
			if out == "":
				cards.pop_back()
			else:
				cards[at] = out
		return -1
	if not pile.is_empty():
		pile.erase(id)
		if out != "":
			CardSystem.put_away(state, player, out, false)
	return at
