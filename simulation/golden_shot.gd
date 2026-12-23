class_name GoldenShot
extends RefCounted
## Tacada de ouro (pedido do dono): a 8 caiu antes da hora. Em vez de a partida acabar ali,
## todos votam entre acabar (vence o outro lado de quem derrubou) e uma disputa de pênaltis:
## cada um joga a mesma tacada, só com a branca e a 8, saindo do mesmo lugar e com a mesma
## mira inicial. Se o outro lado encaçapar mais, vence a partida; se for o de quem derrubou a 8,
## o jogo volta de onde estava. Empatou, todos votam de novo.
##
## Empate na votação, ou voto que não veio, vale tacada de ouro.
## Mora em `MatchState.golden` ({} = não está acontecendo). As cartas saem de cena. Código puro.
##   {"stage": "vote" | "shoot", "loser": lado que derrubou a 8, "round": int,
##    "votes": por jogador (-1 = não votou, 0 = acabar, 1 = tacada de ouro),
##    "shots": por jogador (-1 = falta jogar, 0 = errou, 1 = acertou),
##    "left": bolas de grupo que estavam na mesa, "cue" e "eight": Vector2,
##    "saved": o jogo que ficou parado (só no aparelho que roda a partida)}

const C = preload("res://simulation/constants.gd")
const TRY_POWER: float = 0.45


static func voting(state: MatchState) -> bool:
	return state.golden.get("stage", "") == "vote"


static func shooting(state: MatchState) -> bool:
	return state.golden.get("stage", "") == "shoot"


## A 8 caiu antes da hora na tacada do lado `loser`: guarda o jogo e abre a votação.
static func start(state: MatchState, loser: int) -> void:
	var left: Array[int] = []
	for b: SimBall in state.balls:
		if not b.pocketed and MatchState.group_of(b.id) != MatchState.Group.NONE:
			left.append(b.id)
	var saved: Dictionary = _save(state)
	state.ball(8).pocketed = true # até a disputa decidir
	state.golden = {"stage": "vote", "loser": loser, "round": 1, "votes": _blank(state), "shots": _blank(state),
		"left": left, "cue": Vector2.ZERO, "eight": Vector2.ZERO, "saved": saved}
	state.card_slots = []
	state.modifiers = []
	state.specials = {}
	state.cue_free = false


static func _save(state: MatchState) -> Dictionary:
	var balls: Array = []
	for b: SimBall in state.balls:
		balls.append([b.id, b.pos, b.pocketed])
	return {"balls": balls, "slots": state.card_slots, "modifiers": state.modifiers, "specials": state.specials,
		"cue_free": state.cue_free, "turn": state.turn_index}


## Quem derrubou a 8 se salvou: tudo volta para onde estava.
static func _resume(state: MatchState) -> void:
	var saved: Dictionary = state.golden["saved"]
	state.golden = {}
	state.balls.clear()
	for v: Array in saved["balls"]:
		var b := SimBall.new(int(v[0]), v[1])
		b.pocketed = v[2]
		state.balls.append(b)
	state.card_slots = saved["slots"]
	state.modifiers = saved["modifiers"]
	state.specials = saved["specials"]
	state.cue_free = saved["cue_free"]
	state.turn_index = saved["turn"]


static func _blank(state: MatchState) -> Array[int]:
	var out: Array[int] = []
	out.resize(state.players.size())
	out.fill(-1)
	return out


# --- votação --------------------------------------------------------------------------

## false = não é hora de votar ou esse jogador já votou.
static func vote(state: MatchState, player: int, gold: bool) -> bool:
	if not voting(state) or player < 0 or player >= state.players.size() or int(state.golden["votes"][player]) >= 0:
		return false
	state.golden["votes"][player] = int(gold)
	return true


## Quem derrubou a 8 sempre quer a chance; o outro lado às vezes prefere acabar logo.
static func bot_vote(state: MatchState, player: int, rng: RandomNumberGenerator) -> bool:
	return int(state.players[player]["side"]) == int(state.golden["loser"]) or rng.randf() < 0.6


static func all_voted(state: MatchState) -> bool:
	return voting(state) and not -1 in (state.golden["votes"] as Array)


## Conta os votos. Devolve o resultado final, se a mesa quis acabar, ou {} e a disputa começa.
static func close_vote(state: MatchState, rng: RandomNumberGenerator) -> Dictionary:
	var votes: Array = state.golden["votes"]
	if votes.count(0) * 2 > votes.size():
		return _over(state, 1 - int(state.golden["loser"]), "A 8 caiu antes da hora!")
	state.golden["stage"] = "shoot"
	state.golden["shots"] = _blank(state)
	for b: SimBall in state.balls:
		b.stop()
		b.pocketed = not b.id in [0, 8]
	_choose_spots(state, rng)
	place(state)
	# Começa por quem joga depois de quem derrubou a 8
	while int(state.current_player()["side"]) == int(state.golden["loser"]):
		state.turn_index = (state.turn_index + 1) % state.players.size()
	return {}


## Uma tacada que dá para acertar, mas não de graça: tem corte, e a física confirma que cai.
static func _choose_spots(state: MatchState, rng: RandomNumberGenerator) -> void:
	state.golden["cue"] = SimTable.head_spot()
	state.golden["eight"] = Vector2(C.HALF_L * 0.55, C.HALF_W * 0.45)
	for i: int in 200:
		var goal: Vector2 = SimTable.pocket_aim_point(rng.randi_range(0, 5))
		var eight := Vector2(rng.randf_range(-0.75, 0.75) * C.HALF_L, rng.randf_range(-0.65, 0.65) * C.HALF_W)
		var far: float = eight.distance_to(goal)
		if far < 0.3 or far > 0.65:
			continue
		var to_goal: Vector2 = (goal - eight) / far
		var ghost: Vector2 = eight - to_goal * C.BALL_RADIUS * 2.0
		var cut: float = rng.randf_range(deg_to_rad(10.0), deg_to_rad(28.0)) * (1.0 if rng.randf() < 0.5 else -1.0)
		var way: Vector2 = to_goal.rotated(cut)
		var cue: Vector2 = ghost - way * rng.randf_range(0.35, 0.65)
		var balls: Array[SimBall] = [SimBall.new(0, cue), SimBall.new(8, eight)]
		if absf(cue.x) > C.HALF_L - 0.12 or absf(cue.y) > C.HALF_W - 0.12 or not SimTable.can_place(balls, cue):
			continue
		if _goes_in(balls, way.angle()) and not _goes_in(balls, (eight - cue).angle()):
			state.golden["cue"] = cue
			state.golden["eight"] = eight
			return


static func _goes_in(balls: Array[SimBall], angle: float) -> bool:
	var sim: Array[SimBall] = [balls[0].copy(), balls[1].copy()]
	PhysicsStep.strike(sim, angle, TRY_POWER)
	PhysicsStep.simulate_to_rest(sim, C.TICK_HZ * 10)
	return sim[1].pocketed and not sim[0].pocketed


# --- disputa --------------------------------------------------------------------------

## Põe a branca e a 8 no lugar combinado, antes de cada tacada.
static func place(state: MatchState) -> void:
	for id: int in [0, 8]:
		var b: SimBall = state.ball(id)
		b.stop()
		b.pocketed = false
		b.pos = state.golden["cue" if id == 0 else "eight"]


## Quantas cada lado acertou nesta rodada.
static func hits(state: MatchState) -> Array[int]:
	var out: Array[int] = [0, 0]
	for i: int in state.players.size():
		if int(state.golden["shots"][i]) == 1:
			out[int(state.players[i]["side"])] += 1
	return out


## Fim de uma tacada da disputa, no lugar das regras normais (Rules.resolve_shot).
static func finish_shot(state: MatchState, pocketed: Array[int]) -> Dictionary:
	var hit: bool = 8 in pocketed and not 0 in pocketed
	var shots: Array = state.golden["shots"]
	shots[state.turn_index] = int(hit)
	state.shot_count += 1
	if not -1 in shots:
		var score: Array[int] = hits(state)
		if score[0] != score[1]:
			var winner: int = 0 if score[0] > score[1] else 1
			if winner == int(state.golden["loser"]):
				_resume(state)
				return _result("saved", "Tacada de ouro: %d a %d! O jogo continua de onde estava" % [score[winner], score[1 - winner]], pocketed)
			return _over(state, winner, "Tacada de ouro: %d a %d!" % [score[winner], score[1 - winner]], pocketed)
		state.golden["stage"] = "vote"
		state.golden["round"] = int(state.golden["round"]) + 1
		state.golden["votes"] = _blank(state)
		return _result("hit" if hit else "miss", "Empate na tacada de ouro: %d a %d" % score, pocketed)
	while int(shots[state.turn_index]) >= 0:
		state.turn_index = (state.turn_index + 1) % state.players.size()
	return _result("hit" if hit else "miss", "Encaçapou a 8!" if hit else "A branca caiu junto" if 8 in pocketed else "Errou a 8", pocketed)


static func _over(state: MatchState, winner: int, message: String, pocketed: Array[int] = []) -> Dictionary:
	state.winner_side = winner
	var r: Dictionary = _result("", message, pocketed)
	r["game_over"] = true
	r["winner_side"] = winner
	return r


static func _result(golden: String, message: String, pocketed: Array[int]) -> Dictionary:
	return {"foul": false, "reason": "", "pocketed": pocketed, "first_hit": -1, "continue_turn": false, "game_over": false,
		"winner_side": -1, "message": message, "own_pocketed": 0, "golden": golden}


# --- rede -----------------------------------------------------------------------------

static func pack(state: MatchState) -> Dictionary:
	if state.golden.is_empty():
		return {}
	var d: Dictionary = state.golden.duplicate()
	d.erase("saved")
	for k: String in ["cue", "eight"]:
		d[k] = [state.golden[k].x, state.golden[k].y]
	return d


static func unpack(d: Dictionary) -> Dictionary:
	if d.is_empty():
		return {}
	var out: Dictionary = {"stage": String(d["stage"]), "loser": int(d["loser"]), "round": int(d["round"])}
	for k: String in ["votes", "shots", "left"]:
		out[k] = NetProtocol.ints(d[k])
	for k: String in ["cue", "eight"]:
		out[k] = Vector2(float(d[k][0]), float(d[k][1]))
	return out
