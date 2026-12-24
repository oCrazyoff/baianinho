class_name TurboEffect
extends CardEffect
## A barra de poder de quem joga enche um pouco na hora.

@export var amount: int = 25


func can_play(state: MatchState, player: int, _victim: int = -1) -> bool:
	return CardSystem.has_power(state) and CardSystem.charge(state, player) < CardSystem.FULL_CHARGE


func why_not(state: MatchState, _player: int, _victim: int = -1) -> String:
	return "A sua barra de poder já está cheia" if CardSystem.has_power(state) else "Esta partida não tem barra de poder"


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var slot: Dictionary = state.card_slots[player]
	slot["charge"] = mini(int(slot["charge"]) + amount, CardSystem.FULL_CHARGE)


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.6
