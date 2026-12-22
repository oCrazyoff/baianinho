class_name ShotPreview
extends RefCounted
## Traçado da tacada (cartas de mira). Usa a mesma física da partida, então
## mostra a verdade, inclusive com outras cartas ativas. Código puro.

const C = preload("res://simulation/constants.gd")
const SHORT_LENGTH: float = 0.5 # tracejado curto (amuleto), em metros
const MAX_TICKS: int = 300
const TICKS_AFTER_HIT: int = 100


## `level`: 1 = só o comecinho do caminho da branca, 2 = tacada completa.
## Devolve {"cue": caminho da branca, "target": caminho da bola atingida,
## "hit": posição da branca na batida ou null}.
static func trace(state: MatchState, angle: float, power: float, spin: Vector2, level: int) -> Dictionary:
	var out := {"cue": PackedVector2Array(), "target": PackedVector2Array(), "hit": null}
	var shot: Dictionary = CardSystem.resolve_intent(state, angle, power, spin)
	var params: ShotParams = CardSystem.shot_params(state)
	var balls: Array[SimBall] = []
	for b: SimBall in state.balls:
		if not b.pocketed:
			balls.append(b.copy())
	PhysicsStep.strike(balls, shot["angle"], shot["power"], shot["spin"])
	var cue: SimBall = PhysicsStep.find_ball(balls, 0)
	var target: SimBall = null
	var events: Array[Dictionary] = []
	var cue_path := PackedVector2Array([cue.pos])
	var target_path := PackedVector2Array()
	var length: float = 0.0
	var last_tick: int = MAX_TICKS
	var t: int = 0
	while t < last_tick:
		t += 1
		var seen: int = events.size()
		var moving: bool = PhysicsStep.tick(balls, events, params)
		if not cue.pocketed:
			length += cue_path[-1].distance_to(cue.pos)
			cue_path.append(cue.pos)
		if target != null and not target.pocketed:
			target_path.append(target.pos)
		if target == null:
			for i: int in range(seen, events.size()):
				var e: Dictionary = events[i]
				if e["type"] == "collision" and 0 in [int(e["a"]), int(e["b"])]:
					target = PhysicsStep.find_ball(balls, int(e["b"]) if int(e["a"]) == 0 else int(e["a"]))
					target_path.append(state.ball(target.id).pos)
					out["hit"] = cue.pos
					last_tick = mini(MAX_TICKS, t + TICKS_AFTER_HIT)
					break
		if not moving or (level < 2 and (length >= SHORT_LENGTH or target != null)):
			break
	out["cue"] = cue_path
	if level >= 2:
		out["target"] = target_path
	else:
		out["hit"] = null
	return out
