class_name ShotParams
extends RefCounted
## Ajustes de uma tacada, preenchidos pelas cartas antes da física rodar.
## Sem cartas, os valores padrão dão a física normal da mesa.

## Multiplica o atrito do pano (0.3 = mesa de gelo).
var friction_scale: float = 1.0
## Multiplica o alcance das caçapas (1.6 = caçapas gulosas).
var capture_scale: float = 1.0
## Índices das caçapas fechadas: a bola bate como se fosse tabela.
var blocked_pockets: Array[int] = []
## Ganchos chamados a cada batida entre bolas:
## func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void
var on_collision: Array[Callable] = []
## Ganchos de cada bola que cai (a branca também; as da Chuva de Brancas, não): func(ball: SimBall) -> void
var on_pocket: Array[Callable] = []
## Ganchos do primeiro instante da tacada, com a branca já batida:
## func(balls: Array[SimBall], events: Array[Dictionary]) -> void
var on_start: Array[Callable] = []
## Forças sobre cada bola que está rolando (ímã, mesa torta): func(ball: SimBall, dt: float) -> void.
## Use `push`, para a bola continuar rolando em vez de deslizar.
var forces: Array[Callable] = []
## Índice da caçapa -> quantas vezes maior ela está (além de `capture_scale`).
var pocket_scale: Dictionary = {}
## Bolas que a branca atravessa enquanto está rápida.
var ghost_ids: Array[int] = []
## As outras bolas também atravessam as de `ghost_ids`, e não só a branca (Bola Fantasma).
var ghost_all: bool = false
## Caçapa extra no meio do pano (Vector2.INF = não tem). A branca e a 8 passam por cima.
var hole: Vector2 = Vector2.INF
## Para onde a mesa está inclinada (ZERO = reta), em m/s². Volta a ZERO no meio da tacada, quando a primeira bola cai.
var tilt: Vector2 = Vector2.ZERO
## Os ganchos de `on_start` já rodaram? Um ShotParams vale para uma tacada só.
var started: bool = false


func capture_of(pocket: int) -> float:
	return capture_scale * float(pocket_scale.get(pocket, 1.0))


func max_capture() -> float:
	var best: float = 1.0
	for v: float in pocket_scale.values():
		best = maxf(best, v)
	return capture_scale * best


static func push(b: SimBall, dv: Vector2) -> void:
	b.vel += dv
	b.spin += dv


## Uma boca em `at` puxa as bolas `ids` que estiverem até `reach` dela. Com `kick`, as paradas também
## saem andando (m/s).
func suck(ids: Array[int], at: Vector2, reach: float, pull: float, kick: float) -> void:
	forces.append(func(b: SimBall, dt: float) -> void:
		var d: float = b.pos.distance_to(at)
		if b.id in ids and d < reach and d > 0.001:
			push(b, (at - b.pos) / d * pull * dt))
	on_start.append(func(balls: Array[SimBall], _events: Array[Dictionary]) -> void:
		for b: SimBall in balls:
			var d: float = b.pos.distance_to(at)
			if not b.pocketed and b.id in ids and d < reach and d > 0.001:
				push(b, (at - b.pos) / d * kick))


func is_blocked(pocket: int) -> bool:
	return pocket in blocked_pockets
