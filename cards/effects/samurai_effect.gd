class_name SamuraiEffect
extends CardEffect
## Poder Corte do Samurai: a primeira bola sua que a branca tocar cai direto. A 8 não.


func can_play(state: MatchState, _player: int, _victim: int = -1) -> bool:
	return not 8 in state.legal_targets()


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var ids: Array[int] = state.legal_targets()
	var done: Array[bool] = [false]
	params.on_collision.append(func(_balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or not PhysicsStep.is_cue(a.id) and not PhysicsStep.is_cue(b.id):
			return
		var ball: SimBall = b if PhysicsStep.is_cue(a.id) else a
		if ball.id == 8 or not ball.id in ids:
			return
		done[0] = true
		var pocket: int = MagnetEffect.nearest(ball.pos)
		events.append({"type": "slash", "x": ball.pos.x, "y": ball.pos.y})
		ball.stop()
		ball.pocketed = true
		ball.pos = SimTable.pockets()[pocket]
		events.append({"type": "pocket", "ball": ball.id, "pocket": pocket}))
