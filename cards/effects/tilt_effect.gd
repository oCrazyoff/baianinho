class_name TiltEffect
extends CardEffect
## A mesa inclina para o lado escolhido, e só as bolas de quem joga escorregam para lá. Começa quando a branca bate:
## antes disso, elas saíam do lugar em que a pessoa mirou, e a carta atrapalhava quem usou. Pelo mesmo motivo, a bola
## que a branca acertou segue o caminho dela. A 8 não faz ninguém perder nessa tacada (pedido do dono).

## Empurrão na hora em que inclina (m/s) e o que continua puxando (m/s²).
@export var kick: float = 0.55
@export var strength: float = 0.25


func needs_side() -> bool:
	return true


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.has_group(player) and state.own_targets(int(state.players[player]["side"])).size() >= 2


func why_not(state: MatchState, player: int, _victim: int = -1) -> String:
	return "Precisa de 2 bolas suas na mesa" if state.has_group(player) else "Só depois de alguém ficar com as lisas ou as listradas"


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	params.tilt = SimTable.side_dir(int((mod["data"] as Dictionary).get("side", 0))) * strength
	var ids: Array[int] = state.own_targets()
	var struck: Array[int] = [-1]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, _events: Array[Dictionary]) -> void:
		if struck[0] >= 0 or PhysicsStep.is_cue(a.id) == PhysicsStep.is_cue(b.id):
			return
		struck[0] = b.id if PhysicsStep.is_cue(a.id) else a.id
		for o: SimBall in balls:
			if not o.pocketed and o.id in ids and o.id != struck[0]:
				ShotParams.push(o, params.tilt.normalized() * kick))
	params.forces.append(func(b: SimBall, dt: float) -> void:
		if struck[0] >= 0 and b.id != struck[0] and b.id in ids:
			ShotParams.push(b, params.tilt * dt))


func saves_eight() -> bool:
	return true


## O lado em que as bolas de quem joga ficam mais perto das caçapas.
func pick_side(state: MatchState, player: int) -> int:
	var best: int = 0
	var best_d: float = INF
	for side: int in 4:
		var sum: float = 0.0
		for id: int in state.own_targets(int(state.players[player]["side"])):
			var p: Vector2 = state.ball(id).pos + SimTable.side_dir(side) * 0.35
			p = p.clamp(-Vector2(SimConstants.HALF_L, SimConstants.HALF_W), Vector2(SimConstants.HALF_L, SimConstants.HALF_W))
			sum += p.distance_to(SimTable.pockets()[SimTable.nearest_pocket(p)])
		if sum < best_d:
			best_d = sum
			best = side
	return best


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.7
