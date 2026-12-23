class_name MeteorEffect
extends CardEffect
## Na hora da tacada, um meteoro cai em cima da bola escolhida e espalha tudo.


@export var radius: float = 0.55
@export var strength: float = 4.0


func needs_balls() -> int:
	return 1


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	var ball: SimBall = state.ball(int((mod["data"] as Dictionary).get("ball0", 0)))
	if ball == null or ball.id == 0 or ball.pocketed:
		return
	# Um pouquinho fora do centro, para a própria bola também voar
	var at: Vector2 = ball.pos + Vector2(0.012, 0.007)
	params.on_start.append(func(balls: Array[SimBall], events: Array[Dictionary]) -> void:
		ExplosiveEffect.explode(balls, at, events, radius, strength)
		events[-1]["type"] = "meteor")


## A bola com mais vizinhas em volta.
func pick_balls(state: MatchState, _player: int) -> Array[int]:
	var best: int = -1
	var best_n: int = -1
	for b: SimBall in state.balls:
		if b.pocketed or b.id in [0, 8]:
			continue
		var n: int = 0
		for o: SimBall in state.balls:
			n += 1 if not o.pocketed and o.pos.distance_to(b.pos) < radius else 0
		if n > best_n:
			best = b.id
			best_n = n
	var out: Array[int] = []
	if best > 0:
		out.append(best)
	return out


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not pick_balls(state, player).is_empty()


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
