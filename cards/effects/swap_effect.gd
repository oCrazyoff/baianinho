class_name SwapEffect
extends CardEffect
## Troca duas bolas de lugar.


func needs_balls() -> int:
	return 2


func changes_table() -> bool:
	return true


func can_play(state: MatchState, _player: int, _victim: int = -1) -> bool:
	var count: int = 0
	for b: SimBall in state.balls:
		count += 0 if b.pocketed or b.id in [0, 8] else 1
	return count >= 2


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Precisa de 2 bolas na mesa, sem contar a 8"


func on_balls(state: MatchState, balls: Array[int]) -> void:
	var a: SimBall = state.ball(balls[0])
	var b: SimBall = state.ball(balls[1])
	var p: Vector2 = a.pos
	a.pos = b.pos
	b.pos = p


## A sua bola mais longe de uma caçapa pela do inimigo mais perto.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var mine: Array[int] = state.legal_targets(int(state.players[player]["side"]))
	var far: int = -1
	var near: int = -1
	var far_d: float = -1.0
	var near_d: float = INF
	for b: SimBall in state.balls:
		if b.pocketed or b.id in [0, 8]:
			continue
		var d: float = b.pos.distance_to(SimTable.pockets()[MagnetEffect.nearest(b.pos)])
		if b.id in mine and d > far_d:
			far = b.id
			far_d = d
	for b: SimBall in state.balls:
		if b.pocketed or b.id in [0, 8, far]:
			continue
		var d: float = b.pos.distance_to(SimTable.pockets()[MagnetEffect.nearest(b.pos)])
		if d < near_d:
			near = b.id
			near_d = d
	var out: Array[int] = []
	if far > 0 and near > 0:
		out.assign([far, near])
	return out


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.5
