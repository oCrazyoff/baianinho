class_name GuardEffect
extends CardEffect
## Espera a próxima carta do inimigo contra você: anula (Escudo) ou devolve (Espelho).


@export var reflects: bool = false


func guards() -> String:
	return "reflected" if reflects else "blocked"


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
