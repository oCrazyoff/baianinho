class_name GiantPocketEffect
extends CardEffect
## Uma caçapa vira uma boca enorme que é de quem jogou, por algumas tacadas dele (pedido do dono): só as bolas
## dele entram, também na vez dos outros. A branca, a 8 antes da hora, as sem dono e as do inimigo batem como na
## tabela. As outras caçapas seguem normais para todos.

@export var scale: float = 3.0
@export var reach: float = 0.6
@export var pull: float = 1.0


func needs_pocket() -> bool:
	return true


## Vale na tacada de todos: a boca tem dono, não vez.
func always_on() -> bool:
	return true


func modify_params(params: ShotParams, state: MatchState, mod: Dictionary) -> void:
	var pocket: int = int((mod["data"] as Dictionary).get("pocket", -1))
	if pocket < 0 or GoldenShot.shooting(state):
		return
	var owner: int = int(mod["player"])
	var side: int = int(state.players[owner]["side"])
	var mine: Array[int] = state.own_targets(side)
	params.pocket_scale[pocket] = scale
	params.pocket_owner[pocket] = owner
	if owner == state.turn_index:
		params.suck(mine.duplicate(), SimTable.pockets()[pocket], reach, pull, 0.0)
		if 8 in state.legal_targets(side):
			mine.append(8)
	params.pocket_only[pocket] = mine


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
