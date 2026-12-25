class_name Titles
extends RefCounted
## Os títulos que aparecem embaixo do nome. Vêm de dois lugares: cada nível da `Reputation` e cada uma das
## `Achievements`. No perfil e no online vai só o id; o texto sai daqui, então dá para mudar o nome depois.
## Sem escolher nenhum (`PlayerProfile.title` vazio), vale sempre o da reputação, que sobe sozinho.

## O texto do título `id` ("" = não existe).
static func text(id: String) -> String:
	for i: int in range(1, Reputation.LEVELS.size()):
		if Reputation.LEVELS[i]["id"] == id:
			return Reputation.LEVELS[i]["name"]
	return Achievements.find(id).get("title", "")


## Os títulos que a pessoa pode usar: os da reputação, do maior para o menor, e os das conquistas.
static func owned(profile: PlayerProfile) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(Reputation.level(profile), 0, -1):
		out.append(Reputation.LEVELS[i]["id"])
	for a: Dictionary in Achievements.LIST:
		if profile.achievements.has(a["id"]):
			out.append(a["id"])
	return out


## O título em uso ("" = ainda não tem nenhum).
static func worn(profile: PlayerProfile) -> String:
	if profile.title in owned(profile):
		return profile.title
	var n: int = Reputation.level(profile)
	return Reputation.LEVELS[n]["id"] if n > 0 else ""


## Entrega o que foi ganho desde a última vez: {"kind" = "reputation" ou "achievement", "name", "title"}.
## Se subiu vários níveis de reputação de uma vez, só o maior aparece.
static func collect(profile: PlayerProfile) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var n: int = Reputation.level(profile)
	if n > profile.reputation_seen:
		profile.reputation_seen = n
		out.append({"kind": "reputation", "name": Reputation.LEVELS[n]["name"], "title": Reputation.LEVELS[n]["name"]})
	for a: Dictionary in Achievements.check(profile):
		out.append({"kind": "achievement", "name": a["name"], "title": a["title"]})
	profile.awards_unseen += out.size()
	return out
