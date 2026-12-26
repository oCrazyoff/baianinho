class_name SpecialBalls
extends RefCounted
## Bolas especiais: algumas bolas numeradas nascem diferentes: por partida, só um par do mesmo tipo (uma
## lisa e uma listrada, pedido do dono), para os dois lados ficarem com o mesmo tanto de bolas. Não têm dono, nem
## depois de usadas (`MatchState.ownerless`), e o poder delas só vale quando alguém as encaçapa (pedido do dono).
##  - gold: quem encaçapa sem falta ganha 2 cartas.
##  - tilt: a mesa tomba para o lado da caçapa em que ela caiu, e todas as outras bolas escorregam para lá, menos a
##    branca. Em 1 segundo a mesa volta. A 8 não faz ninguém perder nessa tacada (pedidos do dono).
##  - ice: congela a mesa nas 2 tacadas seguintes.

const KINDS: Array[String] = ["gold", "tilt", "ice"]
const TITLES: Dictionary = {"gold": "Bola Dourada", "tilt": "Bola Torta", "ice": "Bola de Gelo"}
const ABOUT: Dictionary = {
	"gold": "quem encaçapar sem falta ganha 2 cartas.",
	"tilt": "quando cai, a mesa tomba por 1 segundo para o lado da caçapa, e as outras bolas escorregam para lá.",
	"ice": "quando cai, congela a mesa por 2 tacadas.",
}
const GOLD_CARDS: int = 2
## Quanto a mesa fica tombada: com a volta ao plano no desenho (`TableView.TIP_BACK`), dá 1 segundo.
const TILT_TICKS: int = int(SimConstants.TICK_HZ * 0.8)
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
	if state.specials.is_empty():
		return
	var live: Dictionary = state.specials.duplicate()
	var fallen: Array[SimBall] = [] # Bolas Tortas que caíram agora
	var tip: Dictionary = {"down": Vector2.ZERO, "ticks": 0}
	params.on_pocket.append(func(ball: SimBall, events: Array[Dictionary]) -> void:
		var kind: String = live.get(ball.id, "")
		live.erase(ball.id)
		if kind == "tilt":
			fallen.append(ball)
		elif kind == "ice":
			events.append({"type": "freeze", "ball": ball.id, "x": ball.pos.x, "y": ball.pos.y}))
	var forces: Array[Callable] = params.forces # e não `params`: o gancho mora nele e o prenderia na memória
	params.on_tick.append(func(balls: Array[SimBall], events: Array[Dictionary]) -> void:
		if tip["ticks"] > 0:
			tip["ticks"] -= 1
			if tip["ticks"] == 0:
				tip["down"] = Vector2.ZERO
				events.append({"type": "level"})
		for ball: SimBall in fallen:
			if not tip.has("pulling"):
				tip["pulling"] = true
				forces.append(func(o: SimBall, dt: float) -> void:
					if not PhysicsStep.is_cue(o.id):
						ShotParams.push(o, tip["down"] * TILT_PULL * dt))
			# Uma segunda Bola Torta vira a mesa para o lado dela: a inclinação troca, nunca soma
			tip["down"] = _tip(balls, ball, events)
			tip["ticks"] = TILT_TICKS
		fallen.clear())


## A mesa tomba para o lado da caçapa em que a bola `ball` caiu: nas do canto, o lado curto. Devolve a direção.
static func _tip(balls: Array[SimBall], ball: SimBall, events: Array[Dictionary]) -> Vector2:
	var at: Vector2 = ball.pos
	var way := Vector2(at.x, 0.0) if absf(at.x) > SimConstants.HALF_L * 0.5 else Vector2(0.0, at.y)
	var side: int = 0
	for i: int in 4:
		if way.dot(SimTable.side_dir(i)) > way.dot(SimTable.side_dir(side)):
			side = i
	var down: Vector2 = SimTable.side_dir(side)
	for o: SimBall in balls:
		if not o.pocketed and not PhysicsStep.is_cue(o.id):
			ShotParams.push(o, down * TILT_KICK)
	events.append({"type": "tilt", "ball": ball.id, "x": at.x, "y": at.y, "side": side})
	return down


## Gasta as que foram usadas e entrega os efeitos. Roda antes de `CardSystem.after_shot`.
static func after_shot(state: MatchState, events: Array[Dictionary], result: Dictionary) -> void:
	if state.specials.is_empty():
		return
	for e: Dictionary in events:
		var id: int = int(e.get("ball", -1))
		if not state.specials.has(id):
			continue
		var kind: String = state.specials[id]
		if e["type"] == "tilt":
			state.specials.erase(id)
			result["tipped"] = true
		elif e["type"] == "freeze":
			state.specials.erase(id)
			result["frozen"] = true
		elif e["type"] == "pocket" and kind == "gold" and id in result["pocketed"]:
			state.specials.erase(id)
			if not result["foul"]:
				result["gold"] = GOLD_CARDS
