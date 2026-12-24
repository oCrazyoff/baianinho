class_name SpecialBalls
extends RefCounted
## Bolas especiais: algumas bolas numeradas nascem diferentes, sempre em pares do mesmo tipo (uma
## lisa e uma listrada), para os dois lados ficarem com o mesmo tanto de bolas. Não têm dono, nem
## depois de usadas (`MatchState.ownerless`), e o poder delas vale uma vez. Na saída elas não fazem nada, senão gastariam todas na primeira batida.
##  - gold: quem encaçapa sem falta ganha 2 cartas.
##  - bomb: na primeira batida forte, explode e espalha as bolas em volta.
##  - ice: na primeira batida, congela a mesa nas 2 tacadas seguintes.

const KINDS: Array[String] = ["gold", "bomb", "ice"]
const TITLES: Dictionary = {"gold": "Bola Dourada", "bomb": "Bola Bomba", "ice": "Bola de Gelo"}
const ABOUT: Dictionary = {
	"gold": "quem encaçapar sem falta ganha 2 cartas.",
	"bomb": "explode na primeira batida forte e espalha as bolas em volta.",
	"ice": "na primeira batida forte, congela a mesa por 2 tacadas.",
}
const GOLD_CARDS: int = 2
const MIN_HIT: float = 0.3
const BOMB_RADIUS: float = 0.32
const BOMB_STRENGTH: float = 2.0


## Dois pares, cada um de um tipo; nas partidas curtas, um só.
static func deal(state: MatchState) -> void:
	state.specials.clear()
	state.ownerless.clear()
	var kinds: Array[String] = KINDS.duplicate()
	var numbers: Array[int] = []
	for n: int in range(1, state.per_group + 1):
		numbers.append(n)
	for pair: int in 2 if state.per_group >= 7 else 1:
		var kind: String = kinds.pop_at(state.card_rng.randi_range(0, kinds.size() - 1))
		var solid: int = numbers.pop_at(state.card_rng.randi_range(0, numbers.size() - 1))
		for id: int in [solid, solid + 8]: # a listrada de mesma cor
			state.specials[id] = kind
			state.ownerless.append(id)


static func add_hooks(state: MatchState, params: ShotParams) -> void:
	if state.is_break or state.specials.is_empty():
		return
	var live: Dictionary = state.specials.duplicate()
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if live.is_empty() or float(events[-1].get("speed", MIN_HIT)) < MIN_HIT:
			return
		for ball: SimBall in [a, b]:
			var kind: String = live.get(ball.id, "")
			if kind == "bomb":
				live.erase(ball.id)
				ExplosiveEffect.explode(balls, ball.pos, events, BOMB_RADIUS, BOMB_STRENGTH)
				events[-1]["ball"] = ball.id
			elif kind == "ice":
				live.erase(ball.id)
				events.append({"type": "freeze", "ball": ball.id, "x": ball.pos.x, "y": ball.pos.y}))


## Gasta as que foram usadas e entrega os efeitos. Roda antes de `CardSystem.after_shot`.
static func after_shot(state: MatchState, events: Array[Dictionary], result: Dictionary) -> void:
	if state.specials.is_empty():
		return
	for e: Dictionary in events:
		var id: int = int(e.get("ball", -1))
		if not state.specials.has(id):
			continue
		var kind: String = state.specials[id]
		if e["type"] == "freeze" or (e["type"] == "explosion" and kind == "bomb"):
			state.specials.erase(id)
			if kind == "ice":
				result["frozen"] = true
		elif e["type"] == "pocket" and id in result["pocketed"]:
			state.specials.erase(id)
			if kind == "gold" and not result["foul"]:
				result["gold"] = GOLD_CARDS
