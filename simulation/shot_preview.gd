class_name ShotPreview
extends RefCounted
## Traçado da tacada (cartas de mira). Usa a mesma física da partida, então
## mostra a verdade, inclusive com outras cartas ativas. Código puro.
##
## Depois de bater, a bola ainda escorrega e faz uma curva pequena até rolar. O desenho troca essa curva
## por uma reta (pedido do dono), de uma batida até a outra: onde ela bate, cai e para continua exato.
##
## A conta pode ser feita aos poucos (`advance` com um limite de tempo por
## quadro), para a mira não engasgar no celular. `trace` faz tudo de uma vez.

const C = preload("res://simulation/constants.gd")
const SHORT_LENGTH: float = 0.5 # tracejado curto (amuleto), em metros
const TARGET_LENGTH: float = 0.8 # quanto mostrar do caminho da bola atingida
const MAX_TICKS: int = 300
const TICKS_AFTER_HIT: int = 100
const WHOLE: int = 3 # nível da Mão de Mestre: a tacada até tudo parar
const KINK: float = 0.08 # mudou mais que isto (m/s) em um tick: foi batida, não atrito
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
var _tilted: bool = false # Mesa Torta: a física desliga a inclinação quando cai a primeira bola
var _speeds: Dictionary = {} # id -> velocidade no tick anterior
var _corners: Dictionary = {} # id -> índices do caminho em que ela bateu em algo
var _last_tick: int = MAX_TICKS
var _hit_tick: int = 0


## `level`: 1 = só o comecinho do caminho da branca, 2 = até logo depois da primeira batida,
## WHOLE = o caminho da branca e das bolas até tudo parar.
func _init(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> void:
	_level = level
	var shot: Dictionary = CardSystem.resolve_intent(state, angle, power, spin, elevation)
	_params = CardSystem.shot_params(state)
	_tilted = _params.tilt != Vector2.ZERO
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
	for b: SimBall in _balls:
		_speeds[b.id] = b.vel
	var moving: bool = PhysicsStep.tick(_balls, _events, _params)
	var kinks: Array[int] = []
	for b: SimBall in _balls:
		if b.vel.distance_to(_speeds.get(b.id, b.vel)) > KINK:
			kinks.append(b.id)
	if _level == WHOLE:
		_record(seen, moving, kinks)
		return moving
	if not _cue.pocketed:
		_length += cue_path[-1].distance_to(_cue.pos)
		cue_path.append(_cue.pos)
		cue_heights.append(_cue.z)
		if 0 in kinks:
			_mark(0, cue_path.size() - 1)
	if _target != null and not _target.pocketed:
		_target_length += target_path[-1].distance_to(_target.pos)
		target_path.append(_target.pos)
		if _target.id in kinks:
			_mark(_target.id, target_path.size() - 1)
	if _target == null:
		for i: int in range(seen, _events.size()):
			var e: Dictionary = _events[i]
			if e["type"] == "collision" and 0 in [int(e["a"]), int(e["b"])]:
				_target = PhysicsStep.find_ball(_balls, int(e["b"]) if int(e["a"]) == 0 else int(e["a"]))
				target_path.append(_target.pos)
				hit = _cue.pos
				_mark(0, cue_path.size() - 1)
				_last_tick = mini(MAX_TICKS, _tick + TICKS_AFTER_HIT)
				break
	if _level < 2 and (_length >= SHORT_LENGTH or _target != null):
		return false
	return moving and _target_length < TARGET_LENGTH


## Guarda o que andou neste tick (nível WHOLE). `seen`: o primeiro evento novo.
func _record(seen: int, moving: bool, kinks: Array[int]) -> void:
	var corners: Array[int] = kinks # mudaram de rumo agora: o ponto exato entra no caminho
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
		if b.id in corners:
			_mark(b.id, path.size() - 1)


func _mark(id: int, index: int) -> void:
	if not _corners.has(id):
		_corners[id] = [] as Array[int]
	_corners[id].append(index)


## O caminho em retas, de uma batida até a outra. O que uma carta entorta de propósito (Mesa Torta, Ímã,
## Buraco Negro) continua curvo.
func _straight(id: int, path: PackedVector2Array) -> PackedVector2Array:
	if not _params.forces.is_empty() and (_tilted or not PhysicsStep.is_cue(id)):
		return path
	var out := path.duplicate()
	var stops: Array[int] = []
	stops.assign(_corners.get(id, []))
	stops.append(path.size() - 1)
	var from: int = 0
	for to: int in stops:
		var total: float = 0.0
		for i: int in range(from + 1, to + 1):
			total += path[i - 1].distance_to(path[i])
		var walked: float = 0.0
		for i: int in range(from + 1, to):
			walked += path[i - 1].distance_to(path[i])
			out[i] = path[from].lerp(path[to], walked / total if total > 0.0 else 0.0)
		from = maxi(from, to)
	return out


## As bolas que interessam no nível WHOLE: as que a branca toca e as que caem.
func _ball_paths() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in paths:
		if id != 0 and (id in touched or pocketed.has(id) or PhysicsStep.is_cue(id)) and (paths[id] as PackedVector2Array).size() > 1:
			out.append({"id": id, "path": _straight(id, paths[id]), "pocketed": pocketed.has(id)})
	return out


## O que desenhar: {"cue", "cue_z", "target", "hit"} e, no nível WHOLE, também
## {"whole": true, "balls": [{"id", "path", "pocketed"}], "bounces", "cue_pocketed"}.
func result() -> Dictionary:
	var cue: PackedVector2Array = _straight(0, cue_path)
	if _level == WHOLE:
		return {"cue": cue, "cue_z": cue_heights, "target": PackedVector2Array(), "hit": hit, "whole": true,
			"balls": _ball_paths(), "bounces": bounces, "cue_pocketed": pocketed.has(0)}
	if _level < 2:
		return {"cue": cue, "cue_z": cue_heights, "target": PackedVector2Array(), "hit": null}
	return {"cue": cue, "cue_z": cue_heights, "target": _straight(_target.id, target_path) if _target != null else target_path, "hit": hit}


static func trace(state: MatchState, angle: float, power: float, spin: Vector2, level: int, elevation: float = 0.0) -> Dictionary:
	var preview := ShotPreview.new(state, angle, power, spin, level, elevation)
	preview.advance()
	return preview.result()
