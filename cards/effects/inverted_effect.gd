class_name InvertedCueEffect
extends CardEffect
## Taco ao contrário: a força sai trocada (fraca vira forte) e a bola espirra um pouco.

## Desvio máximo do ângulo, em radianos.
@export var angle_kick: float = 0.035


func modify_shot(shot: Dictionary, state: MatchState, _mod: Dictionary) -> void:
	shot["power"] = clampf(1.08 - float(shot["power"]), 0.12, 1.0)
	shot["spin"] = -(shot["spin"] as Vector2)
	# Desvio fixo por tacada (determinístico: o servidor e o cliente chegam no mesmo valor)
	shot["angle"] = float(shot["angle"]) + sin(state.shot_count * 2.4 + 1.0) * angle_kick


func aim_flags() -> Dictionary:
	return {"inverted": 1}


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.1
