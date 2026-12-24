class_name ShotParams
extends RefCounted
## Ajustes de uma tacada, preenchidos pelas cartas antes da física rodar.
## Sem cartas, os valores padrão dão a física normal da mesa.

## Quanto da batida na tabela as bolas no gelo de quem taca devolvem: quase tudo.
const ICE_BOUNCE: float = 0.93

## Multiplica o atrito do pano (0.3 = mesa de gelo).
var friction_scale: float = 1.0
## Multiplica o alcance das caçapas para qualquer bola colorida.
var capture_scale: float = 1.0
## As bolas de quem taca. Só para elas valem `own_capture` (caçapa maior) e `own_friction` (pano de gelo).
var own_ids: Array[int] = []
var own_capture: float = 1.0
var own_friction: float = 1.0
## Índices das caçapas fechadas: a bola bate como se fosse tabela.
var blocked_pockets: Array[int] = []
## Ganchos chamados a cada batida entre bolas:
## func(balls: Array[SimBall], a: SimBall, b: SimBall, events: Array[Dictionary]) -> void
var on_collision: Array[Callable] = []
## Ganchos de cada bola que cai (a branca também; as da Chuva de Brancas, não):
## func(ball: SimBall, events: Array[Dictionary]) -> void
var on_pocket: Array[Callable] = []
## Ganchos do primeiro instante da tacada, com a branca já batida:
## func(balls: Array[SimBall], events: Array[Dictionary]) -> void
var on_start: Array[Callable] = []
## Forças sobre cada bola que está rolando (ímã, mesa torta): func(ball: SimBall, dt: float) -> void.
## Use `push`, para a bola continuar rolando em vez de deslizar.
var forces: Array[Callable] = []
## Índice da caçapa -> quantas vezes maior ela está (além de `capture_scale`).
var pocket_scale: Dictionary = {}
## Índice da caçapa -> as únicas bolas que entram nela (Caçapa Gigante). Para as outras, ela está fechada.
var pocket_only: Dictionary = {}
## Índice da caçapa -> de quem ela é (o jogador), para a mesa pintar a boca com a cor dele.
var pocket_owner: Dictionary = {}
## Bolas que a branca atravessa enquanto está rápida.
var ghost_ids: Array[int] = []
## As outras bolas também atravessam as de `ghost_ids`, e não só a branca (Bola Fantasma).
var ghost_all: bool = false
## A bola em que a branca vai bater, faça o que fizer a mira (Ímã; -1 = nenhuma).
var must_hit: int = -1
## Bolas armadas com a Bola Explosiva: quem está na vez não quer tocar nelas.
var armed: Array[int] = []
## Onde o Buraco Negro aparece (Vector2.INF = não tem). Ele puxa, mas não engole ninguém.
var hole: Vector2 = Vector2.INF
## Para onde a mesa está inclinada (ZERO = reta), em m/s². Volta a ZERO no meio da tacada, quando a primeira bola cai.
var tilt: Vector2 = Vector2.ZERO
## Os ganchos de `on_start` já rodaram? Um ShotParams vale para uma tacada só.
var started: bool = false


## Quantas vezes maior a caçapa está para a bola `id` (-1 = para as de quem taca).
func capture_of(pocket: int, id: int = -1) -> float:
	return capture_scale * float(pocket_scale.get(pocket, 1.0)) * (own_capture if id < 0 or id in own_ids else 1.0)


func friction_of(id: int) -> float:
	return friction_scale * (own_friction if own_friction != 1.0 and id in own_ids else 1.0)


func bounce_of(id: int) -> float:
	return ICE_BOUNCE if own_friction < 1.0 and id in own_ids else SimConstants.CUSHION_RESTITUTION


func max_capture() -> float:
	var best: float = 1.0
	for v: float in pocket_scale.values():
		best = maxf(best, v)
	return capture_scale * best * maxf(own_capture, 1.0)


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


## A caçapa está fechada para a bola `id`? Sem bola (-1), só conta a fechada para todas.
func is_blocked(pocket: int, id: int = -1) -> bool:
	return pocket in blocked_pockets or id >= 0 and pocket_only.has(pocket) and not id in pocket_only[pocket]


## A caçapa aberta para a bola `id` mais perto de `from` (se todas estiverem fechadas, a mais perto).
func nearest_pocket(from: Vector2, id: int) -> int:
	var best: int = -1
	var best_d: float = INF
	for i: int in SimTable.pockets().size():
		var d: float = from.distance_squared_to(SimTable.pockets()[i]) + (100.0 if is_blocked(i, id) else 0.0)
		if d < best_d:
			best = i
			best_d = d
	return best
