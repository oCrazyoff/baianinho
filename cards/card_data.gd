class_name CardData
extends Resource
## Uma carta. Cada arquivo .tres em cards/data/ é uma carta do jogo.

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

@export var id: String = ""
@export var title: String = ""
@export_multiline var description: String = ""
## Giz gasto para jogar.
@export var cost: int = 1
@export var rarity: Rarity = Rarity.COMMON
## Nível do perfil em que a carta entra na coleção.
@export var unlock_level: int = 1
## Some da partida depois de usada, em vez de ir para o descarte (volta na próxima partida).
@export var once_per_match: bool = false
@export var effect: CardEffect


func is_attack() -> bool:
	return effect != null and effect.can_react()


func rarity_name() -> String:
	return ["Comum", "Rara", "Épica", "Lendária"][rarity]


## Etiqueta curta de quem é afetado.
func target_name() -> String:
	if is_attack():
		return "Atrapalha"
	match effect.target:
		CardEffect.Target.EVERYONE:
			return "Mesa toda"
	return "Ajuda"
