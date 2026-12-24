class_name MeteorEffect
extends CardEffect
## Um meteoro cai na bola escolhida, que é de quem joga: na primeira batida da branca, ela e as 2 dele mais perto dela
## voam direto para a caçapa, e o resto se espalha. Só depois da batida, para a tacada
## ainda ter que acertar uma bola: se ela sumisse antes, a mira escolhida virava falta.

@export var radius: float = 0.55
@export var strength: float = 3.0
## Quantas bolas caem, contando a escolhida.
@export var count: int = 3


func needs_balls() -> int:
	return 1


func ball_ok(state: MatchState, player: int, id: int) -> bool:
	return id in state.own_targets(int(state.players[player]["side"]))


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	var target: int = int((mod["data"] as Dictionary).get("ball0", 0))
	var ids: Array[int] = state.own_targets()
	var done: Array[bool] = [false]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or PhysicsStep.is_cue(a.id) == PhysicsStep.is_cue(b.id):
			return
		done[0] = true
		var chosen: SimBall = PhysicsStep.find_ball(balls, target)
		if chosen == null or chosen.pocketed:
			return
		var at: Vector2 = chosen.pos
		var hit: Array[SimBall] = balls.filter(func(o: SimBall) -> bool:
			return not o.pocketed and (o == chosen or o.id in ids))
		hit.sort_custom(func(x: SimBall, y: SimBall) -> bool: return x.pos.distance_squared_to(at) < y.pos.distance_squared_to(at))
		ExplosiveEffect.explode(balls, at, events, radius, strength)
		events[-1]["type"] = "meteor"
		for o: SimBall in hit.slice(0, count):
			var pocket: int = params.nearest_pocket(o.pos, o.id)
			o.stop()
			o.pocketed = true
			o.pos = SimTable.pockets()[pocket]
			events.append({"type": "pocket", "ball": o.id, "pocket": pocket}))


## Qualquer uma leva as 2 mais perto: a melhor é a que está pior de encaçapar.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var out: Array[int] = []
	var best: float = -1.0
	for id: int in state.own_targets(int(state.players[player]["side"])):
		var p: Vector2 = state.ball(id).pos
		var d: float = p.distance_to(SimTable.pockets()[SimTable.nearest_pocket(p)])
		if d > best:
			best = d
			out = [id]
	return out


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not state.own_targets(int(state.players[player]["side"])).is_empty()


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só falta a 8, e o meteoro não cai nela"


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.4
