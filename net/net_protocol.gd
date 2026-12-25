class_name NetProtocol
extends RefCounted
## Mensagens do online: JSON com um campo `type`. Aqui ficam a versão, a conversão do
## estado da partida e a limpeza do que chega de fora. Código puro.
##
## Do jogador para quem roda a partida:
##   hello {v, name, level, title, character, power, deck}   sync   leave
##   aim {a, p, e, sx, sy}   shot {a, p, e, sx, sy, cx?, cy?}
##   golden_vote {gold} (a 8 caiu antes da hora: acabar ou tacada de ouro)
##   place {cx, cy} (a branca, depois de uma falta)   play_card {index, id, pocket, enemy, balls}   power   rematch
##   watch (quem só assiste no torneio vai para a próxima mesa)
## De quem roda a partida para os jogadores:
##   refused {reason, v}   room {...}   start {..., rolling} (rolling: a "shot" vem em seguida)   turn {state, played, attacks} (listas de MatchState.last_play)   aim {...}   place {cx, cy}
##   sold {id, chalk} (só para quem vendeu; os outros recebem um "note")   card {play, state} (play: como MatchState.last_play; vazio = não valeu)   stole {player, from, id}   shot {player, a, p, real, cx, cy}   result {result, shooter, state}
##   cup {phase: break/play/done, next, you, host, tables, cup} (a chave do torneio, como em Cup.pack)
##   golden {state} (votação da tacada de ouro, a cada voto)
##   who (quem criou a sala atualizou o jogo e voltou: mandem "hello" de novo)
##   note {text}   beat (sinal de vida, se passou uns segundos sem mandar nada)

## Suba quando mudar mensagem, regra ou física: versões diferentes não jogam juntas.
const VERSION: int = 19

const C = preload("res://simulation/constants.gd")


## A jogada de carta que chegou, conferida: {} se não der para mostrar.
static func read_play(d: Dictionary, players: int) -> Dictionary:
	var by: int = integer(d, "by")
	var to: int = integer(d, "to")
	if CardLibrary.get_card(text(d, "id")) == null or by < 0 or by >= players or to >= players:
		return {}
	var known := func(id: Variant) -> bool: return CardLibrary.get_card(str(id)) != null
	return {"id": text(d, "id"), "by": by, "to": to, "on": integer(d, "on"), "how": text(d, "how"), "hit": d.get("hit", true) != false, "count": integer(d, "count", -1),
		"taken": strings(list(d, "taken").filter(known)), "extra": strings(list(d, "extra").filter(known)), "extra_on": ints(list(d, "extra_on"))}


## As jogadas de uma lista que chegou (`played` e `attacks` de "turn"), sem as que não servem.
static func read_plays(d: Dictionary, key: String, players: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for v: Variant in list(d, key):
		var play: Dictionary = read_play(v, players) if v is Dictionary else {}
		if not play.is_empty():
			out.append(play)
	return out


static func encode(d: Dictionary) -> String:
	return JSON.stringify(d, "", false, true) # precisão total: a física sai igual nos dois lados


## Texto -> Dictionary ({} se não for uma mensagem).
static func decode(text: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	return json.data


# --- leitura segura -----------------------------------------------------------------

static func num(d: Dictionary, key: String, fallback: float = 0.0) -> float:
	var v: Variant = d.get(key)
	if not (v is float or v is int) or not is_finite(float(v)):
		return fallback
	return float(v)


static func integer(d: Dictionary, key: String, fallback: int = 0) -> int:
	return int(clampf(num(d, key, fallback), -1e12, 1e12))


static func text(d: Dictionary, key: String, max_length: int = 64) -> String:
	var v: Variant = d.get(key)
	return (v as String).strip_edges().strip_escapes().left(max_length) if v is String else ""


static func dict(d: Dictionary, key: String) -> Dictionary:
	var v: Variant = d.get(key)
	return v if v is Dictionary else {}


static func list(d: Dictionary, key: String) -> Array:
	var v: Variant = d.get(key)
	return v if v is Array else []


static func strings(values: Array) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in values:
		out.append(str(v))
	return out


static func ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for v: Variant in values:
		out.append(int(v))
	return out


# --- mira e tacada ------------------------------------------------------------------

static func pack_shot(angle: float, power: float, spin: Vector2, elevation: float) -> Dictionary:
	return {"a": angle, "p": power, "sx": spin.x, "sy": spin.y, "e": elevation}


## Sempre dentro dos limites do jogo, venha o que vier.
static func read_shot(d: Dictionary) -> Dictionary:
	return {
		"angle": wrapf(num(d, "a"), -PI, PI),
		"power": clampf(num(d, "p"), 0.0, 1.0),
		"spin": Vector2(num(d, "sx"), num(d, "sy")).limit_length(1.0),
		"elevation": clampf(num(d, "e"), 0.0, C.MAX_ELEVATION),
	}


## Lugar da branca que veio na mensagem (Vector2.INF se não veio).
static func read_cue(d: Dictionary) -> Vector2:
	return Vector2(num(d, "cx", INF), num(d, "cy", INF))


# --- estado da partida ----------------------------------------------------------------

## O que o jogador `viewer` pode saber: a mão dele e a do parceiro. Dos inimigos, só a quantidade,
## e nem isso conta que eles usaram uma defesa (`CardSystem.is_secret`).
static func pack_state(state: MatchState, viewer: int) -> Dictionary:
	var balls: Array = []
	for b: SimBall in state.balls:
		balls.append([b.id, b.pos.x, b.pos.y, 1 if b.pocketed else 0])
	var slots: Array = []
	# Mão Leve: enquanto escolhe, quem jogou a carta vê a mão daquele inimigo (e só ele vê)
	var stealing: int = CardSystem.stealing_from(state, viewer) if viewer >= 0 else -1
	for i: int in state.card_slots.size():
		var slot: Dictionary = state.card_slots[i]
		var hand: Array[String] = slot["hand"]
		slots.append({"hand": hand.duplicate() if viewer >= 0 and (i % 2 == viewer % 2 or i == stealing) else [], "count": hand.size() if i == stealing else CardSystem.seen_hand(state, viewer, i), "chalk": CardSystem.seen_chalk(state, viewer, i),
			"power": slot["power"], "charge": slot["charge"], "pile": CardSystem.pile(state, i) if i == viewer else []})
	var specials: Array = []
	for id: int in state.specials:
		specials.append([id, state.specials[id]])
	return {
		"specials": specials, "ownerless": state.ownerless,
		"golden": GoldenShot.pack(state),
		"balls": balls,
		"turn": state.turn_index,
		"groups": state.side_groups.duplicate(),
		"break": state.is_break,
		"winner": state.winner_side,
		"shots": state.shot_count,
		"free": state.cue_free,
		"slots": slots,
		"mods": state.modifiers.filter(func(m: Dictionary) -> bool: return not CardSystem.is_secret(state, m, viewer)).duplicate(true),
		"running": state.shot_running,
		"steal": [viewer, stealing],
	}


## Põe o estado recebido em `state`. Com `with_balls` falso (bolas rolando na tela),
## só mudam as cartas e os efeitos.
static func apply_state(state: MatchState, d: Dictionary, with_balls: bool = true) -> void:
	state.card_slots.clear()
	for s: Dictionary in list(d, "slots"):
		var hand: Array[String] = strings(list(s, "hand"))
		while hand.size() < integer(s, "count"):
			hand.append("") # carta virada: não dá para saber qual é
		state.card_slots.append({"deck": strings(list(s, "pile")), "hand": hand, "discard": [] as Array[String], "resting": [] as Array[String],
			"legends": [] as Array[String], "borrowed": [],
			"chalk": integer(s, "chalk"), "perks": {}, "power": text(s, "power"), "charge": integer(s, "charge"), "misses": 0})
	var stealing: Array[int] = ints(list(d, "steal"))
	if stealing.size() == 2 and stealing[1] >= 0 and maxi(stealing[0], stealing[1]) < state.card_slots.size():
		state.card_slots[stealing[0]]["stealing"] = stealing[1]
	state.modifiers.clear()
	for m: Dictionary in list(d, "mods"):
		var data: Dictionary = dict(m, "data").duplicate()
		for k: String in data:
			if data[k] is float:
				data[k] = int(data[k])
		state.modifiers.append({"card": text(m, "card"), "player": integer(m, "player"), "shots": integer(m, "shots"), "data": data,
			"by": clampi(integer(m, "by", -1), -1, state.card_slots.size() - 1)})
	if not with_balls:
		return
	state.golden = GoldenShot.unpack(dict(d, "golden"))
	state.specials.clear()
	for v: Array in list(d, "specials"):
		state.specials[int(v[0])] = String(v[1])
	state.ownerless.clear()
	for id: Variant in list(d, "ownerless"):
		state.ownerless.append(int(id))
	state.balls.clear()
	for v: Array in list(d, "balls"):
		var b := SimBall.new(int(v[0]), Vector2(float(v[1]), float(v[2])))
		b.pocketed = int(v[3]) == 1
		state.balls.append(b)
	state.turn_index = integer(d, "turn")
	state.side_groups = ints(list(d, "groups"))
	state.is_break = bool(d["break"])
	state.winner_side = integer(d, "winner", -1)
	state.shot_count = integer(d, "shots")
	state.cue_free = bool(d["free"])
	state.shot_running = bool(d["running"])


## Resultado das regras com os tipos que a tela espera (no JSON todo número vira float).
static func read_result(d: Dictionary) -> Dictionary:
	return {
		"foul": bool(d.get("foul", false)),
		"pocketed": ints(list(d, "pocketed")),
		"continue_turn": bool(d.get("continue_turn", false)),
		"game_over": bool(d.get("game_over", false)),
		"winner_side": integer(d, "winner_side", -1),
		"message": text(d, "message", 200),
		"own_pocketed": integer(d, "own_pocketed"),
		"cards_drawn": integer(d, "cards_drawn"),
		"chalk_gained": integer(d, "chalk_gained"),
		"gold": integer(d, "gold"),
		"frozen": bool(d.get("frozen", false)),
		"tipped": bool(d.get("tipped", false)),
		"rewind": bool(d.get("rewind", false)),
		"golden": text(d, "golden"),
		"cursed": bool(d.get("cursed", false)),
	}
