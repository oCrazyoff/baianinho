class_name EffectInfo
extends RefCounted
## O que o painel dos efeitos ativos conta de cada um: quem usou, em quem, por quanto tempo e o que
## ele faz, do ponto de vista de quem está olhando. O texto da carta fala com quem joga ("a mira do
## inimigo balança"); aqui quem lê pode ser o inimigo. Código puro, sem nós.

enum Kind { BAD, GOOD, TABLE, OTHER } ## atrapalha você, ajuda você, vale para todos, está em outra pessoa

## id: [em você, em outra pessoa ({x} = o nome)]. Carta sem linha aqui mostra a descrição dela.
const TEXTS: Dictionary = {
	# Atrapalham
	"blocked_pocket": ["Uma caçapa está fechada: nenhuma bola entra nela até você perder a vez.", "Uma caçapa está fechada até {x} perder a vez."],
	"hiccup": ["Sua força sai errada: bem mais forte ou bem mais fraca.", "A força de {x} sai errada: bem mais forte ou bem mais fraca."],
	"inverted_cue": ["Sua mira anda ao contrário: mexa para um lado, e ela vai para o outro.", "A mira de {x} anda ao contrário."],
	"one_eye": ["Metade da sua tela fica tapada enquanto você mira.", "Metade da tela de {x} fica tapada enquanto mira."],
	"shaky_hand": ["Sua mira balança sozinha. Espere a hora certa de soltar.", "A mira de {x} balança sozinha."],
	"sticky_ball": ["A branca para na primeira bola que tocar, e a batida sai fraca.", "A branca de {x} para na primeira bola que tocar, e a batida sai fraca."],
	# Esperam uma carta
	"chalk_shield": ["A próxima carta que jogarem em você não funciona, e você fica com o giz que ela custou. Não segura poderes.", "A próxima carta que jogarem em {x} não funciona."],
	"mirror": ["A próxima carta que jogarem em você volta para quem jogou. Não segura poderes.", "A próxima carta que jogarem em {x} volta para quem jogou."],
	# Ajudam
	"black_hole": ["As suas bolas são puxadas para o meio da mesa. A 8 e a branca, não.", "As bolas de {x} são puxadas para o meio da mesa, longe das caçapas."],
	"bribed_referee": ["Se você errar, o juiz marca falta, e o inimigo coloca a branca onde quiser.", "Se {x} errar, o juiz marca falta, e o outro lado coloca a branca onde quiser."],
	"cue_rain": ["Mais 4 brancas saem com a sua, e cada uma tenta encaçapar uma bola sua.", "Mais 4 brancas saem com a de {x}, atrás das bolas dessa pessoa."],
	"double_shot": ["Se encaçapar uma bola sua, outra sua cai junto.", "Se {x} encaçapar uma bola, outra dessa pessoa cai junto."],
	"explosive_ball": ["A bola com o pavio aceso está armada: se a branca tocar nela, ela explode e você perde a vez.", "Se a branca de {x} tocar na bola com o pavio aceso, ela explode e a vez acaba."],
	"ghost_ball": ["A branca e as suas bolas atravessam as do inimigo.", "A branca e as bolas de {x} atravessam as do outro lado."],
	"giant_pocket": ["A boca gigante é sua: só as suas bolas entram nela.", "A boca gigante é de {x}: só as bolas dessa pessoa entram nela."],
	"greedy_pockets": ["As caçapas estão maiores para as suas bolas.", "As caçapas estão maiores para as bolas de {x}."],
	"long_aim": ["Um tracejado mostra a sua tacada até logo depois da primeira batida.", "{x} vê um tracejado da própria tacada."],
	"magnet": ["A branca faz a curva sozinha até a bola com o ímã.", "A branca de {x} faz a curva sozinha até a bola com o ímã."],
	"meteor": ["Quando a branca bater, o meteoro encaçapa a bola escolhida e as 2 suas mais perto.", "Quando a branca bater, o meteoro encaçapa até 3 bolas de {x}."],
	"second_chance": ["Se você errar, a mesa volta como estava e você tenta de novo.", "Se {x} errar, a mesa volta como estava e a vez continua."],
	"stop_time": ["Errando ou acertando, você continua jogando.", "Errando ou acertando, {x} continua jogando."],
	# Poderes
	"hellfire": ["As 5 primeiras batidas explodem: as suas bolas voam para a caçapa, e as do inimigo, para longe.", "As 5 primeiras batidas explodem: as bolas de {x} voam para a caçapa, e as do outro lado, para longe."],
	"curse": ["A bola que você encaçapar volta para a mesa, e a sua vez acaba.", "A bola que {x} encaçapar volta para a mesa, e a vez dessa pessoa acaba."],
	"master_hand": ["Você vê o caminho inteiro das bolas, e as caçapas ficam maiores para as suas.", "{x} vê o caminho inteiro das bolas, e as caçapas ficam maiores para as dessa pessoa."],
	"samurai_cut": ["Uma espada rebate para a caçapa a primeira bola sua que a branca tocar. Se só falta a 8, vale nela.", "Uma espada rebate para a caçapa a primeira bola de {x} que a branca tocar. Se só falta a 8, vale nela."],
	# Mudam o pano
	"ice_table": ["O pano virou gelo: as suas bolas deslizam muito mais.", "O pano virou gelo: as bolas de {x} deslizam muito mais."],
	"tilted_table": ["Quando a branca bater, as suas bolas escorregam para o lado das setas. A 8 não faz ninguém perder.", "Quando a branca bater, as bolas de {x} escorregam para o lado das setas."],
}


## Os efeitos ativos para quem está olhando (`me`, -1 = só assistindo), os que mexem com ele primeiro.
## Cada um: {"id", "kind", "line": em quem e de quem, "count": tacadas que faltam (-1 = até usar),
## "when": até quando vale, "plate" (na defesa do parceiro e no que dura a vez inteira): o que vai na plaquinha no lugar das tacadas, "who": quem usou, "about": o que faz}.
static func list(state: MatchState, me: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: int in Kind.values():
		for m: Dictionary in state.modifiers:
			# A sua defesa já está no selo em cima do giz (`HandView.set_guard`): aqui também, ficava repetida
			if CardSystem.is_secret(state, m, me) or int(m["player"]) == me and CardLibrary.get_card(m["card"]).effect.guards() != "":
				continue
			var e: Dictionary = describe(state, m, me)
			if int(e["kind"]) == kind:
				out.append(e)
	return out


static func describe(state: MatchState, m: Dictionary, me: int) -> Dictionary:
	var card: CardData = CardLibrary.get_card(m["card"])
	var to: int = int(m["player"])
	var by: int = int(m.get("by", -1))
	var kind: Kind = Kind.TABLE if to < 0 else Kind.OTHER if to != me else Kind.BAD if card.is_attack() else Kind.GOOD
	var by_name: String = "" if by < 0 else "Você" if by == me else String(state.players[by]["name"])
	var to_name: String = "" if to < 0 else "você" if to == me else String(state.players[to]["name"])
	var line: String
	if to < 0:
		line = "Mesa toda"
	elif by < 0 or by == to:
		line = "Em %s" % to_name
	else:
		line = "%s em %s" % [by_name, to_name]
	var who: String = ""
	if by >= 0:
		who = "%s usou" % by_name + ("" if to < 0 or by == to else " em %s" % to_name)
	# A tacada que está rolando já conta como gasta, se ela gasta este efeito
	var count: int = int(m["shots"])
	var running: bool = state.shot_running and count > 0 and to in [state.turn_index, -1]
	var later: int = count - 1 if running else count
	var turn: bool = to == state.turn_index
	var when: String
	var turns: int = int((m["data"] as Dictionary).get("turns", 0))
	if turns > 0:
		var now: bool = turn and not (m["data"] as Dictionary).has("late")
		var whose: String = "você" if to == me else to_name
		when = ("Vale até %s perder a vez" % whose if now else "Vale na próxima vez de %s" % whose) if turns == 1 else "Vale por %d vezes de %s" % [turns, whose]
	elif count < 0:
		when = "Até alguém jogar uma carta em %s" % to_name
	elif running and later == 0:
		when = "Acaba com esta tacada"
	elif to < 0:
		when = "Vale na próxima tacada" if later == 1 else "Vale nas próximas %d tacadas" % later
	elif later == 1:
		when = "Vale nesta tacada" if turn and not running else "Vale na próxima tacada" + (" sua" if to == me else " de %s" % to_name)
	else:
		when = "Vale por %d tacadas" % later
	if card.effect.guards() != "":
		line = "Protege %s" % to_name
		who = "O outro time não sabe"
		var rounds: int = (card.effect as GuardEffect).rounds_left(m)
		when = "Acaba no fim desta vez" if rounds <= 0 else "Vale até o fim da próxima vez de %s" % to_name if rounds == 1 else "Vale por %d rodadas" % rounds
		return {"id": card.id, "kind": kind, "line": line, "count": rounds, "when": when, "who": who, "about": about(card, to == me, to_name),
			"plate": ["só", "agora"] if rounds <= 0 else [str(rounds), "rodada" if rounds == 1 else "rodadas"]}
	if turns > 0:
		return {"id": card.id, "kind": kind, "line": line, "count": turns, "when": when, "who": who, "about": about(card, to == me, to_name),
			"plate": [str(turns), "vez" if turns == 1 else "vezes"]}
	if to < 0 and card.id == "ice_table":
		return {"id": card.id, "kind": kind, "line": line, "count": later, "when": when, "who": who, "about": "A mesa congelou: todas as bolas deslizam muito mais."}
	return {"id": card.id, "kind": kind, "line": line, "count": count if count < 0 else later, "when": when, "who": who,
		"about": about(card, to < 0 or to == me, to_name)}


## O que o efeito faz, dito para quem está com ele ou para quem só olha.
static func about(card: CardData, mine: bool, to_name: String) -> String:
	if not TEXTS.has(card.id):
		return card.description
	return String(TEXTS[card.id][0 if mine else 1]).replace("{x}", to_name)
