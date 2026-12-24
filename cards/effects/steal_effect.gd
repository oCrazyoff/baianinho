class_name StealEffect
extends TakeEffect
## Mostra a mão de um inimigo para quem jogou a carta escolher qual roubar. No 2 contra 2 o
## inimigo é sorteado entre os que têm carta. A escolha fica em card_slots[...]["stealing"]
## até CardSystem.steal; bot escolhe na hora.


func random_enemy() -> bool:
	return true


func can_play(state: MatchState, player: int, victim: int = -1) -> bool:
	return CardSystem.stealing_from(state, player) < 0 and (not CardSystem.hand(state, victim).is_empty() or _has_guard(state, victim))


func why_not(_state: MatchState, _player: int, _victim: int = -1) -> String:
	return "O inimigo não tem carta para roubar"


func on_play(state: MatchState, player: int, victim: int = -1) -> void:
	state.card_slots[player]["stealing"] = victim
	if bool(state.players[player]["is_bot"]):
		(state.last_play["taken"] as Array).append(CardSystem.steal(state, player))


func bot_value(_state: MatchState, _player: int) -> float:
	return 0.8
