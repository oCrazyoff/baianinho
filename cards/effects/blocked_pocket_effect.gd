class_name BlockedPocketEffect
extends CardEffect
## Fecha uma caçapa para quem foi afetado. Quem joga a carta escolhe qual (fica em
## data["pocket"]). Sem escolha (bots e a mania "Dono da Mesa"), fecha a mais útil:
## a que está mais perto de uma bola que o afetado pode jogar.


func needs_pocket() -> bool:
	return true


func on_turn_start(state: MatchState, mod: Dictionary) -> void:
	var data: Dictionary = mod["data"]
	if data.get("chosen", false) or data.get("shot", -1) == state.shot_count:
		return
	mod["data"] = {"pocket": best_pocket(state, state.current_side()), "shot": state.shot_count}


static func best_pocket(state: MatchState, side: int) -> int:
	var best: int = 0
	var best_d: float = INF
	var pockets: Array[Vector2] = SimTable.pockets()
	for id: int in state.legal_targets(side):
		for i: int in pockets.size():
			var d: float = state.ball(id).pos.distance_to(pockets[i])
			if d < best_d:
				best_d = d
				best = i
	return best


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	var pocket: int = int((mod["data"] as Dictionary).get("pocket", -1))
	if pocket >= 0 and not params.is_blocked(pocket):
		params.blocked_pockets.append(pocket)
