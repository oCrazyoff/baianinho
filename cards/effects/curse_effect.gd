class_name CurseEffect
extends CardEffect
## Poder Maldição: o próximo inimigo joga com vários efeitos ruins de uma vez.


@export var cards: Array[String] = ["shaky_hand", "inverted_cue", "one_eye"]


func hits_enemy() -> bool:
	return true


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	for id: String in cards:
		CardSystem.apply_free(state, id, player, victim)
