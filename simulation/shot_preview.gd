class_name ShotPreview
extends RefCounted
## Traçado da tacada (cartas de mira). Usa a mesma física da partida, então
## mostra a verdade, inclusive com outras cartas ativas. Código puro.
##
## A conta pode ser feita aos poucos (`advance` com um limite de tempo por
## quadro), para a mira não engasgar no celular. `trace` faz tudo de uma vez.

const C = preload("res://simulation/constants.gd")
const SHORT_LENGTH: float = 0.5 # tracejado curto (amuleto), em metros
const TARGET_LENGTH: float = 0.8 # quanto mostrar do caminho da bola atingida
const MAX_TICKS: int = 300
const TICKS_AFTER_HIT: int = 100
const WHOLE: int = 3 # nível da Mão de Mestre: a tacada até tudo parar
const POINT_STEP: float = 0.012 # distância entre os pontos guardados no nível WHOLE

## Caminho da branca, caminho da bola atingida e onde a branca bate (ou null).
var cue_path := PackedVector2Array()
## Altura da branca em cada ponto do caminho (pulo).
var cue_heights := PackedFloat32Array()
var target_path := PackedVector2Array()
var hit: Variant = null
## Só no nível WHOLE: id -> caminho de cada bola que andou, id -> caçapa de quem caiu, ids em
## que a branca bateu (na ordem) e onde ela bateu em tabela.
var paths: Dictionary = {}
var pocketed: Dictionary = {}
var touched: Array[int] = []
var bounces := PackedVector2Array()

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
var _hit_tick: int = 0


## `level`: 1 = só o comecinho do caminho da branca, 2 = até logo depois da primeira batida,
## WHOLE = o caminho da branca e das bolas até tudo parar.
func _init(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> void:
	_level = level
	var shot: Dictionary = CardSystem.resolve_intent(state, angle, power, spin, elevation)
	_params = CardSystem.shot_params(state)
	for b: SimBall in state.balls:
		if not b.pocketed:
			_balls.append(b.copy())
	PhysicsStep.strike(_balls, shot["angle"], shot["power"], shot["spin"], float(shot.get("elevation", 0.0)))
	_cue = PhysicsStep.find_ball(_balls, 0)
	if level == WHOLE:
		_last_tick = C.MAX_SIM_TICKS
		for b: SimBall in _balls:
			paths[b.id] = PackedVector2Array([b.pos])
	cue_path.append(_cue.pos)
	cue_heights.append(0.0)


## Continua a conta por até `budget_usec` (0 = sem limite). Devolve true quando acabou.
func advance(budget_usec: int = 0) -> bool:
	var limit: int = Time.get_ticks_usec() + budget_usec
	while _step():
		if budget_usec > 0 and Time.get_ticks_usec() >= limit:
			return false
	return true


## Já dá para mostrar um bom pedaço? Com a mira andando, é o que aparece antes de recomeçar.
func has_enough() -> bool:
	return _tick >= (MAX_TICKS if hit == null else _hit_tick + TICKS_AFTER_HIT)


## Um tick da tacada. Devolve false quando não há mais o que mostrar.
func _step() -> bool:
	if _tick >= _last_tick:
		return false
	_tick += 1
	var seen: int = _events.size()
	var moving: bool = PhysicsStep.tick(_balls, _events, _params)
	if _level == WHOLE:
		_record(seen, moving)
		return moving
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


## Guarda o que andou neste tick (nível WHOLE). `seen`: o primeiro evento novo.
func _record(seen: int, moving: bool) -> void:
	var corners: Array[int] = [] # mudaram de rumo agora: o ponto exato entra no caminho
	for i: int in range(seen, _events.size()):
		var e: Dictionary = _events[i]
		match e["type"]:
			"collision":
				corners.append_array([int(e["a"]), int(e["b"])])
				if 0 in [int(e["a"]), int(e["b"])]:
					var other: int = int(e["b"]) if int(e["a"]) == 0 else int(e["a"])
					if not other in touched:
						touched.append(other)
					if hit == null:
						hit = _cue.pos
						_hit_tick = _tick
			"cushion":
				corners.append(int(e["ball"]))
				if int(e["ball"]) == 0:
					bounces.append(_cue.pos)
			"pocket":
				corners.append(int(e["ball"]))
				pocketed[int(e["ball"])] = int(e["pocket"])
	for b: SimBall in _balls:
		if b.pocketed and not b.id in corners:
			continue
		if not paths.has(b.id):
			paths[b.id] = PackedVector2Array() # branca extra, que nasce na tacada
		var path: PackedVector2Array = paths[b.id]
		var far: bool = path.is_empty() or path[-1].distance_to(b.pos) >= POINT_STEP
		if far or ((b.id in corners or not moving) and path[-1] != b.pos):
			path.append(b.pos)
			paths[b.id] = path
			if b.id == 0:
				cue_path.append(b.pos)
				cue_heights.append(b.z)


## As bolas que interessam no nível WHOLE: as que a branca toca e as que caem.
func _ball_paths() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in paths:
		if id != 0 and (id in touched or pocketed.has(id) or PhysicsStep.is_cue(id)) and (paths[id] as PackedVector2Array).size() > 1:
			out.append({"id": id, "path": paths[id], "pocketed": pocketed.has(id)})
	return out


## O que desenhar: {"cue", "cue_z", "target", "hit"} e, no nível WHOLE, também
## {"whole": true, "balls": [{"id", "path", "pocketed"}], "bounces", "cue_pocketed"}.
func result() -> Dictionary:
	if _level == WHOLE:
		return {"cue": cue_path, "cue_z": cue_heights, "target": PackedVector2Array(), "hit": hit, "whole": true,
			"balls": _ball_paths(), "bounces": bounces, "cue_pocketed": pocketed.has(0)}
	if _level < 2:
		return {"cue": cue_path, "cue_z": cue_heights, "target": PackedVector2Array(), "hit": null}
	return {"cue": cue_path, "cue_z": cue_heights, "target": target_path, "hit": hit}


static func trace(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> Dictionary:
	var preview := ShotPreview.new(state, angle, power, spin, level, elevation)
	preview.advance()
	return preview.result()
