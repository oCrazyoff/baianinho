class_name TakeEffect
extends CardEffect
## Base das cartas que tiram algo de um inimigo na hora, sem mexer na tacada dele. Quem ganha
## é quem joga, então valem na própria vez; o Escudo e o Espelho do inimigo ainda seguram.


func needs_enemy() -> bool:
	return true
