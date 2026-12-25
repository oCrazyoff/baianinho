class_name SpecialBalls
extends RefCounted
## Bolas especiais: algumas bolas numeradas nascem diferentes: por partida, só um par do mesmo tipo (uma
## lisa e uma listrada, pedido do dono), para os dois lados ficarem com o mesmo tanto de bolas. Não têm dono, nem
## depois de usadas (`MatchState.ownerless`), e o poder delas vale uma vez. Na saída elas não fazem nada, senão gastariam todas na primeira batida.
##  - gold: quem encaçapa sem falta ganha 2 cartas.
##  - tilt: na primeira batida forte, a mesa tomba para o lado em que ela saiu, e todas as outras bolas escorregam para lá
##    até o fim da tacada, menos a branca. A 8 não faz ninguém perder nessa tacada (pedidos do dono).
##  - ice: na primeira batida, congela a mesa nas 2 tacadas seguintes.

const KINDS: Array[String] = ["gold", "tilt", "ice"]
const TITLES: Dictionary = {"gold": "Bola Dourada", "tilt": "Bola Torta", "ice": "Bola de Gelo"}
const ABOUT: Dictionary = {
	"gold": "quem encaçapar sem falta ganha 2 cartas.",
	"tilt": "na primeira batida forte, a mesa tomba para o lado em que ela sair, e as outras bolas escorregam para lá.",
	"ice": "na primeira batida forte, congela a mesa por 2 tacadas.",
}
const GOLD_CARDS: int = 2
const MIN_HIT: float = 0.3
## Empurrão na hora em que a mesa tomba (m/s) e o que continua puxando quem está rolando (m/s²). Puxando mais que o
## atrito do pano, as bolas não parariam nunca.
const TILT_KICK: float = 0.55
const TILT_PULL: float = 0.15


static func deal(state: MatchState) -> void:
	state.specials.clear()
	state.ownerless.clear()
	var kind: String = KINDS[state.card_rng.randi_range(0, KINDS.size() - 1)]
	var solid: int = state.card_rng.randi_range(1, state.per_group)
	for id: int in [solid, solid + 8]: # a listrada de mesma cor
		state.specials[id] = kind
		state.ownerless.append(id)


static func add_hooks(state: MatchState, params: ShotParams) -> void:
	if state.is_break or state.specials.is_empty():
		return
	var live: Dictionary = state.specials.duplicate()
	var forces: Array[Callable] = params.forces # e não `params`: o gancho mora nele e o prenderia na memória
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if live.is_empty() or float(events[-1].get("speed", MIN_HIT)) < MIN_HIT:
			return
		for ball: SimBall in [a, b]:
			var kind: String = live.get(ball.id, "")
			if kind == "tilt":
				live.erase(ball.id)
				_tip(balls, ball, b if ball == a else a, forces, events)
			elif kind == "ice":
				live.erase(ball.id)
				events.append({"type": "freeze", "ball": ball.id, "x": ball.pos.x, "y": ball.pos.y}))


## A mesa tomba para o lado (um dos 4) em que a bola `ball` saiu da batida com `other`.
static func _tip(balls: Array[SimBall], ball: SimBall, other: SimBall, forces: Array[Callable], events: Array[Dictionary]) -> void:
	var way: Vector2 = ball.vel if ball.vel.length() > 0.05 else other.vel
	var side: int = 0
	for i: int in 4:
		if way.dot(SimTable.side_dir(i)) > way.dot(SimTable.side_dir(side)):
			side = i
	var down: Vector2 = SimTable.side_dir(side)
	for o: SimBall in balls:
		if not o.pocketed and not PhysicsStep.is_cue(o.id) and o != ball:
			ShotParams.push(o, down * TILT_KICK)
	forces.append(func(o: SimBall, dt: float) -> void:
		if not PhysicsStep.is_cue(o.id):
			ShotParams.push(o, down * TILT_PULL * dt))
	events.append({"type": "tilt", "ball": ball.id, "x": ball.pos.x, "y": ball.pos.y, "side": side})


## Gasta as que foram usadas e entrega os efeitos. Roda antes de `CardSystem.after_shot`.
static func after_shot(state: MatchState, events: Array[Dictionary], result: Dictionary) -> void:
	if state.specials.is_empty():
		return
	for e: Dictionary in events:
		var id: int = int(e.get("ball", -1))
		if not state.specials.has(id):
			continue
		var kind: String = state.specials[id]
		if e["type"] in ["freeze", "tilt"]:
			state.specials.erase(id)
			if kind == "tilt":
				result["tipped"] = true
			if kind == "ice":
				result["frozen"] = true
		elif e["type"] == "pocket" and id in result["pocketed"]:
			state.specials.erase(id)
			if kind == "gold" and not result["foul"]:
				result["gold"] = GOLD_CARDS
