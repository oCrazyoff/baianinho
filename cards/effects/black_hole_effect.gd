class_name BlackHoleEffect
extends CardEffect
## Um buraco no meio da mesa que, na vez do inimigo, puxa só as bolas dele para longe das caçapas. Não engole ninguém.
## A branca, a 8, as sem dono e as de quem jogou não são puxadas.

## Quanto puxa uma bola que está rolando (m/s²).
@export var pull: float = 3.0
## Perto do centro ele para de puxar, senão elas ficavam girando ali.
const CALM: float = 0.1


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return state.has_group(player) and not state.own_targets(1 - int(state.players[player]["side"])).is_empty()


func why_not(state: MatchState, player: int, _victim: int = -1) -> String:
	return "Ao inimigo só falta a 8, e o buraco não puxa ela" if state.has_group(player) else "Só depois de alguém ficar com as lisas ou as listradas"


func modify_params(params: ShotParams, state: MatchState, _mod: Dictionary) -> void:
	params.hole = Vector2.ZERO
	var ids: Array[int] = state.own_targets()
	params.forces.append(func(b: SimBall, dt: float) -> void:
		var d: float = b.pos.length()
		if d > CALM and b.id in ids:
			ShotParams.push(b, -b.pos / d * pull * dt))


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.4


func bot_error_scale() -> float:
	return 1.2
