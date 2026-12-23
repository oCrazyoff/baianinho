class_name ShotPreview
extends RefCounted
## Traçado da tacada (cartas de mira). Usa a mesma física da partida, então
## mostra a verdade, inclusive com outras cartas ativas. Código puro.
##
## A conta pode ser feita aos poucos (`advance` com um limite de tempo por
## quadro), para a mira não engasgar no celular. `trace` faz tudo de uma vez.

const SHORT_LENGTH: float = 0.5 # tracejado curto (amuleto), em metros
const TARGET_LENGTH: float = 0.8 # quanto mostrar do caminho da bola atingida
const MAX_TICKS: int = 300
const TICKS_AFTER_HIT: int = 100

## Caminho da branca, caminho da bola atingida e onde a branca bate (ou null).
var cue_path := PackedVector2Array()
## Altura da branca em cada ponto do caminho (pulo).
var cue_heights := PackedFloat32Array()
var target_path := PackedVector2Array()
var hit: Variant = null

var _level: int
var _params: ShotParams
var _balls: Array[SimBall] = []
var _cue: SimBall
var _target: SimBall
var _events: Array[Dictionary] = []
var _length: float = 0.0
var _target_length: float = 0.0
var _tick: int = 0
var _last_tick: int = MAX_TICKS


## `level`: 1 = só o comecinho do caminho da branca, 2 = tacada completa.
func _init(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> void:
	_level = level
	var shot: Dictionary = CardSystem.resolve_intent(state, angle, power, spin, elevation)
	_params = CardSystem.shot_params(state)
	for b: SimBall in state.balls:
		if not b.pocketed:
			_balls.append(b.copy())
	PhysicsStep.strike(_balls, shot["angle"], shot["power"], shot["spin"], float(shot.get("elevation", 0.0)))
	_cue = PhysicsStep.find_ball(_balls, 0)
	cue_path.append(_cue.pos)
	cue_heights.append(0.0)


## Continua a conta por até `budget_usec` (0 = sem limite). Devolve true quando acabou.
func advance(budget_usec: int = 0) -> bool:
	var limit: int = Time.get_ticks_usec() + budget_usec
	while _step():
		if budget_usec > 0 and Time.get_ticks_usec() >= limit:
			return false
	return true


## Um tick da tacada. Devolve false quando não há mais o que mostrar.
func _step() -> bool:
	if _tick >= _last_tick:
		return false
	_tick += 1
	var seen: int = _events.size()
	var moving: bool = PhysicsStep.tick(_balls, _events, _params)
	if not _cue.pocketed:
		_length += cue_path[-1].distance_to(_cue.pos)
		cue_path.append(_cue.pos)
		cue_heights.append(_cue.z)
	if _target != null and not _target.pocketed:
		_target_length += target_path[-1].distance_to(_target.pos)
		target_path.append(_target.pos)
	if _target == null:
		for i: int in range(seen, _events.size()):
			var e: Dictionary = _events[i]
			if e["type"] == "collision" and 0 in [int(e["a"]), int(e["b"])]:
				_target = PhysicsStep.find_ball(_balls, int(e["b"]) if int(e["a"]) == 0 else int(e["a"]))
				target_path.append(_target.pos)
				hit = _cue.pos
				_last_tick = mini(MAX_TICKS, _tick + TICKS_AFTER_HIT)
				break
	if _level < 2 and (_length >= SHORT_LENGTH or _target != null):
		return false
	return moving and _target_length < TARGET_LENGTH


## O que desenhar: {"cue", "target", "hit"}.
func result() -> Dictionary:
	if _level < 2:
		return {"cue": cue_path, "cue_z": cue_heights, "target": PackedVector2Array(), "hit": null}
	return {"cue": cue_path, "cue_z": cue_heights, "target": target_path, "hit": hit}


static func trace(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> Dictionary:
	var preview := ShotPreview.new(state, angle, power, spin, level, elevation)
	preview.advance()
	return preview.result()
