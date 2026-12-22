class_name BlockedPocketEffect
extends CardEffect
## Fecha a caçapa mais útil para quem foi afetado: a que está mais perto de uma
## bola que ele pode jogar. É escolhida no começo da vez dele.


func on_turn_start(state: MatchState, mod: Dictionary) -> void:
	if (mod["data"] as Dictionary).get("shot", -1) == state.shot_count:
		return
	var best: int = 0
	var best_d: float = INF
	var pockets: Array[Vector2] = SimTable.pockets()
	for id: int in state.legal_targets():
		for i: int in pockets.size():
			var d: float = state.ball(id).pos.distance_to(pockets[i])
			if d < best_d:
				best_d = d
				best = i
	mod["data"] = {"pocket": best, "shot": state.shot_count}


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	var pocket: int = int((mod["data"] as Dictionary).get("pocket", -1))
	if pocket >= 0 and not params.is_blocked(pocket):
		params.blocked_pockets.append(pocket)
