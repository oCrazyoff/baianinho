class_name ExplosiveEffect
extends CardEffect
## Arma uma bola do inimigo: se a branca dele tocar nela nas próximas vezes, ela explode e a vez dele acaba.

@export var radius: float = 0.34
## Velocidade que uma bola colada na explosão ganha (m/s).
@export var strength: float = 2.0


func needs_balls() -> int:
	return 1


## Com as bolas rolando, a escolhida podia cair antes de valer.
func changes_table() -> bool:
	return true


## Só uma bola numerada do outro lado, já com os grupos definidos.
func ball_ok(state: MatchState, player: int, id: int) -> bool:
	return id in _theirs(state, player)


static func _theirs(state: MatchState, player: int) -> Array[int]:
	var side: int = 1 - int(state.players[player]["side"])
	return [] as Array[int] if state.side_groups[side] == MatchState.Group.NONE else state.own_targets(side)


## Com uma bola só, ele não teria como fugir dela.
func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return _theirs(state, player).size() >= 2


func why_not(state: MatchState, _player: int, _victim: int = -1) -> String:
	return "Só depois de alguém ficar com as lisas ou as listradas" if MatchState.Group.NONE in state.side_groups else "Precisa de 2 bolas do inimigo na mesa"


func modify_params(params: ShotParams, _state: MatchState, mod: Dictionary) -> void:
	var id: int = int((mod["data"] as Dictionary).get("ball0", -1))
	params.armed.append(id)
	var done: Array[bool] = [false]
	params.on_collision.append(func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void:
		if done[0] or not (a.id == 0 and b.id == id or b.id == 0 and a.id == id):
			return
		done[0] = true
		explode(balls, a.pos if a.id == id else b.pos, events, radius, strength))


func modify_result(result: Dictionary, _state: MatchState, mod: Dictionary) -> void:
	if int((mod["data"] as Dictionary).get("ball0", -1)) in result["touched"]:
		result["continue_turn"] = false
		result["exploded"] = true
		mod["data"]["turns"] = 1 # explodiu: não está mais armada
		result["message"] = "BUM! Tocou na bola armada e perdeu a vez."


## Empurra as bolas em volta de `center`, menos a branca.
static func explode(balls: Array[SimBall], center: Vector2, events: Array[Dictionary], p_radius: float, p_strength: float) -> void:
	for ball: SimBall in balls:
		if ball.pocketed or ball.id == 0:
			continue
		var delta: Vector2 = ball.pos - center
		var dist: float = delta.length()
		if dist > p_radius or dist < 0.0001:
			continue
		ball.vel += delta / dist * p_strength * (1.0 - dist / p_radius)
	events.append({"type": "explosion", "x": center.x, "y": center.y, "speed": p_strength})


## A bola dele mais perto de uma caçapa: a mais fácil.
func pick_balls(state: MatchState, player: int) -> Array[int]:
	var out: Array[int] = []
	var best: float = INF
	for id: int in _theirs(state, player):
		var p: Vector2 = state.ball(id).pos
		var d: float = p.distance_to(SimTable.pockets()[SimTable.nearest_pocket(p)])
		if d < best:
			best = d
			out = [id]
	return out


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.9
