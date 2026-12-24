class_name WhirlpoolEffect
extends CardEffect
## Poder Redemoinho: na hora, cada bola de quem usou rola até a boca de uma caçapa e para ali, pronta para cair. Quando
## só falta a 8, vai ela.

## Distância da borda da caçapa, em raios da bola.
const LIP: float = 1.1


func changes_table() -> bool:
	return true


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.has_group(player)


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só depois de alguém ficar com as lisas ou as listradas"


## Uma bola por caçapa enquanto der, sempre a dupla mais perto; as que sobram dividem a boca.
func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var left: Array[int] = state.own_targets(int(state.players[player]["side"]))
	if left.is_empty():
		left.append(8)
	var used: Dictionary = {}
	var params: ShotParams = CardSystem.shot_params(state)
	while not left.is_empty():
		var best: float = INF
		var who: int = -1
		var where: Vector2
		var pocket: int = -1
		for id: int in left:
			for i: int in SimTable.pockets().size():
				if params.is_blocked(i, id):
					continue
				var d: float = state.ball(id).pos.distance_to(SimTable.pockets()[i]) + 3.0 * int(used.get(i, 0))
				if d >= best:
					continue
				var at: Vector2 = _mouth_spot(state, i, id)
				if at.is_finite():
					best = d
					who = id
					where = at
					pocket = i
		if who < 0:
			return
		state.ball(who).pos = where
		used[pocket] = int(used.get(pocket, 0)) + 1
		left.erase(who)


## Lugar livre na boca da caçapa, o mais perto possível do buraco (INF = não cabe mais ninguém).
static func _mouth_spot(state: MatchState, pocket: int, id: int) -> Vector2:
	var hole: Vector2 = SimTable.pockets()[pocket]
	var inward: Vector2 = Vector2(0.0, -signf(hole.y)) if pocket % 3 == 1 else Vector2(-signf(hole.x), -signf(hole.y)).normalized()
	for ring: int in 4:
		for turn: float in [0.0, 0.5, -0.5, 0.9, -0.9]:
			var r: float = SimTable.pocket_capture(pocket) + SimConstants.BALL_RADIUS * (LIP + 2.1 * ring)
			var p: Vector2 = hole + inward.rotated(turn) * r
			if absf(p.x) <= SimConstants.HALF_L - SimConstants.BALL_RADIUS and absf(p.y) <= SimConstants.HALF_W - SimConstants.BALL_RADIUS \
					and state.balls.all(func(b: SimBall) -> bool: return b.pocketed or b.id == id or b.pos.distance_to(p) > SimConstants.BALL_RADIUS * 2.02):
				return p
	return Vector2.INF
