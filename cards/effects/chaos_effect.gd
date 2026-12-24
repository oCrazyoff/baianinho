class_name ChaosEffect
extends CardEffect
## Solta efeitos sorteados, de graça: `count` de ajudar em você e `curses` de atrapalhar no próximo inimigo.
## Os da mesa toda ficam de fora: valiam para os dois lados.
## Nunca uma defesa: ela é segredo, e o que sai daqui todos veem.


@export var count: int = 3
@export var curses: int = 2


func on_play(state: MatchState, player: int, _victim: int = -1) -> void:
	var enemy: int = CardSystem.next_enemy(state, player)
	for attack: bool in [false, true]:
		var pool: Array[String] = []
		for id: String in CardLibrary.all_ids():
			var e: CardEffect = CardLibrary.get_card(id).effect
			if e.target == (Target.ENEMY if attack else Target.SELF) and e.guards() == "" and e.can_play(state, player, enemy) and not CardLibrary.is_legendary(id) \
					and not state.modifiers.any(func(m: Dictionary) -> bool: return m["card"] == id):
				pool.append(id)
		for i: int in mini(curses if attack else count, pool.size()):
			var id: String = pool.pop_at(state.card_rng.randi_range(0, pool.size() - 1))
			CardSystem.apply_free(state, id, player, enemy)
			(state.last_play["extra"] as Array).append(id)
			(state.last_play["extra_on"] as Array).append(enemy if attack else player)


func bot_value(_state: MatchState, _player: int) -> float:
	return 1.2
