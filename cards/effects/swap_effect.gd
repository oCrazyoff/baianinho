class_name SwapEffect
extends CardEffect
## Troca uma bola de quem joga de lugar com uma do inimigo.


func needs_balls() -> int:
	return 2


func changes_table() -> bool:
	return true


func ball_ok(state: MatchState, player: int, id: int) -> bool:
	return state.has_group(player) and not id in state.ownerless


## Uma de cada lado.
func pair_ok(_state: MatchState, _player: int, a: int, b: int) -> bool:
	return MatchState.group_of(a) != MatchState.group_of(b)


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.has_group(player) and state.side_groups.all(func(g: int) -> bool: return state.remaining_in_group(g) > 0)


func why_not(state: MatchState, player: int, _victim: int = -1) -> String:
	return "Precisa de uma bola sua e uma do inimigo na mesa" if state.has_group(player) else "Só depois de alguém ficar com as lisas ou as listradas"


func on_balls(state: MatchState, balls: Array[int]) -> void:
	var a: SimBall = state.ball(balls[0])
	var b: SimBall = state.ball(balls[1])
	var p: Vector2 = a.pos
	a.pos = b.pos
	b.pos = p


## A sua mais longe de uma caçapa pela do inimigo mais perto.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var side: int = int(state.players[player]["side"])
	var gap := func(id: int) -> float:
		var p: Vector2 = state.ball(id).pos
		return p.distance_to(SimTable.pockets()[SimTable.nearest_pocket(p)])
	var mine: Array[int] = state.own_targets(side)
	var theirs: Array[int] = state.own_targets(1 - side)
	if mine.is_empty() or theirs.is_empty():
		return []
	mine.sort_custom(func(a: int, b: int) -> bool: return gap.call(a) > gap.call(b))
	theirs.sort_custom(func(a: int, b: int) -> bool: return gap.call(a) < gap.call(b))
	return [mine[0], theirs[0]]


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
