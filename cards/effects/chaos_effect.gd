class_name ChaosEffect
extends CardEffect
## Solta efeitos sorteados, de graça: os de ajudar em você, os de atrapalhar no próximo inimigo.


@export var count: int = 3


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var enemy: int = CardSystem.next_enemy(state, player)
	var pool: Array[String] = []
	for id: String in CardLibrary.all_ids():
		var e: CardEffect = CardLibrary.get_card(id).effect
		if e.target != Target.INSTANT and e.needs_balls() == 0 and not CardLibrary.is_legendary(id) \
				and not state.modifiers.any(func(m: Dictionary) -> bool: return m["card"] == id):
			pool.append(id)
	for i: int in mini(count, pool.size()):
		var id: String = pool.pop_at(state.card_rng.randi_range(0, pool.size() - 1))
		CardSystem.apply_free(state, id, player, enemy)
		(state.last_play["extra"] as Array).append(id)
		(state.last_play["extra_on"] as Array).append(CardSystem.target_player(state, player, CardLibrary.get_card(id), enemy))


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
