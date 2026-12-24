class_name GuardEffect
extends CardEffect
## Espera a próxima carta do inimigo contra você: anula (Escudo) ou devolve (Espelho).


@export var reflects: bool = false
## Quantas rodadas dura, se ninguém jogar carta (pedido do dono: sem prazo, o inimigo ficava sem o que
## fazer). Uma rodada é a volta inteira, até o fim da próxima vez de quem se protegeu: as cartas de
## atrapalhar são jogadas na vez dele, e acabar antes disso seria não proteger de nada.
@export var rounds: int = 1


func new_data(_state: MatchState, _player: int) -> Dictionary:
	return {"rounds": rounds}


func on_new_turn(mod: Dictionary) -> void:
	mod["data"]["rounds"] = rounds_left(mod) - 1


func is_spent(mod: Dictionary) -> bool:
	return rounds_left(mod) <= 0


func rounds_left(mod: Dictionary) -> int:
	return int((mod["data"] as Dictionary).get("rounds", rounds))


func guards() -> String:
	return "reflected" if reflects else "blocked"


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
