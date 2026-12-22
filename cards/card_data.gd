class_name CardData
extends Resource
## Uma carta. Cada arquivo .tres em cards/data/ é uma carta do jogo.

enum Rarity { COMMON, RARE, EPIC }

@export var id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
## Giz gasto para jogar.
@export var cost: int = 1
@export var rarity: Rarity = Rarity.COMMON
## Nível do perfil em que a carta entra na coleção.
@export var unlock_level: int = 1
@export var effect: CardEffect


func is_attack() -> bool:
	return effect != null and effect.target == CardEffect.Target.ENEMY


func rarity_name() -> String:
	return ["Comum", "Rara", "Épica"][rarity]


## Etiqueta curta de quem é afetado.
func target_name() -> String:
	match effect.target:
		CardEffect.Target.ENEMY:
			return "Atrapalha"
		CardEffect.Target.EVERYONE:
			return "Mesa toda"
	return "Ajuda"
