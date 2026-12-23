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
	s.turn_index = 1
	if CardSystem.play(s, 0, 0) != "chalk_tax" or CardSystem.chalk(s, 0) != 2 or CardSystem.chalk(s, 1) != 3:
		return "Imposto cobrou errado: %d e %d" % [CardSystem.chalk(s, 0), CardSystem.chalk(s, 1)]
	s = _match(["swap_fate"])
	if CardSystem.play(s, 0, 0) != "swap_fate" or s.side_groups[0] != G.STRIPES or s.side_groups[1] != G.SOLIDS:
		return "Troca de Destino não trocou os grupos"
	if not s.card_slots[0]["discard"].is_empty():
		return "lendária usada foi para o descarte"
	s = _match(["crazy_deck"])
	CardSystem.play(s, 0, 0)
	if s.last_play["extra"].size() != 3 or s.modifiers.size() != 3:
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
	CardSystem.play(s, 0, 0)
	return "" if CardSystem.stealing_from(s, 1) == 0 and CardSystem.stealing_from(s, 0) < 0 else "Espelho não devolveu a Mão Leve"


static func table_cards() -> String:
	var s := _match(["ball_swap", "living_dead"])
	var p1: Vector2 = s.ball(1).pos
	var p9: Vector2 = s.ball(9).pos
	for wrong: Array[int] in [[1] as Array[int], [1, 1] as Array[int], [1, 8] as Array[int], [0, 1] as Array[int], [1, 99] as Array[int]]:
		if CardSystem.play(s, 0, 0, -1, -1, wrong) != "":
			return "aceitou trocar as bolas %s" % [wrong]
	if CardSystem.play(s, 0, 0, -1, -1, [1, 9] as Array[int]) != "ball_swap" or s.ball(1).pos != p9 or s.ball(9).pos != p1:
		return "Troca-Troca não trocou"
	s.turn_index = 1
	if CardSystem.why_not(s, 0, 0) == "":
		return "Volta dos Mortos sem bola para voltar"
	for id: int in [9, 10, 11]:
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
	# Turbo: a mesma força leva a bola mais longe
	var reach: Array[float] = []
	for turbo: bool in [false, true]:
		s = _match([])
		_only(s, {0: Vector2(-1.0, 0.0), 9: Vector2(0.9, 0.4)})
		if turbo:
			CardSystem.add_modifier(s, "turbo", 0, 1)
		_shoot(s, 0.0, 0.28)
		reach.append(s.ball(0).pos.x)
	if reach[1] <= reach[0] + 0.1:
		return "Turbo não ajudou: %s" % [reach]
	# Fantasma: passa pela listrada e acerta a lisa atrás dela
	s = _match([])
	_only(s, {0: Vector2(-0.6, 0.0), 9: Vector2(-0.2, 0.0), 1: Vector2(0.3, 0.0)})
	CardSystem.add_modifier(s, "ghost_ball", 0, 1)
	var events := _shoot(s, 0.0, 0.5)
	if Rules.resolve_shot(s, events)["first_hit"] != 1:
		return "Bola Fantasma bateu na bola do inimigo"
	# Ímã: puxa para a caçapa uma bola que passaria ao lado
	s = _match([])
	_only(s, {0: Vector2(0.1, 0.1), 1: Vector2(0.4, 0.25), 9: Vector2(-0.9, -0.4)})
	CardSystem.add_modifier(s, "whirlpool", 0, 1)
	_shoot(s, PI, 0.1)
	if not s.ball(1).pocketed or s.ball(9).pocketed:
		return "Redemoinho não levou a bola certa"
	# Buraco Negro: engole a bola do meio, mas não a 8 nem a branca
	s = _match([])
	_only(s, {0: Vector2(-0.6, 0.0), 1: Vector2(0.1, 0.1), 8: Vector2(-0.1, -0.12), 9: Vector2(0.9, 0.4)})
	CardSystem.add_modifier(s, "black_hole", 0, 1)
	events = _shoot(s, 0.0, 0.35)
	if not s.ball(1).pocketed or s.ball(8).pocketed or s.ball(0).pocketed:
		return "Buraco Negro engoliu errado"
	# Caçapa Gigante
	s = _match([])
	_only(s, {0: Vector2(0.0, 0.0), 1: Vector2(0.95, 0.45), 9: Vector2(-0.9, -0.4)})
	s.card_slots[0]["hand"] = ["giant_pocket"] as Array[String]
	CardSystem.play(s, 0, 0, 5)
	_shoot(s, Vector2(0.95, 0.45).angle(), 0.4)
	if not s.ball(1).pocketed:
		return "Caçapa Gigante não alcançou"
	# Mesa Torta: a tacada reta entorta, e para
	s = _match([])
	_only(s, {0: Vector2(-0.8, 0.0), 9: Vector2(0.9, 0.5)})
	CardSystem.add_modifier(s, "tilted_table", -1, 2)
	s.modifiers[0]["data"] = {"side": 2}
	_shoot(s, 0.0, 0.25)
	if s.ball(0).pos.y < 0.05 or PhysicsStep.any_moving(s.balls):
		return "Mesa Torta: a branca parou em %s" % s.ball(0).pos
	return ""


static func legendary_shots() -> String:
	# Meteoro: espalha mesmo com a branca indo para o outro lado
	var s := _match(["meteor"])
	_only(s, {0: Vector2(-0.8, 0.0), 1: Vector2(0.5, 0.0), 2: Vector2(0.58, 0.0), 9: Vector2(0.5, 0.08)})
	if CardSystem.play(s, 0, 0, -1, -1, [1] as Array[int]) != "meteor":
		return "Meteoro não foi jogado"
	var before: Vector2 = s.ball(2).pos
	var events := _shoot(s, PI, 0.05)
	if not _has(events, "meteor") or s.ball(2).pos.distance_to(before) < 0.1:
		return "Meteoro não espalhou"
	# Chuva de Brancas: três na mesa durante a tacada, uma depois, sem falta por elas
	s = _match([])
	_only(s, {0: Vector2(-0.5, 0.0), 1: Vector2(0.3, 0.0), 9: Vector2(0.9, 0.4)})
	CardSystem.add_modifier(s, "cue_rain", 0, 1)
	events = _shoot(s, 0.0, 0.4)
	if s.balls.size() != 18:
		return "%d bolas durante a chuva" % s.balls.size()
	events.append({"type": "pocket", "ball": 16, "pocket": 0})
	var r := Rules.resolve_shot(s, events)
	if s.balls.size() != 16 or r["foul"] != (0 in r["pocketed"]) or 16 in r["pocketed"]:
		return "Chuva de Brancas: %s" % r
	# Parar o Tempo
	s = _match([])
	CardSystem.add_modifier(s, "stop_time", 0, 1)
	if not Rules.resolve_shot(s, [] as Array[Dictionary])["continue_turn"] or s.turn_index != 0:
		return "Parar o Tempo passou a vez"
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
		if CardSystem.use_power(s, 0) != id:
			return "%s não foi usado" % id
		match id:
			"curse":
				if CardSystem.aim_flags(s, 1).size() != 3:
					return "Maldição pegou %s" % CardSystem.aim_flags(s, 1)
			"heist":
				if CardSystem.hand(s, 0).size() != 4 or not CardSystem.hand(s, 1).is_empty():
					return "Assalto não levou as cartas"
			"samurai_cut":
				_only(s, {0: Vector2(-0.5, 0.0), 1: Vector2.ZERO, 2: Vector2(0.2, 0.0), 9: Vector2(0.9, 0.4)})
				Rules.resolve_shot(s, _shoot(s, 0.0, 0.3))
				if not s.ball(1).pocketed or s.ball(2).pocketed or s.turn_index != 0:
					return "Corte do Samurai errou"
			"hellfire":
				if _shoot(s, 0.0, 0.9).filter(func(e: Dictionary) -> bool: return e["type"] == "explosion").size() != 5:
					return "Fogo do Inferno não explodiu 5 vezes"
	return ""


static func special_balls() -> String:
	var s := _match([])
	s.pace = CardPace.CHAOS
	SpecialBalls.deal(s)
	if s.specials.size() != 3 or s.specials.has(0) or s.specials.has(8) or s.clone().specials != s.specials:
		return "sorteio errado: %s" % s.specials
	# Dourada: 2 cartas a mais para quem encaçapa
	s.specials = {1: "gold"}
	s.ball(1).pocketed = true
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1, "speed": 1.0}, {"type": "pocket", "ball": 1, "pocket": 0}] as Array[Dictionary])
	if CardSystem.hand(s, 0).size() != 3 or not s.specials.is_empty():
		return "Dourada deu %d cartas" % CardSystem.hand(s, 0).size()
	for kind: String in ["bomb", "ice"]:
		s = _match([])
		_only(s, {0: Vector2(-0.5, 0.0), 1: Vector2.ZERO, 9: Vector2(0.1, 0.1)})
		s.specials = {1: kind}
		s.is_break = true
		if _has(_shoot(s.clone(), 0.0, 0.4), "explosion"):
			return "bomba explodiu na saída"
		s.is_break = false
		var events := _shoot(s, 0.0, 0.4)
		Rules.resolve_shot(s, events)
		if not s.specials.is_empty() or not _has(events, "explosion" if kind == "bomb" else "freeze"):
			return "%s não funcionou" % kind
		if kind == "ice" and (s.modifiers.size() != 1 or int(s.modifiers[0]["shots"]) != 2):
			return "a mesa não congelou por 2 tacadas"
	return ""


## Lendária é rara: na sorte de muitas compras, perto da chance combinada, e nunca no baralho.
static func legendary_luck() -> String:
	if CardLibrary.legendary_ids().size() != 8 or CardLibrary.unlocked_ids(99).any(CardLibrary.is_legendary):
		return "lendária dentro do baralho"
	var s := _match([])
	s.pace = CardPace.CHAOS
	var got: int = 0
	for i: int in 4000:
		CardSystem.hand(s, 0).clear()
		CardSystem.draw(s, 0, 1)
		s.card_slots[0]["deck"] = CardLibrary.unlocked_ids(99)
		got += 1 if CardLibrary.is_legendary(CardSystem.hand(s, 0)[0]) else 0
	return "" if got > 80 and got < 165 else "%d lendárias em 4000 cartas" % got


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
	s.specials = {3: "bomb"}
	s.side_groups = [G.NONE, G.NONE]
	if BallBalloon.info(s, 5, 0)["owner"] != "Ainda sem dono":
		return "mesa aberta com dono"
	s.side_groups = [1, 2]
	var bomb: Dictionary = BallBalloon.info(s, 3, 0)
	if bomb["title"] != "Bola Bomba" or bomb["group"] != "Lisa 3" or not bomb["mine"] or not String(bomb["text"]).contains("explode"):
		return "bomba: %s" % bomb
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
	for want: Array in [[0, "Rubi inverteu a jogada!", "foi você", PlayNotice.Tone.BAD], [1, "Você inverteu a jogada!", "foi Ana", PlayNotice.Tone.GOOD],
			[2, "Rubi inverteu a jogada!", "foi Ana", PlayNotice.Tone.NEUTRAL], [-1, "Rubi inverteu a jogada!", "foi Ana", PlayNotice.Tone.NEUTRAL]]:
		var d: Dictionary = PlayNotice.describe(s.last_play, names, want[0])
		if d["title"] != want[1] or not String(d["note"]).contains(want[2]) or d["tone"] != want[3]:
			return "Espelho para %d: %s" % [want[0], d]
	# Voltou, mas não há o que fazer em quem jogou
	CardSystem.add_modifier(s, "mirror", 1, -1)
	CardSystem.play(s, 0, 0)
	if s.last_play["hit"] or not String(PlayNotice.describe(s.last_play, names, 0)["note"]).contains("não teve efeito em você"):
		return "devolvida sem efeito: %s" % s.last_play
	# Bot rouba na hora: diz qual carta foi
	s = _match(["light_fingers"])
	s.turn_index = 1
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
