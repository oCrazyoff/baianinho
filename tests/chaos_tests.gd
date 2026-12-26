class_name ChaosTests
extends RefCounted
## Testes das cartas novas, da barra de poder e das bolas especiais.

const C = preload("res://simulation/constants.gd")
const G := MatchState.Group


## Partida de dois com grupos definidos; `cards` na mão dos dois, giz cheio, sem sorte nem bolas especiais.
static func _match(cards: Array[String]) -> MatchState:
	var s := MatchState.create([{"name": "A", "side": 0, "is_bot": false, "difficulty": 1}, {"name": "B", "side": 1, "is_bot": false, "difficulty": 1}] as Array[Dictionary])
	s.pace = CardPace.CHAOS.merged({"legendary": 0.0, "specials": false}, true)
	CardSystem.setup(s, [CardLibrary.unlocked_ids(99), CardLibrary.unlocked_ids(99)], [], 3)
	for slot: Dictionary in s.card_slots:
		(slot["hand"] as Array[String]).assign(cards)
		slot["chalk"] = CardSystem.MAX_CHALK
	s.is_break = false
	s.turn_started = true
	s.side_groups = [G.SOLIDS, G.STRIPES]
	return s


## Só estas bolas na mesa: {id: posição}. O resto conta como encaçapado.
static func _only(s: MatchState, places: Dictionary) -> void:
	for b: SimBall in s.balls:
		b.pocketed = not places.has(b.id)
		if places.has(b.id):
			b.pos = places[b.id]


static func _shoot(s: MatchState, angle: float, power: float, spin: Vector2 = Vector2.ZERO) -> Array[Dictionary]:
	var params := CardSystem.shot_params(s)
	var shot := CardSystem.resolve_intent(s, angle, power, spin)
	PhysicsStep.strike(s.balls, shot["angle"], shot["power"], shot["spin"])
	return PhysicsStep.simulate_to_rest(s.balls, C.MAX_SIM_TICKS, params)


static func _has(events: Array[Dictionary], type: String) -> bool:
	return events.any(func(e: Dictionary) -> bool: return e["type"] == type)


static func quick_cards() -> String:
	var s := _match(["recycle", "chalk_tax", "long_aim"])
	if CardSystem.play(s, 0, 0) != "recycle" or CardSystem.hand(s, 0).size() != 2:
		return "Reciclagem não trocou a mão"
	s = _match(["chalk_tax"])
	s.card_slots[0]["chalk"] = 1
	if CardSystem.play(s, 0, 0) != "chalk_tax" or CardSystem.chalk(s, 0) != 3 or CardSystem.chalk(s, 1) != 2:
		return "Imposto cobrou errado: %d e %d" % [CardSystem.chalk(s, 0), CardSystem.chalk(s, 1)]
	s = _match(["swap_fate"])
	if CardSystem.why_not(s, 0, 0) == "":
		return "Troca de Destino para quem não está perdendo"
	s.ball(9).pocketed = true
	if CardSystem.play(s, 0, 0) != "swap_fate" or s.side_groups[0] != G.STRIPES or s.side_groups[1] != G.SOLIDS:
		return "Troca de Destino não trocou os grupos"
	if not s.card_slots[0]["discard"].is_empty():
		return "lendária usada foi para o descarte"
	s = _match(["crazy_deck"])
	CardSystem.play(s, 0, 0)
	if s.last_play["extra"].size() != 5 or s.last_play["extra_on"] != [0, 0, 0, 1, 1] or s.modifiers.size() != 5:
		return "Baralho Maluco soltou %s" % [s.last_play["extra"]]
	return ""


static func guards() -> String:
	var s := _match(["shaky_hand", "chalk_shield", "mirror"])
	CardSystem.add_modifier(s, "chalk_shield", 1, -1)
	s.turn_index = 1
	if CardSystem.play(s, 0, 0) != "shaky_hand" or s.last_play["how"] != "blocked" or not s.modifiers.is_empty():
		return "Escudo não bloqueou"
	s = _match(["shaky_hand", "light_fingers", "long_aim"])
	CardSystem.add_modifier(s, "mirror", 1, -1)
	s.turn_index = 1
	CardSystem.play(s, 0, 0)
	if s.last_play["how"] != "reflected" or not CardSystem.aim_flags(s, 0).has("shaky") or CardSystem.aim_flags(s, 1).has("shaky"):
		return "Espelho não devolveu"
	CardSystem.add_modifier(s, "mirror", 1, -1)
	s.turn_index = 0
	CardSystem.play(s, 0, 0)
	return "" if CardSystem.stealing_from(s, 1) == 0 and CardSystem.stealing_from(s, 0) < 0 else "Espelho não devolveu a Mão Leve"


## Uma defesa por vez, e o outro time não descobre: nem pelo efeito, nem pela mão, nem pelo giz.
static func secret_guard() -> String:
	var s := _match(["chalk_shield", "mirror", "long_aim"])
	if CardSystem.play(s, 0, 0) != "chalk_shield" or CardSystem.guard_on(s, 0) != "chalk_shield":
		return "o Escudo não ficou de pé"
	if not CardSystem.why_not(s, 0, 0).begins_with(CardSystem.GUARDED) or CardSystem.play(s, 0, 0) != "":
		return "deixou jogar o Espelho por cima: %s" % CardSystem.why_not(s, 0, 0)
	if not CardSystem.is_secret_play(s, s.last_play, 1) or CardSystem.is_secret_play(s, s.last_play, 0) or not CardSystem.is_secret_play(s, s.last_play, -1):
		return "quem vê a jogada está errado"
	if EffectInfo.list(s, 1).size() != 0 or not EffectInfo.list(s, 0).is_empty():
		return "o painel conta o segredo, ou repete a defesa que já está no selo"
	if CardSystem.seen_hand(s, 1, 0) != 3 or CardSystem.seen_chalk(s, 1, 0) != CardSystem.MAX_CHALK or CardSystem.seen_hand(s, 0, 0) != 2:
		return "a conta da mão ou do giz denuncia"
	# Tirar de quem está protegido e sem nada: não pode recusar, e a defesa segura
	s.turn_index = 1
	s.card_slots[0]["hand"].clear()
	s.card_slots[0]["chalk"] = 0
	s.card_slots[1]["hand"].assign(["light_fingers", "chalk_tax"])
	if CardSystem.why_not(s, 1, 0) != "" or CardSystem.why_not(s, 1, 1) != "":
		return "a recusa denuncia a defesa"
	CardSystem.play(s, 1, 0)
	return "" if s.last_play["how"] == "blocked" and CardSystem.seen_hand(s, 1, 0) == 0 else "o Escudo não segurou o roubo"


## O Escudo dura uma volta e o Espelho, duas, contando a próxima vez inteira de quem se protegeu.
static func guard_time() -> String:
	for want: Array in [["chalk_shield", 1], ["mirror", 2]]:
		var s := _match([want[0], "long_aim"])
		CardSystem.play(s, 0, 0)
		var turns: int = 0 # vezes do dono depois desta em que a defesa ainda estava de pé
		CardSystem.after_shot(s, 0, {"foul": false, "continue_turn": true, "own_pocketed": 0})
		for i: int in 8:
			CardSystem.after_shot(s, s.turn_index, {"foul": false, "continue_turn": false, "own_pocketed": 0})
			s.turn_index = 1 - s.turn_index
			CardSystem.begin_turn(s)
			turns += 1 if s.turn_index == 0 and CardSystem.guard_on(s, 0) != "" else 0
		if turns != want[1]:
			return "%s durou %d rodadas" % [want[0], turns]
	return ""


## Vender dá o giz da carta, só na própria vez, e ela não volta na mesma tacada.
static func selling() -> String:
	var s := _match(["mirror", "extra_chalk", "meteor", "turbo"])
	if CardSystem.why_not_sell(s, 0, 0) == "":
		return "vendeu com o giz cheio"
	s.card_slots[0]["chalk"] = 0
	if CardSystem.why_not_sell(s, 0, 1) == "" or CardSystem.why_not_sell(s, 1, 0) == "":
		return "vendeu carta de custo 0, ou fora da vez"
	var cost: int = CardLibrary.get_card("mirror").cost
	if CardSystem.sell(s, 0, 0) != cost or CardSystem.chalk(s, 0) != cost or "mirror" in CardSystem.hand(s, 0):
		return "a venda não rendeu %d" % cost
	if not "mirror" in s.card_slots[0]["resting"]:
		return "a vendida não descansou"
	s.card_slots[0]["chalk"] = 4
	if CardSystem.sell(s, 0, 1) != 1 or CardSystem.chalk(s, 0) != CardSystem.MAX_CHALK or not s.card_slots[0]["legends"].filter(func(id: String) -> bool: return id == "meteor").is_empty():
		return "a lendária rendeu mais do que cabe, ou voltou"
	s.shot_running = true
	s.card_slots[0]["chalk"] = 0
	return "" if CardSystem.why_not_sell(s, 0, 1) != "" else "vendeu com as bolas rolando"


static func table_cards() -> String:
	var s := _match(["ball_swap", "living_dead"])
	var p1: Vector2 = s.ball(1).pos
	var p9: Vector2 = s.ball(9).pos
	for wrong: Array[int] in [[1] as Array[int], [1, 1] as Array[int], [1, 8] as Array[int], [0, 1] as Array[int], [1, 99] as Array[int], [1, 2] as Array[int]]:
		if CardSystem.play(s, 0, 0, -1, -1, wrong) != "":
			return "aceitou trocar as bolas %s" % [wrong]
	if CardSystem.play(s, 0, 0, -1, -1, [1, 9] as Array[int]) != "ball_swap" or s.ball(1).pos != p9 or s.ball(9).pos != p1:
		return "Troca-Troca não trocou"
	if CardSystem.why_not(s, 0, 0) == "":
		return "Volta dos Mortos sem bola para voltar"
	for id: int in [1, 2, 3, 9, 10, 11]:
		s.ball(id).pocketed = true
	s.shot_running = true
	if CardSystem.why_not(s, 0, 0) == "":
		return "mexeu na mesa com as bolas rolando"
	s.shot_running = false
	s.card_slots[0]["chalk"] = 5
	CardSystem.play(s, 0, 0)
	return "" if s.remaining_in_group(G.STRIPES) == 6 else "voltaram bolas erradas"


static func physics_cards() -> String:
	var ahead := {0: Vector2(-0.5, 0.0), 1: Vector2(0.0, 0.0), 9: Vector2(0.9, 0.4)}
	# Chiclete: a branca para onde bateu
	var s := _match([])
	_only(s, ahead)
	CardSystem.add_modifier(s, "sticky_ball", 0, 1)
	_shoot(s, 0.0, 0.5, Vector2(0, 0.8))
	if s.ball(0).pos.x > -0.03:
		return "Chiclete: a branca seguiu até %.2f" % s.ball(0).pos.x
	# Fantasma: passa pela listrada e acerta a lisa atrás dela
	s = _match([])
	_only(s, {0: Vector2(-0.6, 0.0), 9: Vector2(-0.2, 0.0), 1: Vector2(0.3, 0.0)})
	CardSystem.add_modifier(s, "ghost_ball", 0, 1)
	var events := _shoot(s, 0.0, 0.5)
	if Rules.resolve_shot(s, events)["first_hit"] != 1:
		return "Bola Fantasma bateu na bola do inimigo"
	# Ímã: a mira passa longe, a branca faz a curva, atravessa a do inimigo e bate na escolhida
	s = _match([])
	_only(s, {0: Vector2(-0.6, 0.0), 1: Vector2(0.4, 0.2), 9: Vector2(-0.1, 0.08), 8: Vector2(0.9, -0.4)})
	CardSystem.add_modifier(s, "magnet", 0, 1)
	s.modifiers[0]["data"] = {"ball0": 1}
	if Rules.resolve_shot(s, _shoot(s, -0.15, 0.5))["first_hit"] != 1:
		return "Ímã não levou a branca até a bola"
	# Buraco Negro: na tacada dele, a bola que ia cair volta para o meio; a branca e a 8 não são puxadas
	for hole: bool in [false, true]:
		s = _match(["black_hole"])
		s.turn_index = 1
		_only(s, {0: Vector2(0.7, 0.2) - (SimTable.pocket_aim_point(5) - Vector2(0.7, 0.2)).normalized() * 0.25, 9: Vector2(0.7, 0.2), 1: Vector2(-0.9, 0.0), 8: Vector2(-0.6, -0.4)})
		if hole and CardSystem.play(s, 0, 0) != "black_hole":
			return "Buraco Negro: %s" % CardSystem.why_not(s, 0, 0)
		_shoot(s, (SimTable.pocket_aim_point(5) - s.ball(9).pos).angle(), 0.35)
		if s.ball(9).pocketed == hole or s.ball(8).pos != Vector2(-0.6, -0.4) or s.ball(1).pos != Vector2(-0.9, 0.0):
			return "Buraco Negro (%s): a 9 em %s" % [hole, s.ball(9).pos]
	# Caçapa Gigante
	s = _match([])
	_only(s, {0: Vector2(0.0, 0.0), 1: Vector2(0.95, 0.45), 9: Vector2(-0.9, -0.4)})
	s.card_slots[0]["hand"] = ["giant_pocket"] as Array[String]
	CardSystem.play(s, 0, 0, 5)
	_shoot(s, Vector2(0.95, 0.45).angle(), 0.4)
	if not s.ball(1).pocketed:
		return "Caçapa Gigante não alcançou"
	return ""


## Bola Torta: só ao cair, a mesa tomba para o lado da caçapa e leva todas menos a branca, por 1 segundo. Duas na mesma
## tacada não somam. A 8 que cairia fazendo perder volta para a mesa, sem votação nem derrota.
static func tilt_is_kind() -> String:
	var tips := func(events: Array[Dictionary], type: String) -> Array: return events.filter(func(e: Dictionary) -> bool: return e["type"] == type)
	var s := _match([])
	_only(s, {0: Vector2(-0.8, 0.0), 1: Vector2(-0.4, 0.0), 2: Vector2(0.0, -0.3)})
	s.specials = {1: "tilt"}
	var events := _shoot(s, 0.0, 0.3)
	Rules.resolve_shot(s, events)
	if _has(events, "tilt") or s.specials != {1: "tilt"}:
		return "tombou só de encostar"
	# Uma na boca do canto da direita e outra na do meio de baixo: a mesa vira para um lado e depois para o outro
	s = _match([])
	_only(s, {0: Vector2(0.6, 0.0), 1: Vector2(1.06, 0.5), 9: Vector2(0.3, 0.3), 2: Vector2(0.0, -0.3), 8: Vector2(0.5, -0.4)})
	s.specials = {1: "tilt"}
	s.ownerless = [1] as Array[int]
	events = _shoot(s, Vector2(0.46, 0.5).angle(), 0.35)
	if tips.call(events, "tilt").size() != 1 or int(tips.call(events, "tilt")[0]["side"]) != 0 or tips.call(events, "level").size() != 1:
		return "a mesa não tombou para a direita e voltou: %s" % [events]
	if s.ball(2).pos.x < 0.1 or s.ball(9).pos.x < 0.4 or absf(s.ball(2).pos.y + 0.3) > 0.05 or PhysicsStep.any_moving(s.balls):
		return "não escorregaram: a 2 em %s e a 9 em %s" % [s.ball(2).pos, s.ball(9).pos]
	var two := _match([])
	_only(two, {0: Vector2.ZERO, 1: Vector2(1.0, 0.0), 9: Vector2(0.9, 0.3), 3: Vector2(-0.6, 0.0)})
	two.specials = {1: "tilt", 9: "tilt"}
	var params := ShotParams.new()
	SpecialBalls.add_hooks(two, params)
	events = [] as Array[Dictionary]
	for id: int in [1, 9]:
		var ball: SimBall = two.ball(id)
		ball.pocketed = true
		ball.pos = SimTable.pockets()[5 if id == 1 else 4]
		params.on_pocket[0].call(ball, events)
		PhysicsStep.tick(two.balls, events, params)
	var ticks: int = 0
	while tips.call(events, "level").is_empty() and ticks < 1000:
		PhysicsStep.tick(two.balls, events, params)
		ticks += 1
	if tips.call(events, "tilt").size() != 2 or tips.call(events, "tilt")[0]["side"] == tips.call(events, "tilt")[1]["side"] or ticks > SimConstants.TICK_HZ:
		return "duas Bolas Tortas: %s, plana depois de %d ticks" % [events, ticks]
	var speed: float = two.ball(3).vel.length()
	for i: int in 60:
		PhysicsStep.tick(two.balls, events, params)
	if two.ball(3).vel.length() >= speed:
		return "a mesa voltou e ainda puxa"
	if not Rules.resolve_shot(s, events).get("tipped", false) or not s.specials.is_empty() or not s.modifiers.is_empty():
		return "o resultado não diz que tombou"
	var tip: Dictionary = {"type": "tilt", "ball": 1, "x": 0.0, "y": 0.0, "side": 0}
	for late: bool in [false, true]: # a 8 antes da hora; a 8 na hora, mas com a branca
		s = _match([])
		s.ball(8).pocketed = true
		var fallen: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 8 if late else 1}, tip, {"type": "pocket", "ball": 8, "pocket": 0}]
		if late:
			for id: int in 8:
				s.ball(id).pocketed = true
			fallen.append({"type": "pocket", "ball": 0, "pocket": 1})
		var r: Dictionary = Rules.resolve_shot(s, fallen)
		if r["game_over"] or r.has("golden") or s.ball(8).pocketed or r["foul"] != late or r["continue_turn"]:
			return "a 8 com a mesa tombada (na hora: %s): %s" % [late, r]
	# Na hora certa e sem falta, vence mesmo torta
	s = _match([])
	for id: int in range(1, 9):
		s.ball(id).pocketed = true
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 8}, tip, {"type": "pocket", "ball": 8, "pocket": 0}] as Array[Dictionary])
	return "" if s.winner_side == 0 else "a 8 certa não venceu"


## Mão só com o que não dá para jogar: a vez começa com uma carta que dá. Mão cheia ganha giz.
static func always_something() -> String:
	for seed_value: int in 20:
		var s := _match([])
		s.pace = CardPace.CHAOS
		CardSystem.setup(s, [CardLibrary.unlocked_ids(99), CardLibrary.unlocked_ids(99)], [], seed_value)
		s.card_slots[0]["hand"] = ["swap_fate", "one_eye"] as Array[String]
		s.turn_started = false
		CardSystem.begin_turn(s)
		var free: int = 0
		for i: int in CardSystem.hand(s, 0).size():
			free += int(CardSystem.why_not(s, 0, i) == "")
		if CardSystem.hand(s, 0).size() != 3 or free != 1:
			return "mão %s com %d de giz" % [CardSystem.hand(s, 0), CardSystem.chalk(s, 0)]
	var full := _match(["one_eye", "one_eye", "one_eye", "one_eye", "one_eye"])
	full.card_slots[0]["chalk"] = 0
	full.card_slots[0]["played"] = true
	full.turn_started = false
	CardSystem.begin_turn(full)
	return "" if CardSystem.chalk(full, 0) == 3 and CardSystem.hand(full, 0).size() == 5 else "mão cheia: %d de giz" % CardSystem.chalk(full, 0)


## O deck: o que cada um tem, o que cabe e o que os adversários usam.
static func deck_rules() -> String:
	var p := PlayerProfile.new()
	if p.cards() != Deck.BASE or p.deck != Deck.BASE or not Deck.is_closed(p.deck):
		return "o deck do começo não é o das cartas base"
	if Deck.BASE.any(func(id: String) -> bool: return CardLibrary.get_card(id).rarity != CardData.Rarity.COMMON):
		return "tem carta base que não é comum"
	var all: Array[String] = Story.cards_at(Story.total())
	var known: Array[String] = CardLibrary.all_ids()
	for id: String in known:
		if all.count(id) != 1:
			return "%s aparece %d vezes entre as que se liberam" % [id, all.count(id)]
	if all.size() != known.size():
		return "a história libera carta que não existe"
	for id: String in Story.cards_at(Story.first_of(1)):
		if CardLibrary.get_card(id).rarity > CardData.Rarity.RARE:
			return "%s no Ato 1" % id
	p.win_story(0)
	if p.new_cards() != Story.cards_of(0) or p.new_cards().is_empty():
		return "vencer o primeiro liberou %s" % [p.new_cards()]
	p.win_story(0)
	if p.story_step != 1:
		return "vencer de novo andou"
	if Deck.clean(["long_aim", "long_aim", "meteor", "nada", 7, "turbo"], Deck.BASE) != (["long_aim", "turbo"] as Array[String]):
		return "aceitou repetida ou trancada"
	# As que saíram do jogo saem do deck salvo, e nada entra no lugar
	if Deck.clean(["ice_table", "long_aim", "tilted_table", "turbo", "magnet"], Story.cards_at(Story.total())) != (["long_aim", "turbo", "magnet"] as Array[String]) or "ice_table" in CardLibrary.all_ids():
		return "carta que saiu do jogo ficou no deck"
	if Deck.clean(["meteor", "stop_time", "turbo"], known) != (["meteor", "turbo"] as Array[String]):
		return "aceitou duas lendárias"
	if Deck.clean(known, known).size() != 6:
		return "o deck passou do tamanho"
	var four: Array[String] = ["long_aim", "turbo", "shaky_hand", "chalk_shield"]
	if Deck.is_closed(four) or not Deck.is_closed(Deck.BASE) or not Deck.is_closed(Deck.BASE + (["magnet"] as Array[String])):
		return "fechado é com 5 ou 6 cartas"
	for index: int in Story.playable():
		for seat: int in 4 if Story.fight(index).has("partner") else 2:
			var d: Array[String] = Story.deck_for(index, seat)
			if not Deck.is_closed(d) or Deck.clean(d, known) != d:
				return "deck do confronto %d, lugar %d: %s" % [index, seat, d]
		if not Story.cards_of(index)[0] in Story.rival_deck(index):
			return "o adversário %d não usa a carta que libera" % index
	var rng := RandomNumberGenerator.new()
	for i: int in 200:
		var d: Array[String] = Deck.random(known, rng)
		if not Deck.is_closed(d) or Deck.clean(d, known) != d:
			return "bot com o deck %s" % [d]
	return ""


## Só saem cartas do deck, sem repetir a que está na mão; a usada volta depois da tacada.
static func deck_cycle() -> String:
	var mine: Array[String] = ["long_aim", "turbo", "extra_chalk", "recycle", "card_up_sleeve"]
	for seed_value: int in 40:
		var s := _match([])
		s.pace = CardPace.CHAOS.merged({"specials": false}, true)
		CardSystem.setup(s, [mine, Deck.BASE], [], seed_value)
		if CardSystem.hand(s, 0).size() != 3:
			return "começou com %d cartas" % CardSystem.hand(s, 0).size()
		for turn: int in 8:
			s.turn_index = 0
			s.turn_started = false
			CardSystem.begin_turn(s)
			var used: Array[String] = []
			for k: int in 30: # joga tudo que der: nunca a mesma duas vezes na mesma tacada
				var i: int = 0
				while i < CardSystem.hand(s, 0).size() and CardSystem.why_not(s, 0, i) != "":
					i += 1
				if i == CardSystem.hand(s, 0).size():
					break
				var id: String = CardSystem.play(s, 0, i)
				if id in used:
					return "%s saiu duas vezes na mesma tacada" % id
				used.append(id)
			CardSystem.after_shot(s, 0, {"foul": true, "continue_turn": false, "own_pocketed": 0})
			var slot: Dictionary = s.card_slots[0]
			var all: Array = slot["deck"] + slot["discard"] + slot["hand"]
			all.sort()
			var want: Array = mine.duplicate()
			want.sort()
			if all != want:
				return "o deck virou %s" % [all]
	return ""


## Carta roubada volta para o dono depois de usada, e o deck de ninguém encolhe.
static func borrowed_cards() -> String:
	var s := _match(["light_fingers"])
	CardSystem.hand(s, 1).assign(["turbo"])
	s.card_slots[1]["deck"].clear()
	s.card_slots[1]["discard"].clear()
	CardSystem.play(s, 0, 0)
	if CardSystem.steal(s, 0, "turbo") != "turbo":
		return "não roubou"
	if CardSystem.play(s, 0, CardSystem.hand(s, 0).find("turbo")) != "turbo":
		return "não usou a roubada"
	CardSystem.after_shot(s, 0, {"foul": true, "continue_turn": false, "own_pocketed": 0})
	if s.card_slots[1]["discard"] != (["turbo"] as Array[String]) or "turbo" in s.card_slots[0]["discard"]:
		return "a carta não voltou para o dono"
	# O poder Assalto leva a mão, e as cartas também voltam
	s = _match([])
	CardSystem.hand(s, 1).assign(["turbo", "mirror"])
	s.card_slots[0]["power"] = "heist"
	s.card_slots[0]["charge"] = CardSystem.FULL_CHARGE
	CardSystem.use_power(s, 0)
	if CardSystem.hand(s, 0).size() != 2 or s.card_slots[0]["borrowed"].size() != 2:
		return "o Assalto não lembrou de quem são as cartas"
	CardSystem.put_away(s, 0, "turbo", true)
	return "" if "turbo" in s.card_slots[1]["resting"] else "o Assalto ficou com a carta"


## Ninguém começa de mão cheia: na primeira vez de cada um são 3 cartas, e a primeira bola dá carta.
static func room_to_win() -> String:
	for seed_value: int in 20:
		var s := _match([])
		s.pace = CardPace.CHAOS.merged({"specials": false}, true)
		CardSystem.setup(s, [CardLibrary.unlocked_ids(99), CardLibrary.unlocked_ids(99)], [], seed_value)
		CardSystem.begin_turn(s)
		if CardSystem.hand(s, 0).size() > 4 or CardSystem.hand(s, 1).size() != 3: # 4 só se nenhuma das 3 servia
			return "%d cartas na primeira tacada" % CardSystem.hand(s, 0).size()
		s.ball(1).pocketed = true
		var r: Dictionary = Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 1, "pocket": 0}] as Array[Dictionary])
		if r["cards_drawn"] != 1:
			return "a primeira bola não deu carta"
	return ""


static func legendary_shots() -> String:
	# Meteoro: na batida, caem a bola escolhida e as vizinhas de quem joga; a do inimigo só voa. Errando tudo, ele não cai
	var s := _match(["meteor", "meteor"])
	_only(s, {0: Vector2(-0.8, 0.0), 1: Vector2(0.5, 0.0), 2: Vector2(0.58, 0.0), 3: Vector2(-0.4, 0.0), 8: Vector2(0.5, -0.08), 9: Vector2(0.5, 0.08)})
	if CardSystem.play(s, 0, 0, -1, -1, [9] as Array[int]) != "":
		return "Meteoro aceitou a bola do inimigo"
	if CardSystem.play(s, 0, 0, -1, -1, [1] as Array[int]) != "meteor":
		return "Meteoro não foi jogado"
	if _has(_shoot(s.clone(), PI, 0.05), "meteor"):
		return "Meteoro caiu sem a branca bater"
	var events := _shoot(s, 0.0, 0.3)
	if not _has(events, "meteor") or not s.ball(1).pocketed or not s.ball(2).pocketed or s.ball(9).pocketed or s.ball(8).pocketed:
		return "Meteoro derrubou errado"
	if Rules.resolve_shot(s, events)["foul"]:
		return "Meteoro deu falta"
	# Chuva de Brancas: cinco na mesa durante a tacada, uma depois, sem falta por elas
	s = _match([])
	_only(s, {0: Vector2(-0.5, 0.0), 1: Vector2(0.3, 0.0), 9: Vector2(0.9, 0.4)})
	CardSystem.add_modifier(s, "cue_rain", 0, 1)
	events = _shoot(s, 0.0, 0.4)
	if s.balls.size() != 20:
		return "%d bolas durante a chuva" % s.balls.size()
	events.append({"type": "pocket", "ball": 16, "pocket": 0})
	var r := Rules.resolve_shot(s, events)
	if s.balls.size() != 16 or r["foul"] != (0 in r["pocketed"]) or 16 in r["pocketed"]:
		return "Chuva de Brancas: %s" % r
	# Parar o Tempo
	s = _match([])
	s.card_slots[0]["hand"] = ["stop_time"] as Array[String]
	CardSystem.play(s, 0, 0)
	for i: int in 4:
		if not Rules.resolve_shot(s, [] as Array[Dictionary])["continue_turn"] or s.turn_index != 0:
			return "Parar o Tempo passou a vez na tacada %d" % (i + 1)
	if Rules.resolve_shot(s, [] as Array[Dictionary])["continue_turn"]:
		return "Parar o Tempo não acabou"
	return ""


static func second_chance() -> String:
	var s := _match([])
	var at := {0: Vector2(-0.5, 0.0), 1: Vector2(0.9, 0.4), 8: Vector2(0.0, 0.0), 9: Vector2(0.9, -0.4)}
	_only(s, at)
	CardSystem.add_modifier(s, "second_chance", 0, 1)
	_shoot(s, 0.0, 0.5)
	s.ball(8).pocketed = true # a 8 antes da hora também volta
	var r := Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 8, "speed": 1.0}, {"type": "pocket", "ball": 8, "pocket": 2}] as Array[Dictionary])
	if s.is_over() or not r["continue_turn"] or not r.get("rewind", false) or s.turn_index != 0:
		return "não deu outra chance: %s" % r
	for id: int in at:
		if s.ball(id).pos != at[id] or s.ball(id).pocketed:
			return "a bola %d não voltou" % id
	if CardSystem.charge(s, 0) != 0 or not s.modifiers.is_empty():
		return "a tacada desfeita encheu a barra ou a carta continuou valendo"
	return ""


static func power_bar() -> String:
	var s := _match([])
	var miss: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 1, "speed": 1.0}]
	Rules.resolve_shot(s, miss)
	var even: int = CardSystem.charge(s, 0)
	# Com mais bolas na mesa que o inimigo, o mesmo erro enche mais
	s = _match([])
	for id: int in [9, 10, 11, 12]:
		s.ball(id).pocketed = true
	Rules.resolve_shot(s, miss)
	if even <= 0 or CardSystem.charge(s, 0) < even * 2:
		return "atrás encheu %d, empatado %d" % [CardSystem.charge(s, 0), even]
	# Acertar enche menos que errar
	s = _match([])
	s.ball(1).pocketed = true
	Rules.resolve_shot(s, [miss[0], {"type": "pocket", "ball": 1, "pocket": 0}] as Array[Dictionary])
	if CardSystem.charge(s, 0) >= even:
		return "acertar encheu tanto quanto errar"
	if CardSystem.use_power(s, 0) != "":
		return "usou sem encher"
	s.card_slots[0]["charge"] = 100
	if CardSystem.use_power(s, 0) != "master_hand" or CardSystem.charge(s, 0) != 0 or not CardSystem.aim_flags(s, 0).has("guide"):
		return "o poder não funcionou"
	s.card_slots.clear()
	return "" if not CardSystem.has_power(s) else "poder ligado sem cartas"


static func powers() -> String:
	var ids := CardLibrary.power_ids()
	if ids.size() != 6 or ids[0] != CardLibrary.FIRST_POWER or ids[0] in CardLibrary.all_ids():
		return "poderes errados: %s" % [ids]
	for id: String in ids:
		var s := _match(["long_aim", "one_eye"])
		s.card_slots[0]["power"] = id
		s.card_slots[0]["charge"] = 100
		s.card_slots[1]["charge"] = 40
		if CardSystem.use_power(s, 0) != id:
			return "%s não foi usado" % id
		match id:
			"curse":
				var cursed: String = _curse_works(s)
				if cursed != "":
					return cursed
			"whirlpool":
				for b: SimBall in s.balls:
					var near: float = b.pos.distance_to(SimTable.pockets()[SimTable.nearest_pocket(b.pos)])
					if b.id in s.own_targets(0) and (b.pocketed or near > 0.3):
						return "Redemoinho deixou a %d a %.2f da caçapa" % [b.id, near]
				if s.balls.any(func(b: SimBall) -> bool: return s.balls.any(func(o: SimBall) -> bool: return b.id < o.id and b.pos.distance_to(o.pos) < C.BALL_RADIUS * 1.99)):
					return "Redemoinho pôs uma bola em cima da outra"
			"heist":
				if CardSystem.hand(s, 0).size() != 4 or not CardSystem.hand(s, 1).is_empty() or CardSystem.chalk(s, 1) != 0 or s.card_slots[1]["charge"] != 0 or s.card_slots[0]["charge"] != 40:
					return "Assalto não levou tudo"
			"samurai_cut":
				_only(s, {0: Vector2(-0.5, 0.0), 1: Vector2.ZERO, 2: Vector2(0.2, 0.0), 9: Vector2(0.9, 0.4)})
				Rules.resolve_shot(s, _shoot(s, 0.0, 0.3))
				if not s.ball(1).pocketed or s.ball(2).pocketed or s.turn_index != 0:
					return "Corte do Samurai errou"
			"hellfire":
				if _shoot(s, 0.0, 0.9).filter(func(e: Dictionary) -> bool: return e["type"] == "explosion").size() != 5:
					return "Fogo do Inferno não explodiu 5 vezes"
	return ""


## Maldição: a bola que ele encaçapa volta, e a vez dele acaba; a 8 da vitória também volta.
static func _curse_works(s: MatchState) -> String:
	s.turn_index = 1
	for last: bool in [false, true]:
		var t: MatchState = s.clone()
		var id: int = 8 if last else 9
		if last:
			for i: int in range(9, 16):
				t.ball(i).pocketed = true
		t.ball(id).pocketed = true
		var r: Dictionary = Rules.resolve_shot(t, [{"type": "collision", "a": 0, "b": id}, {"type": "pocket", "ball": id, "pocket": 0}] as Array[Dictionary])
		if t.is_over() or t.ball(id).pocketed or r["continue_turn"] or r["foul"] or t.turn_index != 0 or int(t.modifiers[0]["data"]["turns"]) != 1:
			return "Maldição na %d: %s" % [id, r]
	return ""


## O que dura a vez inteira só acaba quando a pessoa perde a vez; jogado com as bolas dela rolando, vale na próxima.
static func whole_turn() -> String:
	var hit: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 9}, {"type": "pocket", "ball": 9, "pocket": 0}]
	var miss: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 10}]
	var s := _match(["bribed_referee", "blocked_pocket"])
	s.turn_index = 1
	CardSystem.play(s, 0, 0)
	s.ball(9).pocketed = true
	if Rules.resolve_shot(s, hit)["foul"] or s.modifiers.size() != 1:
		return "Juiz Comprado marcou falta no acerto, ou acabou antes"
	s.shot_running = true
	CardSystem.play(s, 0, 0, 3)
	var r: Dictionary = Rules.resolve_shot(s, miss)
	if not r["foul"] or not s.cue_free or s.turn_index != 0 or int(s.modifiers[0]["data"]["turns"]) != 1:
		return "Juiz Comprado não marcou falta: %s" % r
	s.modifiers.pop_front()
	if s.modifiers.size() != 1 or s.modifiers[0]["card"] != "blocked_pocket":
		return "a carta jogada com as bolas rolando não esperou a próxima vez: %s" % [s.modifiers]
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}] as Array[Dictionary])
	if CardSystem.shot_params(s).blocked_pockets != ([3] as Array[int]):
		return "a caçapa não fechou"
	Rules.resolve_shot(s, miss)
	return "" if s.modifiers.is_empty() else "a caçapa não abriu"


## Caçapa Gigante: 3 tacadas de quem jogou, só as bolas dele entram (também na vez do outro), e outra na mesma caçapa
## troca de dono.
static func owned_mouth() -> String:
	var s := _match(["giant_pocket"])
	CardSystem.play(s, 0, 0, 5)
	for turn: int in 2:
		s.turn_index = turn
		var p: ShotParams = CardSystem.shot_params(s)
		if p.is_blocked(5, 1) or not p.is_blocked(5, 9) or not p.is_blocked(5, 0) or p.is_blocked(4, 9) or p.pocket_owner.get(5) != 0:
			return "na vez de %d a boca não respeitou o dono" % turn
	var miss := func(by: int) -> void:
		s.turn_index = by
		Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 9 if by == 1 else 1}] as Array[Dictionary])
	for i: int in 2:
		miss.call(0)
		miss.call(1)
	if s.modifiers.size() != 1:
		return "a boca sumiu antes da 3ª tacada"
	s.card_slots[1]["hand"] = ["giant_pocket"] as Array[String]
	s.card_slots[1]["chalk"] = 5
	s.turn_index = 1
	CardSystem.play(s, 1, 0, 5)
	if s.modifiers.size() != 1 or CardSystem.shot_params(s).pocket_owner.get(5) != 1:
		return "a caçapa não trocou de dono"
	for i: int in 3:
		miss.call(1)
	return "" if s.modifiers.is_empty() else "a boca não acabou"


## O resto das cartas novas: barra, baralho, par de bolas, bola armada e o giz do Escudo.
static func reformed_cards() -> String:
	var s := _match(["turbo", "card_up_sleeve"])
	CardSystem.play(s, 0, 0)
	if CardSystem.charge(s, 0) != 25:
		return "Turbo encheu %d" % CardSystem.charge(s, 0)
	CardSystem.play(s, 0, 0)
	var rest: Array[String] = CardSystem.steal_options(s, 0)
	if CardSystem.stealing_from(s, 0) != 0 or rest.is_empty() or rest.any(CardLibrary.is_legendary):
		return "Carta na Manga mostrou %s" % [rest]
	var other := MatchState.create(s.players, 7)
	NetProtocol.apply_state(other, NetProtocol.pack_state(s, 0))
	if CardSystem.steal_options(other, 0) != rest:
		return "o baralho não chegou pela rede"
	NetProtocol.apply_state(other, NetProtocol.pack_state(s, 1))
	if not CardSystem.steal_options(other, 0).is_empty():
		return "o inimigo viu o baralho"
	if CardSystem.steal(s, 0, rest[0]) != rest[0] or CardSystem.hand(s, 0) != ([rest[0]] as Array[String]) or CardSystem.pile(s, 0).size() != rest.size() - 1:
		return "Carta na Manga não entregou a carta"
	# Tacada Dupla
	s = _match(["double_shot"])
	_only(s, {0: Vector2(0.7, 0.2) - (SimTable.pocket_aim_point(5) - Vector2(0.7, 0.2)).normalized() * 0.25, 1: Vector2(0.7, 0.2), 2: Vector2(-0.5, 0.0), 3: Vector2(-0.9, 0.3), 9: Vector2(0.0, -0.4), 8: Vector2(0.1, 0.3)})
	CardSystem.play(s, 0, 0)
	if Rules.resolve_shot(s, _shoot(s, (SimTable.pocket_aim_point(5) - s.ball(1).pos).angle(), 0.35))["pocketed"] != [1, 3]:
		return "Tacada Dupla não levou a mais perto"
	# Bola Explosiva: tocou, perdeu a vez, mesmo encaçapando
	s = _match(["explosive_ball"])
	s.turn_index = 1
	if CardSystem.play(s, 0, 0, -1, -1, [1] as Array[int]) != "" or CardSystem.play(s, 0, 0, -1, -1, [9] as Array[int]) == "":
		return "Bola Explosiva não armou a do inimigo"
	_only(s, {0: Vector2(-0.4, 0.0), 9: Vector2.ZERO, 10: Vector2(0.9, 0.4), 1: Vector2(-0.9, 0.4), 8: Vector2(0.9, -0.4)})
	var events: Array[Dictionary] = _shoot(s, 0.0, 0.3)
	if not _has(events, "explosion") or Rules.resolve_shot(s, events)["continue_turn"] or s.turn_index != 0:
		return "a bola armada não explodiu"
	# Escudo: bloqueia e fica com o giz
	s = _match(["one_eye"])
	CardSystem.add_modifier(s, "chalk_shield", 1, -1)
	s.card_slots[1]["chalk"] = 0
	s.turn_index = 1
	CardSystem.play(s, 0, 0)
	return "" if CardSystem.chalk(s, 1) == 2 and s.last_play["how"] == "blocked" else "Escudo ficou com %d de giz" % CardSystem.chalk(s, 1)


## Vêm em pares de uma lisa e uma listrada, não têm dono e ninguém precisa delas para ir para a 8.
static func ownerless_balls() -> String:
	var pocket := func(s: MatchState, id: int) -> Dictionary:
		s.turn_index = 0
		s.ball(id).pocketed = true
		return Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": id, "speed": 1.0}, {"type": "pocket", "ball": id, "pocket": 0}] as Array[Dictionary])
	for n: int in [3, 5, 7]:
		var m := MatchState.create(_match([]).players, n)
		for i: int in 20:
			SpecialBalls.deal(m)
			if m.ownerless.size() != 2 or m.own_count() != n - 1 or m.remaining_in_group(G.SOLIDS) != n - 1 \
					or m.remaining_in_group(G.STRIPES) != n - 1 or m.ownerless.any(func(id: int) -> bool: return m.ball(id) == null):
				return "partida de %d com %s" % [n, m.ownerless]
	# Mesa aberta: vale outra tacada, mas não escolhe o grupo
	var s := _match([])
	s.ownerless = [2, 10] as Array[int]
	s.side_groups = [G.NONE, G.NONE]
	var r: Dictionary = pocket.call(s, 10)
	if r["foul"] or not r["continue_turn"] or s.side_groups != ([G.NONE, G.NONE] as Array[int]):
		return "mesa aberta: %s" % r
	# Com grupo, a listrada sem dono vale para quem é das lisas; a listrada comum é falta
	s = _match([])
	s.ownerless = [2, 10] as Array[int]
	r = pocket.call(s, 10)
	if r["foul"] or not r["continue_turn"] or s.remaining_in_group(G.STRIPES) != 6 or s.remaining_in_group(G.SOLIDS) != 6:
		return "sem dono: %s" % r
	r = pocket.call(s, 11)
	if not r["foul"]:
		return "a bola do adversário não deu falta"
	# Só sobrou a especial: já dá para ir para a 8, ou acertar a especial sem falta
	s = _match([])
	s.ownerless = [2, 10] as Array[int]
	for b: SimBall in s.balls:
		b.pocketed = b.id not in [0, 2, 8, 10, 12]
	if s.legal_targets() != ([8, 2, 10] as Array[int]):
		return "alvos no fim: %s" % [s.legal_targets()]
	r = pocket.call(s.clone(), 2)
	if r["foul"] or not r["continue_turn"]:
		return "especial antes da 8: %s" % r
	r = pocket.call(s, 8)
	return "" if s.winner_side == 0 else "a 8 não valeu com a especial na mesa: %s" % r


static func special_balls() -> String:
	var s := _match([])
	s.pace = CardPace.CHAOS
	SpecialBalls.deal(s)
	if s.specials.size() != 2 or s.specials.has(0) or s.specials.has(8) or s.clone().specials != s.specials:
		return "sorteio errado: %s" % s.specials
	# Dourada: 2 cartas a mais para quem encaçapa
	s.specials = {1: "gold"}
	s.ball(1).pocketed = true
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1, "speed": 1.0}, {"type": "pocket", "ball": 1, "pocket": 0}] as Array[Dictionary])
	if CardSystem.hand(s, 0).size() != 3 or not s.specials.is_empty():
		return "Dourada deu %d cartas" % CardSystem.hand(s, 0).size()
	for kind: String in ["tilt", "ice"]:
		s = _match([])
		_only(s, {0: Vector2(0.6, 0.0), 1: Vector2(1.06, 0.5), 9: Vector2(0.1, 0.1)})
		s.specials = {1: kind}
		var missed := _shoot(s.clone(), 0.0, 0.4)
		if _has(missed, "tilt") or _has(missed, "freeze"):
			return "%s valeu sem ninguém matar" % kind
		var events := _shoot(s, Vector2(0.46, 0.5).angle(), 0.35)
		Rules.resolve_shot(s, events)
		if not s.specials.is_empty() or not _has(events, "tilt" if kind == "tilt" else "freeze"):
			return "%s não funcionou" % kind
		if kind == "ice" and (s.modifiers.size() != 1 or int(s.modifiers[0]["shots"]) != 2):
			return "a mesa não congelou por 2 tacadas"
	return ""


## Lendária: só depois de 2 rodadas completas, rara, com mais chance para quem está perdendo, e nunca para quem
## não a escolheu. As outras cartas também saem melhores para quem está perdendo.
static func legendary_luck() -> String:
	var got: Array[int] = [0, 0] # empatado, perdendo por 4
	var epic: Array[int] = [0, 0]
	for i: int in 4000:
		var s := _match([])
		s.pace = CardPace.CHAOS.merged({"specials": false}, true)
		CardSystem.setup(s, [["meteor", "turbo", "long_aim", "shaky_hand", "recycle", "mirror"], Deck.BASE], [], i)
		if CardSystem.hand(s, 0).any(CardLibrary.is_legendary):
			return "lendária na mão do começo"
		var losing: int = i % 2
		for id: int in [9, 10, 11, 12] if losing else []:
			s.ball(id).pocketed = true
		for turns: Array in [[2, 1], [1, 2], [2, 2]]:
			for k: int in 2:
				s.card_slots[k]["turns"] = turns[k]
			var slot: Dictionary = s.card_slots[0]
			(slot["deck"] as Array[String]).append_array(slot["hand"])
			slot["hand"].clear()
			CardSystem._shuffle(slot["deck"], s.card_rng)
			CardSystem.draw(s, 0, 1)
			CardSystem.draw(s, 1, 1)
			if CardSystem.hand(s, 1).any(CardLibrary.is_legendary):
				return "veio lendária para quem não tem no deck"
			if turns != [2, 2] and CardSystem.hand(s, 0).any(CardLibrary.is_legendary):
				return "lendária antes de 2 rodadas completas: %s" % [turns]
		got[losing] += int(CardLibrary.is_legendary(CardSystem.hand(s, 0)[0]))
		epic[losing] += int(CardSystem.hand(s, 0)[0] == "mirror")
	if got[0] < 60 or got[0] > 145 or got[1] < got[0] * 2:
		return "lendárias em 2000: %d empatado, %d perdendo" % got
	return "" if epic[1] > epic[0] * 2 else "épicas em 2000: %d empatado, %d perdendo" % epic


## O plano dos inimigos também espera as 2 rodadas pela lendária.
static func rival_waits() -> String:
	var s := _match([])
	s.players[1]["is_bot"] = true
	CardSystem.setup(s, [Deck.BASE, ["meteor", "turbo", "recycle", "long_aim", "magnet"]], [{}, {"plan": true}], 1)
	s.turn_index = 1
	for turns: int in 3:
		s.card_slots[0]["turns"] = turns
		s.card_slots[1]["turns"] = turns
		s.card_slots[1]["chalk"] = CardSystem.MAX_CHALK
		var used: bool = CardSystem.bot_play(s, 1, RandomNumberGenerator.new()).any(func(p: Dictionary) -> bool: return p["id"] == "meteor")
		if used != (turns >= 2):
			return "com %d rodadas, usou a lendária: %s" % [turns, used]
	return ""


## Corte do Samurai quando só falta a 8: vale e ganha, sem a branca cair junto. Com bola própria na mesa, a 8 fica.
static func samurai_eight() -> String:
	var ready := func(places: Dictionary) -> MatchState:
		var s := _match([])
		s.card_slots[0]["power"] = "samurai_cut"
		s.card_slots[0]["charge"] = 100
		_only(s, places)
		return s
	# A 8 na boca da caçapa, com a branca indo atrás: sem parar, ela cairia junto
	var corner: Vector2 = SimTable.pockets()[0]
	var way: Vector2 = -corner.normalized()
	var s: MatchState = ready.call({0: corner + way * 0.45, 8: corner + way * 0.12, 9: Vector2(0.0, 0.3)})
	if CardSystem.use_power(s, 0) != "samurai_cut":
		return "não deixou usar na 8: %s" % CardSystem.why_not_power(s, 0)
	var r: Dictionary = Rules.resolve_shot(s, _shoot(s, (-way).angle(), 0.8))
	if s.winner_side != 0 or 0 in r["pocketed"]:
		return "bateu na 8 e não ganhou: %s" % r
	# Bateu antes na do inimigo: falta, e a 8 não cai
	s = ready.call({0: Vector2(-0.5, 0.0), 9: Vector2(-0.2, 0.0), 8: Vector2(0.0, 0.0), 10: Vector2(0.9, 0.4)})
	CardSystem.use_power(s, 0)
	r = Rules.resolve_shot(s, _shoot(s, 0.0, 0.5))
	if not r["foul"] or s.is_over():
		return "bateu antes na do inimigo: %s" % r
	# Ainda falta uma sua: tocar na 8 não derruba nada
	s = ready.call({0: Vector2(-0.5, 0.0), 8: Vector2.ZERO, 1: Vector2(0.0, 0.4), 9: Vector2(0.9, 0.4)})
	CardSystem.use_power(s, 0)
	r = Rules.resolve_shot(s, _shoot(s, 0.0, 0.15))
	if s.ball(8).pocketed or s.is_over() or not r["foul"]:
		return "derrubou a 8 antes da hora: %s" % r
	# O bot usa e ganha com qualquer caminho livre até a 8
	s = ready.call({0: Vector2(-0.4, 0.1), 8: Vector2(0.3, -0.2), 9: Vector2(0.9, 0.4)})
	s.players[0]["is_bot"] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	if not CardSystem.bot_play(s, 1, rng).any(func(p: Dictionary) -> bool: return p["id"] == "samurai_cut"):
		return "o bot não usou na 8"
	var shot: Dictionary = BotPlayer.choose_shot(s.clone(), 1, rng)
	Rules.resolve_shot(s, _shoot(s, shot["angle"], shot["power"]))
	return "" if s.winner_side == 0 else "o bot errou a 8 com o corte"


## Carta que não dá para usar diz o motivo, e o Buraco Negro espera a mesa ter dono.
static func says_why() -> String:
	var s := _match(["black_hole", "meteor", "swap_fate", "extra_chalk", "ball_swap"])
	_only(s, {0: Vector2(-0.5, 0.0), 8: Vector2.ZERO, 9: Vector2(0.9, 0.4)})
	for want: Array in [[0, "vez do adversário"], [1, "a 8"], [2, "na 8"], [3, "giz já está cheio"], [4, "uma bola sua"]]:
		if not CardSystem.why_not(s, 0, want[0]).contains(want[1]):
			return "%s diz: %s" % [CardSystem.hand(s, 0)[want[0]], CardSystem.why_not(s, 0, want[0])]
	s = _match(["black_hole", "living_dead"])
	s.side_groups = [G.NONE, G.NONE]
	for i: int in 2:
		s.turn_index = 1 - i # o buraco é jogado na vez dele
		if not CardSystem.why_not(s, 0, i).contains("lisas"):
			return "mesa aberta: %s" % CardSystem.why_not(s, 0, i)
	return ""


## O que puxa ou derruba por conta própria mexe só nas bolas de quem jogou: as sem dono e as do inimigo não
## são puxadas. Com a mesa aberta ninguém tem bola, e valem todas.
static func pulls_only_mine() -> String:
	var near: Array[Vector2] = SimTable.pockets()
	for id: String in ["whirlpool", "giant_pocket", "hellfire"]:
		for open: bool in [false, true]:
			# Uma sua, uma do inimigo e uma sem dono, cada uma ao lado de uma caçapa
			var s := _match([])
			_only(s, {0: Vector2(0.0, 0.1), 1: near[0] * 0.85, 9: near[2] * 0.85, 2: near[3] * 0.85, 8: Vector2(0.3, 0.0)})
			s.ownerless = [2] as Array[int]
			if open:
				s.side_groups = [G.NONE, G.NONE]
			var pulled: Array[int] = s.own_targets()
			pulled.sort()
			if pulled != ([1, 2, 9] if open else [1]):
				return "%s mexe em %s" % ["mesa aberta" if open else "com grupos", pulled]
			if id == "whirlpool":
				if not open:
					var before: Array[Vector2] = [s.ball(9).pos, s.ball(2).pos, s.ball(8).pos]
					CardLibrary.get_card(id).effect.on_play(s, 0)
					if before != ([s.ball(9).pos, s.ball(2).pos, s.ball(8).pos] as Array[Vector2]):
						return "Redemoinho mexeu em bola que não é de quem usou"
				continue
			CardSystem.add_modifier(s, id, 0, 1)
			if id == "giant_pocket":
				s.modifiers[-1]["data"] = {"pocket": 0}
			_shoot(s, 0.0, 0.02)
			if not open and (s.ball(9).pocketed or s.ball(2).pocketed):
				return "%s derrubou bola que não é de quem jogou" % id
	return ""


## Acertou com a mão cheia: 1 giz por carta que não coube, até o máximo, e sem giz se deu falta.
static func full_hand_chalk() -> String:
	for want: Array in [[5, 1, 0, 1], [4, 1, 1, 0], [5, 5, 0, 0], [4, 1, 1, 1]]: # mão, giz, cartas, giz ganho
		var s := _match([])
		var cards: Array[String] = CardSystem.hand(s, 0)
		cards.assign(CardLibrary.unlocked_ids(99).slice(0, want[0]))
		s.card_slots[0]["chalk"] = want[1]
		var events: Array[Dictionary] = [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 1, "pocket": 0}]
		s.ball(1).pocketed = true
		if want[2] + want[3] == 2:
			s.ball(2).pocketed = true
			events.append({"type": "pocket", "ball": 2, "pocket": 0})
		var result: Dictionary = NetProtocol.read_result(Rules.resolve_shot(s, events))
		if result["cards_drawn"] != want[2] or result["chalk_gained"] != want[3] or CardSystem.chalk(s, 0) != mini(want[1] + want[3] + 1, CardSystem.MAX_CHALK): # e 1 pela tacada certa
			return "mão %d e giz %d: %d cartas, %d giz" % [want[0], want[1], result["cards_drawn"], result["chalk_gained"]]
	var foul := _match([])
	CardSystem.hand(foul, 0).assign(CardLibrary.unlocked_ids(99).slice(0, 5))
	foul.card_slots[0]["chalk"] = 1
	foul.ball(1).pocketed = true
	foul.ball(0).pocketed = true
	Rules.resolve_shot(foul, [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 1, "pocket": 0}, {"type": "pocket", "ball": 0, "pocket": 1}] as Array[Dictionary])
	return "" if CardSystem.chalk(foul, 0) == 1 else "ganhou giz com falta"


## A física com cada carta sempre para, nunca joga bola para fora e sai igual duas vezes.
static func always_stops() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for id: String in CardLibrary.all_ids() + CardLibrary.power_ids():
		var effect: CardEffect = CardLibrary.get_card(id).effect
		if effect.target == CardEffect.Target.INSTANT:
			continue
		for i: int in 3:
			var s := _match([])
			SpecialBalls.deal(s)
			s.is_break = i == 0
			CardSystem.apply_free(s, id, 0, 1)
			for m: Dictionary in s.modifiers:
				m["player"] = -1
			if effect.needs_balls() > 0:
				s.modifiers[0]["data"] = {"ball0": 1}
			var angle: float = rng.randf_range(-0.3, 0.3)
			var twin := s.clone()
			_shoot(s, angle, 1.0)
			_shoot(twin, angle, 1.0)
			for b: SimBall in s.balls:
				if b.is_moving():
					return "%s: a bola %d não para" % [id, b.id]
				if not b.pos.is_finite() or absf(b.pos.x) > C.HALF_L + 0.06 or absf(b.pos.y) > C.HALF_W + 0.06:
					return "%s: a bola %d saiu da mesa" % [id, b.id]
				if twin.ball(b.id).pos != b.pos:
					return "%s: a mesma tacada deu diferente" % id
	return ""


## A 8 antes da hora abre a votação nos dois modos, e as cartas saem de cena.
static func early_eight() -> String:
	for chaos: bool in [true, false]:
		var s := _match([])
		if not chaos:
			s.card_slots.clear() # modo Normal: sem cartas
		s.side_groups = [1, 2]
		s.ball(8).pocketed = true
		var r: Dictionary = Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 8, "pocket": 0}])
		if s.is_over() or r["golden"] != "start" or not GoldenShot.voting(s) or CardSystem.enabled(s):
			return "caótico %s: %s" % [chaos, r]
	return ""


## O balão da bola diz o grupo, de quem ela é e o efeito das especiais.
static func ball_info() -> String:
	var s := _match([])
	s.specials = {3: "tilt"}
	s.side_groups = [G.NONE, G.NONE]
	if BallBalloon.info(s, 5, 0)["owner"] != "Ainda sem dono":
		return "mesa aberta com dono"
	s.side_groups = [1, 2]
	var tilt: Dictionary = BallBalloon.info(s, 3, 0)
	if tilt["title"] != "Bola Torta" or tilt["group"] != "Lisa 3" or not tilt["mine"] or not String(tilt["text"]).contains("tomba"):
		return "Bola Torta: %s" % tilt
	s.ownerless = [3, 11] as Array[int]
	for id: int in s.ownerless:
		var free: Dictionary = BallBalloon.info(s, id, 0)
		if free["mine"] or free["owner"] != "De ninguém" or not String(free["text"]).contains("qualquer um"):
			return "sem dono: %s" % free
	var theirs: Dictionary = BallBalloon.info(s, 12, 0)
	if theirs["mine"] or theirs["group"] != "Listrada" or theirs["special"] != "" or not BallBalloon.info(s, 12, 1)["mine"]:
		return "listrada: %s" % theirs
	if not String(BallBalloon.info(s, 8, 0)["text"]).contains("votam"):
		return "8 no caótico"
	for b: SimBall in s.balls:
		b.pocketed = MatchState.group_of(b.id) == 1
	if not String(BallBalloon.info(s, 8, 0)["text"]).contains("vencer"):
		return "8 por último"
	return ""


## O aviso de cada jogada diz, para cada um na mesa, quem fez o quê e quem pegou o efeito.
static func play_notice() -> String:
	var names: Array[String] = ["Ana", "Rubi", "Davi", "Zeca"]
	var s := _match(["inverted_cue", "light_fingers"])
	CardSystem.add_modifier(s, "mirror", 1, -1)
	s.turn_index = 1
	CardSystem.play(s, 0, 0)
	for want: Array in [[0, "Rubi inverteu a jogada!", "\nNa sua próxima tacada, a mira", PlayNotice.Tone.BAD], [1, "O Espelho te protegeu!", "e a carta voltou.\nNa próxima tacada de Ana, a mira", PlayNotice.Tone.GOOD],
			[2, "Rubi inverteu a jogada!", "tacada de Ana", PlayNotice.Tone.NEUTRAL], [-1, "Rubi inverteu a jogada!", "tacada de Ana", PlayNotice.Tone.NEUTRAL]]:
		var d: Dictionary = PlayNotice.describe(s.last_play, names, want[0])
		if d["title"] != want[1] or not String(d["note"]).contains(want[2]) or d["tone"] != want[3]:
			return "Espelho para %d: %s" % [want[0], d]
	# Voltou, mas não há o que fazer em quem jogou
	CardSystem.add_modifier(s, "mirror", 1, -1)
	s.turn_index = 0
	CardSystem.play(s, 0, 0)
	if s.last_play["hit"] or not String(PlayNotice.describe(s.last_play, names, 0)["note"]).contains("Você não tinha carta para perder."):
		return "devolvida sem efeito: %s" % s.last_play
	# Bot rouba na hora: diz qual carta foi
	s = _match(["light_fingers"])
	s.players[0]["is_bot"] = true
	s.card_slots[1]["hand"] = ["turbo"] as Array[String]
	CardSystem.play(s, 0, 0)
	if PlayNotice.describe(s.last_play, names, 1)["note"] != "Ana levou uma carta de você: Turbo.":
		return "roubo: %s" % PlayNotice.describe(s.last_play, names, 1)
	# Poder contra alguém também diz em quem pegou
	s = _match([])
	s.card_slots[0]["power"] = "curse"
	s.card_slots[0]["charge"] = 100
	CardSystem.use_power(s, 0)
	if PlayNotice.describe(s.last_play, names, 1)["title"] != "Ana usou o poder em você!":
		return "poder: %s" % s.last_play
	return ""


## Caçapas Gulosas com a Mão de Mestre: a branca parada dentro da área aumentada não é sugada,
## a colorida que passa por lá cai, e a que ninguém tocou fica onde está.
static func greedy_cue() -> String:
	for cards: Array in [["greedy_pockets"], ["giant_pocket"], ["master_hand"], ["greedy_pockets", "master_hand", "giant_pocket"]]:
		var s := _match([])
		s.is_break = false
		for id: String in cards:
			CardSystem.add_modifier(s, id, 0, 1)
		for m: Dictionary in s.modifiers:
			if m["card"] == "giant_pocket":
				m["data"] = {"pocket": 0}
		var corner: Vector2 = SimTable.pockets()[0]
		var inward := Vector2(-signf(corner.x), -signf(corner.y)).normalized()
		var params := CardSystem.shot_params(s)
		if params.capture_of(0) < 1.4:
			return "%s não aumentou a caçapa" % [cards]
		var edge: float = C.CORNER_CAPTURE * params.capture_of(0)
		for b: SimBall in s.balls:
			b.pocketed = not b.id in [0, 8]
		s.ball(8).pos = Vector2(0.3, 0.0)
		s.ball(0).pos = corner + inward * lerpf(C.CORNER_CAPTURE, edge, 0.5)
		# Sai da área aumentada para o meio da mesa
		PhysicsStep.strike(s.balls, inward.angle(), 0.4, Vector2.ZERO)
		var events := PhysicsStep.simulate_to_rest(s.balls, 40, params) # só a saída: depois pode cair em outra
		if events.any(func(e: Dictionary) -> bool: return e["type"] == "pocket" and int(e["ball"]) == 0):
			return "%s sugou a branca" % [cards]
		# Direto no buraco ela ainda cai; e a colorida no mesmo lugar é engolida ao se mexer
		for id: int in [0, 1]:
			var t := _match([])
			for b: SimBall in t.balls:
				b.pocketed = b.id != id
			if id == 0 and "giant_pocket" in cards:
				continue # na boca que tem dono a branca bate como na tabela
			s.ball(1).pocketed = false # a caçapa maior é só para as bolas de quem joga
			var b: SimBall = t.ball(id)
			b.pos = corner + inward * lerpf(C.CORNER_CAPTURE, edge, 0.5)
			params = CardSystem.shot_params(s)
			PhysicsStep.tick(t.balls, [] as Array[Dictionary], params)
			if b.pocketed:
				return "bola %d parada foi engolida" % id
			b.vel = (-inward if id == 0 else inward) * 0.8
			PhysicsStep.simulate_to_rest(t.balls, C.MAX_SIM_TICKS, params)
			if not b.pocketed:
				return "bola %d devia cair com %s" % [id, cards]
	return ""


## O que a linha promete é o que acontece: mesmo fim para a branca e para as bolas, mesmo com a
## branca parada na área das Caçapas Gulosas (o caso que sumia com a linha).
static func master_hand_line() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i: int in 12:
		var s := _match([])
		s.is_break = false
		s.ball(0).pos = Vector2(-1.03, 0.47) if i % 2 == 0 else Vector2(-0.6, 0.1)
		CardSystem.add_modifier(s, "master_hand", 0, 1)
		if i % 3 != 2:
			CardSystem.add_modifier(s, "greedy_pockets", 0, 1)
		var angle: float = rng.randf_range(-0.6, 0.3)
		var power: float = rng.randf_range(0.3, 1.0)
		var spin := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		var level: int = int(CardSystem.aim_flags(s, 0)["guide"])
		var parts := ShotPreview.new(s, angle, power, spin, level)
		while not parts.advance(1000):
			pass
		var line: Dictionary = parts.result()
		var shot: Dictionary = CardSystem.resolve_intent(s, angle, power, spin)
		PhysicsStep.strike(s.balls, shot["angle"], shot["power"], shot["spin"])
		var events := PhysicsStep.simulate_to_rest(s.balls, C.MAX_SIM_TICKS, CardSystem.shot_params(s))
		if (line["cue"] as PackedVector2Array).size() < 20:
			return "linha curta demais: %d pontos" % line["cue"].size()
		if line["cue"][-1].distance_to(s.ball(0).pos) > 0.02 or line["cue_pocketed"] != s.ball(0).pocketed:
			return "a branca parou em outro lugar na tacada %d" % i
		var shown: Array[int] = []
		for b: Dictionary in line["balls"]:
			shown.append(b["id"])
			if (b["path"] as PackedVector2Array)[-1].distance_to(s.ball(b["id"]).pos) > 0.02 or b["pocketed"] != s.ball(b["id"]).pocketed:
				return "a bola %d parou em outro lugar na tacada %d" % [b["id"], i]
		for e: Dictionary in events:
			if e["type"] == "pocket" and int(e["ball"]) != 0 and not int(e["ball"]) in shown:
				return "a bola %d caiu e a linha não mostrou" % e["ball"]
	return ""


## Pedido do dono: na vez do inimigo, só o que atrapalha a tacada dele. Tirar algo dele é jogada
## da própria vez, e o Escudo continua segurando.
static func taking_turn() -> String:
	for id: String in ["chalk_tax", "light_fingers", "living_dead"]:
		var s := _match([id])
		s.card_slots[0]["chalk"] = 5
		s.card_slots[1]["hand"] = ["turbo"] as Array[String]
		s.ball(9).pocketed = true
		s.turn_index = 1
		if CardSystem.why_not(s, 0, 0) != "Só na sua vez" or CardLibrary.get_card(id).is_attack():
			return "%s valeu na vez do inimigo" % id
		s.turn_index = 0
		CardSystem.add_modifier(s, "chalk_shield", 1, -1)
		if CardSystem.play(s, 0, 0) != id or s.last_play["how"] != "blocked":
			return "%s na própria vez: %s" % [id, s.last_play]
	for id: String in CardLibrary.all_ids():
		var card: CardData = CardLibrary.get_card(id)
		if card.is_attack() != (card.effect.target == CardEffect.Target.ENEMY):
			return "%s está no grupo errado" % id
	# O bot rouba na vez dele, e a jogada diz de quem
	var s := _match([])
	s.players[1]["is_bot"] = true
	s.turn_index = 1
	s.card_slots[0]["hand"] = ["turbo"] as Array[String]
	s.card_slots[1]["hand"] = ["light_fingers"] as Array[String]
	s.card_slots[1]["chalk"] = 5
	var rng := RandomNumberGenerator.new()
	for i: int in 30:
		var played := CardSystem.bot_play(s, 2, rng)
		if not played.is_empty():
			return "" if played[0]["id"] == "light_fingers" and int(played[0]["to"]) == 0 and played[0]["taken"] == ["turbo"] else "bot: %s" % [played]
	return "bot nunca roubou"


## O painel dos efeitos: quem usou, em quem, quanto falta e o que faz, do lado de quem lê.
static func effect_panel() -> String:
	var s := _match(["shaky_hand", "mirror"])
	CardSystem.play(s, 0, 1)
	CardSystem.add_modifier(s, "ice_table", -1, 2) # a mesa congelada, sem dono
	s.modifiers[-1]["by"] = 0
	s.turn_index = 1
	CardSystem.play(s, 0, 0)
	var list := EffectInfo.list(s, 1)
	if list.size() != 2 or list[0]["id"] != "shaky_hand" or list[0]["kind"] != EffectInfo.Kind.BAD or list[0]["line"] != "A em você" or list[0]["when"] != "Vale nesta tacada":
		return "Mão Tremendo em você: %s" % [list]
	if list[1]["id"] != "ice_table" or list[1]["count"] != 2 or list[1]["who"] != "A usou":
		return "mesa do outro: %s" % [list]
	var by_a := EffectInfo.list(s, 0) # o Espelho de quem usou fica no selo, e não aqui
	if by_a.size() != 2 or not String(by_a[1]["about"]).begins_with("A mira de B"):
		return "para quem jogou: %s" % [by_a]
	# Pela rede, com quem usou; de um jogo mais antigo, sem
	var d: Dictionary = JSON.parse_string(JSON.stringify(NetProtocol.pack_state(s, 1)))
	var far := s.clone()
	NetProtocol.apply_state(far, d)
	if EffectInfo.list(far, 1) != list:
		return "pela rede mudou: %s" % [EffectInfo.list(far, 1)]
	for m: Dictionary in d["mods"]:
		m.erase("by")
	NetProtocol.apply_state(far, d)
	if EffectInfo.list(far, 1)[0]["line"] != "Em você" or EffectInfo.list(far, 1)[0]["who"] != "":
		return "sem saber quem usou: %s" % [EffectInfo.list(far, 1)]
	s.shot_running = true
	if EffectInfo.list(s, 1)[0]["when"] != "Acaba com esta tacada" or EffectInfo.list(s, 1)[1]["count"] != 1:
		return "com as bolas rolando: %s" % [EffectInfo.list(s, 1)]
	for id: String in EffectInfo.TEXTS:
		if CardLibrary.get_card(id) == null or CardLibrary.get_card(id).effect.target == CardEffect.Target.INSTANT and id != "curse": # ela deixa o efeito por conta própria
			return "texto de efeito que não existe: %s" % id
	return ""


## Os inimigos usam o deck todo, com a lendária (pedido do dono). Quem joga e os outros bots não têm essa ajuda.
static func rival_plan() -> String:
	for index: int in Story.total():
		for seed_value: int in 5:
			var rng := RandomNumberGenerator.new()
			rng.seed = seed_value
			var deck: Array[String] = Story.deck_for(index, 1)
			var s := _match([])
			s.players[1]["is_bot"] = true
			# Nada repetido entre os dois: assim dá para contar as cartas dele mesmo com a Mão Leve
			var mine: Array = CardLibrary.unlocked_ids(99).filter(func(id: String) -> bool: return not id in deck)
			CardSystem.setup(s, [mine, deck], [{}, {"plan": true}], seed_value + 1)
			if not RivalPlan.todo(s, 0).is_empty() or RivalPlan.todo(s, 1).size() != deck.size():
				return "o plano foi para a pessoa errada"
			var before: Array = _all_cards(s, 1)
			for id: int in [1, 2, 3, 9, 10, 11]: # algo para a Volta dos Mortos trazer
				s.ball(id).pocketed = true
			for turn: int in 20:
				s.turn_index = turn % 2
				s.turn_started = false
				CardSystem.begin_turn(s)
				if s.turn_index == 1:
					CardSystem.bot_play(s, 1, rng)
				else:
					CardSystem.bots_react(s, 1, rng)
				if CardSystem.chalk(s, 1) < 0:
					return "giz negativo no confronto %d" % index
				CardSystem.after_shot(s, s.turn_index, {"foul": true, "continue_turn": false, "own_pocketed": 0})
			if not RivalPlan.todo(s, 1).is_empty():
				return "confronto %d terminou sem usar %s" % [index, RivalPlan.todo(s, 1)]
			var after: Array = _all_cards(s, 1)
			for id: String in after:
				if after.count(id) > maxi(1, before.count(id)): # 1: pode ter roubado uma
					return "%s apareceu duas vezes no confronto %d" % [id, index]
	return ""


static func _all_cards(s: MatchState, player: int) -> Array:
	var slot: Dictionary = s.card_slots[player]
	return slot["hand"] + slot["deck"] + slot["discard"] + slot["legends"] + slot["resting"]


## Volta dos Mortos em quem tem o Espelho: voltam as bolas de quem jogou, na mesa e na tela de quem está no
## online, e o aviso conta quantas foram. Vale no 1x1 e na dupla.
static func mirror_revives() -> String:
	for duo: bool in [false, true]:
		for case: Array in [ # encaçapadas de quem joga (listradas), o que voltou e o que o dono do Espelho lê
				[[9, 10, 11], [9, 10], "2 bolas de Caio voltaram para a mesa."],
				[[12], [12], "1 bola de Caio voltou para a mesa."],
				[[], [], "Caio não tinha bola encaçapada para voltar."]]:
			var s := _match([])
			if duo:
				var players: Array[Dictionary] = []
				for i: int in 4:
					players.append({"name": ["Ana", "Caio", "Bia", "Davi"][i], "side": i % 2, "is_bot": false, "difficulty": 1})
				s = MatchState.create(players)
				s.pace = CardPace.CHAOS.merged({"legendary": 0.0, "specials": false}, true)
				CardSystem.setup(s, [Deck.BASE, Deck.BASE, Deck.BASE, Deck.BASE], [], 3)
				s.is_break = false
				s.side_groups = [G.SOLIDS, G.STRIPES]
			for id: int in [1, 2] + case[0]:
				s.ball(id).pocketed = true
			CardSystem.add_modifier(s, "mirror", 0, -1)
			s.turn_index = 1
			s.turn_started = true
			s.card_slots[1]["hand"] = ["living_dead"] as Array[String]
			s.card_slots[1]["chalk"] = CardSystem.MAX_CHALK
			if CardSystem.play(s, 1, 0, -1, 0) != "living_dead" or s.last_play["how"] != "reflected":
				return "não foi devolvida: %s" % s.last_play
			# Como chega para quem está em outro aparelho
			var far := MatchState.create(s.players)
			NetProtocol.apply_state(far, JSON.parse_string(JSON.stringify(NetProtocol.pack_state(s, 0))))
			var play: Dictionary = NetProtocol.read_play(JSON.parse_string(JSON.stringify(s.last_play)), s.players.size())
			for table: MatchState in [s, far]:
				if not table.ball(1).pocketed or not table.ball(2).pocketed:
					return "voltaram as de quem tinha o Espelho"
				for id: int in case[0]:
					if table.ball(id).pocketed == (id in case[1]):
						return "bola %d: era para voltar %s" % [id, case[1]]
			var names: Array[String] = ["Ana", "Caio", "Bia", "Davi"]
			for p: Dictionary in [s.last_play, play]:
				if not String(PlayNotice.describe(p, names, 0)["note"]).ends_with(case[2]):
					return "o aviso diz: %s" % PlayNotice.describe(p, names, 0)["note"]
	return ""
