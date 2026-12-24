class_name MeteorEffect
extends CardEffect
## Um meteoro cai na bola escolhida, que é de quem joga: na primeira batida da branca, ela e as vizinhas
## dele voam direto para a caçapa, e o resto se espalha. Só depois da batida, para a tacada
## ainda ter que acertar uma bola: se ela sumisse antes, a mira escolhida virava falta.

@export var radius: float = 0.55
@export var strength: float = 3.0
## Quantas bolas caem, contando a escolhida, e até que distância dela.
@export var count: int = 3
@export var crush: float = 0.35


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
			return not o.pocketed and (o == chosen or o.id in ids and o.pos.distance_to(at) < crush))
		hit.sort_custom(func(x: SimBall, y: SimBall) -> bool: return x.pos.distance_squared_to(at) < y.pos.distance_squared_to(at))
		ExplosiveEffect.explode(balls, at, events, radius, strength)
		events[-1]["type"] = "meteor"
		for o: SimBall in hit.slice(0, count):
			var pocket: int = params.nearest_pocket(o.pos, o.id)
			o.stop()
			o.pocketed = true
			o.pos = SimTable.pockets()[pocket]
			events.append({"type": "pocket", "ball": o.id, "pocket": pocket}))


## A bola de quem joga com mais vizinhas também dele.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var ids: Array[int] = state.own_targets(int(state.players[player]["side"]))
	var best: Array[int] = []
	var best_n: int = -1
	for id: int in ids:
		var n: int = 0
		for o: int in ids:
			n += 1 if state.ball(o).pos.distance_to(state.ball(id).pos) < crush else 0
		if n > best_n:
			best = [id]
			best_n = n
	return best


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not state.own_targets(int(state.players[player]["side"])).is_empty()


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só falta a 8, e o meteoro não cai nela"


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.4
