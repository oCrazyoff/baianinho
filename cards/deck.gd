class_name Deck
extends RefCounted
## As regras do deck que cada um monta (pedidos do dono, 23 e 24/12/2026): de `MIN_SIZE` a
## `MAX_SIZE` cartas diferentes, no máximo `MAX_LEGENDARY` lendária, só com o que já liberou na história (`Story.cards_at`).
## Quem começa só tem as 5 base, então a sexta é opcional. Com menos que `MIN_SIZE` o deck está aberto, e a pessoa não joga com cartas até fechar.
## Código puro: a tela, a história e quem hospeda a sala conferem por aqui.

const MIN_SIZE: int = 5
const MAX_SIZE: int = 6
const MAX_LEGENDARY: int = 1
## As cartas de todo mundo: duas de tacada, uma de ataque, uma de defesa e uma de giz.
const BASE: Array[String] = ["long_aim", "turbo", "shaky_hand", "chalk_shield", "extra_chalk"]


static func legendaries(ids: Array[String]) -> Array[String]:
	return ids.filter(CardLibrary.is_legendary)


## Fechado: tem o mínimo de cartas, e dá para jogar.
static func is_closed(ids: Array[String]) -> bool:
	return ids.size() >= MIN_SIZE and ids.size() <= MAX_SIZE


## Cabe mais esta carta? Os bots montam com `limit` = `MIN_SIZE`.
static func fits(ids: Array[String], id: String, limit: int = MAX_SIZE) -> bool:
	return not id in ids and ids.size() < limit and (not CardLibrary.is_legendary(id) or legendaries(ids).size() < MAX_LEGENDARY)


## Só o que vale de `ids`: sai o que não é da pessoa, o repetido e a lendária a mais.
static func clean(ids: Array, owned: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in ids:
		if v is String and v in owned and fits(out, v):
			out.append(v)
	return out


## Deck sorteado para um bot.
static func random(owned: Array[String], rng: RandomNumberGenerator) -> Array[String]:
	var pool: Array[String] = owned.duplicate()
	var out: Array[String] = []
	while out.size() < MIN_SIZE and not pool.is_empty():
		var id: String = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		if fits(out, id):
			out.append(id)
	return out
