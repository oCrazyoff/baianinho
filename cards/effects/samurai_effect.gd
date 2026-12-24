class_name SamuraiEffect
extends CardEffect
## Poder Corte do Samurai: em cada tacada, a primeira bola sua que a branca tocar cai direto. Na tela ela sobe e a
## espada rebate para a caçapa (`TableView.slice`); na física, já caiu. Com bola sua na mesa, a 8 não.
## Quando só falta a 8, vale nela (pedido do dono), se a branca bater nela antes de uma do inimigo. Aí a branca
## para no lugar: cair junto faria perder uma partida que o corte já ganhou.


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	var ids: Array[int] = state.legal_targets()
	var last: bool = 8 in ids
	var done: Array[bool] = [false]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or PhysicsStep.is_cue(a.id) == PhysicsStep.is_cue(b.id):
			return
		var ball: SimBall = b if PhysicsStep.is_cue(a.id) else a
		if ball.id in state.ownerless:
			return # tocar uma sem dono não é falta, e ela não é de ninguém: o corte continua esperando
		if not ball.id in ids:
			done[0] = last # bateu antes na do inimigo: é falta, e derrubar a 8 agora faria perder
			return
		var cue: SimBall = PhysicsStep.find_ball(balls, 0)
		if ball.id == 8 and cue.pocketed:
			return
		done[0] = true
		var pocket: int = params.nearest_pocket(ball.pos, ball.id)
		events.append({"type": "slash", "ball": ball.id, "pocket": pocket, "x": ball.pos.x, "y": ball.pos.y})
		ball.stop()
		ball.pocketed = true
		ball.pos = SimTable.pockets()[pocket]
		if ball.id == 8:
			cue.stop()
		events.append({"type": "pocket", "ball": ball.id, "pocket": pocket}))
