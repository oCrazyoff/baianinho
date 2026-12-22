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


func is_blocked(pocket: int) -> bool:
	return pocket in blocked_pockets
