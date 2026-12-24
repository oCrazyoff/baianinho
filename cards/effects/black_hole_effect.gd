class_name BlackHoleEffect
extends CardEffect
## Uma sétima caçapa no meio da mesa, que puxa as bolas de quem joga (e as sem dono). A branca, a 8 e
## as do inimigo não vão: puxar todas ajudava os dois lados igual, e a carta não valia o preço.

@export var reach: float = 0.8
@export var pull: float = 1.5
@export var kick: float = 0.45


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return not state.own_targets(int(state.players[player]["side"])).is_empty()


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.hole = Vector2.ZERO
	params.suck(state.own_targets(), Vector2.ZERO, reach, pull, kick)


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
