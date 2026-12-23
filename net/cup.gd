class_name Cup
extends RefCounted
## A chave do torneio, só dados: quem entrou, os confrontos de cada fase e quem venceu.
## Mata-mata de 4 ou 8, uma partida 1 contra 1 por confronto. Código puro.

## Ordem em que as vagas são ocupadas pelas pessoas: primeiro uma em cada confronto, para os
## amigos se encontrarem mais adiante e ninguém ficar esperando dois bots.
const SEEDS: Dictionary = {4: [0, 2, 1, 3], 8: [0, 4, 2, 6, 1, 5, 3, 7]}

## {"seat" (0 = bot), "name", "level", "character", "outfit", "power"}, na ordem da chave.
var entrants: Array[Dictionary] = []
## rounds[fase] = confrontos {"a", "b": posição em `entrants`, "winner": -1 enquanto não acaba}.
var rounds: Array[Array] = []


static func create(people: Array[Dictionary], rng: RandomNumberGenerator) -> Cup:
	var c := Cup.new()
	var order: Array = SEEDS[people.size()]
	var humans: Array[Dictionary] = []
	var bots: Array[Dictionary] = []
	for p: Dictionary in people:
		(bots if int(p["seat"]) == 0 else humans).append(p)
	_shuffle(humans, rng)
	_shuffle(bots, rng)
	c.entrants.resize(people.size())
	var line: Array[Dictionary] = humans + bots
	for i: int in line.size():
		c.entrants[order[i]] = line[i]
	var first: Array = []
	for i: int in range(0, people.size(), 2):
		first.append({"a": i, "b": i + 1, "winner": -1})
	c.rounds.append(first)
	return c


static func _shuffle(list: Array[Dictionary], rng: RandomNumberGenerator) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Dictionary = list[i]
		list[i] = list[j]
		list[j] = t


## Confrontos da fase atual.
func matches() -> Array:
	return rounds[-1]


func is_round_over() -> bool:
	return matches().all(func(m: Dictionary) -> bool: return int(m["winner"]) >= 0)


## Monta a próxima fase com quem venceu. false = já acabou.
func advance() -> bool:
	if not is_round_over() or matches().size() == 1:
		return false
	var next: Array = []
	for i: int in range(0, matches().size(), 2):
		next.append({"a": matches()[i]["winner"], "b": matches()[i + 1]["winner"], "winner": -1})
	rounds.append(next)
	return true


## Quem venceu o torneio (-1 = ainda não acabou).
func champion() -> int:
	return int(matches()[0]["winner"]) if matches().size() == 1 else -1


func entrant_of(seat: int) -> int:
	for i: int in entrants.size():
		if int(entrants[i]["seat"]) == seat:
			return i
	return -1


static func round_name(match_count: int) -> String:
	return {4: "Quartas de final", 2: "Semifinal", 1: "Final"}.get(match_count, "Torneio")


func pack() -> Dictionary:
	var list: Array = []
	for r: Array in rounds:
		list.append(r.map(func(m: Dictionary) -> Array: return [m["a"], m["b"], m["winner"]]))
	var who: Array = []
	for e: Dictionary in entrants:
		who.append({"seat": e["seat"], "name": e["name"], "character": e["character"], "outfit": e["outfit"]})
	return {"entrants": who, "rounds": list}


## O que chegou pela rede. null se não for uma chave que dê para mostrar.
static func unpack(d: Dictionary) -> Cup:
	var c := Cup.new()
	for v: Variant in NetProtocol.list(d, "entrants"):
		if v is Dictionary:
			c.entrants.append({"seat": NetProtocol.integer(v, "seat"), "name": NetProtocol.text(v, "name", 32),
				"character": clampi(NetProtocol.integer(v, "character"), 0, CharacterPresets.PRESETS.size() - 1),
				"outfit": CharacterKit.sanitize(NetProtocol.dict(v, "outfit"))})
	var n: int = c.entrants.size()
	if n not in SEEDS:
		return null
	var expected: int = n / 2
	for r: Variant in NetProtocol.list(d, "rounds"):
		if not r is Array or (r as Array).size() != expected:
			return null
		var line: Array = []
		for m: Variant in r:
			if not m is Array or (m as Array).size() != 3:
				return null
			var v: Array[int] = NetProtocol.ints(m)
			if mini(v[0], v[1]) < 0 or maxi(v[0], v[1]) >= n or v[2] >= n:
				return null
			line.append({"a": v[0], "b": v[1], "winner": v[2]})
		c.rounds.append(line)
		expected /= 2
	return null if c.rounds.is_empty() else c
