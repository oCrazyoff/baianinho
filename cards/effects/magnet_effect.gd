class_name MagnetEffect
extends CardEffect
## As caçapas puxam as bolas de quem joga que estão rolando. Com `kick`, elas já saem andando para a caçapa mais perto.


@export var reach: float = 0.4
@export var pull: float = 1.2
@export var kick: float = 0.0


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var ids: Array[int] = state.own_targets()
	var pockets: Array[Vector2] = SimTable.pockets()
	params.forces.append(func(b: SimBall, dt: float) -> void:
		if not b.id in ids:
			return
		for i: int in pockets.size():
			var delta: Vector2 = pockets[i] - b.pos
			var d: float = delta.length()
			if d < reach and d > 0.001 and not params.is_blocked(i, b.id):
				ShotParams.push(b, delta / d * pull * dt))
	if kick > 0.0:
		params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
			for b: SimBall in balls:
				if b.pocketed or not b.id in ids:
					continue
				var p: Vector2 = pockets[params.nearest_pocket(b.pos, b.id)]
				# Força para chegar: quanto mais longe, mais rápido sai
				ShotParams.push(b, (p - b.pos).normalized() * minf(kick + b.pos.distance_to(p), 1.8)))


static func nearest(from: Vector2) -> int:
	var best: int = 0
	for i: int in SimTable.pockets().size():
		if from.distance_squared_to(SimTable.pockets()[i]) < from.distance_squared_to(SimTable.pockets()[best]):
			best = i
	return best


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not state.own_targets(int(state.players[player]["side"])).is_empty()


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só falta a 8, e as caçapas não puxam ela"


## Com a mesa aberta puxa as dos dois lados igual: o bot guarda.
func bot_value(state: MatchState, player: int) -> float:
	return 0.0 if state.side_groups[int(state.players[player]["side"])] == MatchState.Group.NONE else 0.9
