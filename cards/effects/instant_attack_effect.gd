class_name InstantAttackEffect
extends CardEffect
## Base das cartas que atrapalham na hora, sem deixar efeito na mesa.


func can_react() -> bool:
	return true


func needs_enemy() -> bool:
	return true
