class_name DoubleEffect
extends CardEffect
## Encaçapou uma bola sua: outra sua, a que está mais perto de uma caçapa, vai junto. Uma vez por tacada.


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.has_group(player) and state.own_targets(int(state.players[player]["side"])).size() >= 2


func why_not(state: MatchState, player: int, _victim: int = -1) -> String:
	return "Precisa de 2 bolas suas na mesa" if state.has_group(player) else "Só depois de alguém ficar com as lisas ou as listradas"


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var ids: Array[int] = state.own_targets()
	var done: Array[bool] = [false]
	var table: Array[Array] = [[]] # as bolas, que só se conhecem quando a tacada sai
	params.on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void: table[0] = balls)
	params.on_pocket.append(func(ball: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or not ball.id in ids:
			return
		done[0] = true
		var next: SimBall = null
		var best: float = INF
		for b: SimBall in table[0]:
			if b.pocketed or not b.id in ids:
				continue
			var d: float = b.pos.distance_squared_to(SimTable.pockets()[params.nearest_pocket(b.pos, b.id)])
			if d < best:
				best = d
				next = b
		if next == null:
			return
		var pocket: int = params.nearest_pocket(next.pos, next.id)
		events.append({"type": "twin", "ball": next.id, "pocket": pocket, "x": next.pos.x, "y": next.pos.y})
		next.stop()
		next.pocketed = true
		next.pos = SimTable.pockets()[pocket]
		events.append({"type": "pocket", "ball": next.id, "pocket": pocket}))


func bot_value(state: MatchState, _player: int) -> float:
	return 0.0 if state.is_break else 0.8
