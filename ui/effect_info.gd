class_name EffectInfo
extends RefCounted
## O que o painel dos efeitos ativos conta de cada um: quem usou, em quem, por quanto tempo e o que
## ele faz, do ponto de vista de quem está olhando. O texto da carta fala com quem joga ("a mira do
## inimigo balança"); aqui quem lê pode ser o inimigo. Código puro, sem nós.

enum Kind { BAD, GOOD, TABLE, OTHER } ## atrapalha você, ajuda você, vale para todos, está em outra pessoa

## id: [em você, em outra pessoa ({x} = o nome)]. Carta sem linha aqui mostra a descrição dela.
const TEXTS: Dictionary = {
	# Atrapalham
	"blocked_pocket": ["Uma caçapa está fechada na sua tacada: nenhuma bola entra nela.", "Uma caçapa está fechada na tacada de {x}: nenhuma bola entra nela."],
	"hiccup": ["Sua força sai bem maior ou bem menor do que você escolher.", "A força de {x} sai bem maior ou bem menor do que a escolhida."],
	"inverted_cue": ["Sua força sai trocada: puxar pouco bate forte e puxar muito bate fraco. O efeito também inverte.", "A força de {x} sai trocada: puxar pouco bate forte e puxar muito bate fraco."],
	"one_eye": ["Metade da sua tela fica tapada enquanto você mira.", "Metade da tela de {x} fica tapada enquanto mira."],
	"shaky_hand": ["Sua mira balança sozinha. Espere a hora certa de soltar.", "A mira de {x} balança sozinha."],
	"sticky_ball": ["A branca para na primeira bola que tocar, e a batida sai fraca.", "A branca de {x} para na primeira bola que tocar, e a batida sai fraca."],
	# Esperam uma carta
	"chalk_shield": ["A próxima carta que jogarem em você não funciona. Não segura poderes.", "A próxima carta que jogarem em {x} não funciona."],
	"mirror": ["A próxima carta que jogarem em você volta para quem jogou. Não segura poderes.", "A próxima carta que jogarem em {x} volta para quem jogou."],
	# Ajudam
	"black_hole": ["Um buraco no meio da mesa puxa e engole as suas bolas. A 8 e a branca não caem.", "Na tacada de {x}, um buraco no meio da mesa puxa e engole as bolas dessa pessoa."],
	"bribed_referee": ["Se você fizer falta, ela não conta e você joga de novo.", "Se {x} fizer falta, ela não conta e a vez continua."],
	"cue_rain": ["Mais 4 brancas saem com a sua tacada, e cada uma vai atrás de uma bola sua.", "Mais 4 brancas saem com a tacada de {x}, atrás das bolas dessa pessoa."],
	"double_shot": ["Você joga de novo depois desta tacada, se não fizer falta.", "{x} joga de novo depois da tacada, se não fizer falta."],
	"explosive_ball": ["A primeira batida da branca explode e espalha as bolas em volta.", "A primeira batida da branca de {x} explode e espalha as bolas em volta."],
	"ghost_ball": ["A branca e as suas bolas atravessam as do inimigo.", "A branca e as bolas de {x} atravessam as do outro lado."],
	"giant_pocket": ["A boca gigante é sua: só as suas bolas entram nela.", "A boca gigante é de {x}: só as bolas dessa pessoa entram nela."],
	"greedy_pockets": ["As caçapas engolem as bolas que passam perto na sua tacada.", "As caçapas engolem as bolas que passam perto na tacada de {x}."],
	"long_aim": ["Um tracejado mostra a sua tacada até logo depois da primeira batida.", "{x} vê um tracejado da própria tacada."],
	"magnet": ["As caçapas puxam as suas bolas que passarem perto.", "As caçapas puxam as bolas de {x} que passarem perto."],
	"meteor": ["Quando a branca bater, o meteoro derruba a bola escolhida e até 2 suas que estiverem perto.", "Quando a branca bater, o meteoro derruba até 3 bolas de {x}."],
	"second_chance": ["Se você errar, a mesa volta como estava e você tenta de novo.", "Se {x} errar, a mesa volta como estava e a vez continua."],
	"stop_time": ["Errando ou acertando, você continua jogando.", "Errando ou acertando, {x} continua jogando."],
	"turbo": ["Sua tacada sai 50% mais forte.", "A tacada de {x} sai 50% mais forte."],
	# Poderes
	"hellfire": ["As 5 primeiras batidas da sua tacada explodem.", "As 5 primeiras batidas da tacada de {x} explodem."],
	"master_hand": ["Você vê o caminho inteiro das bolas, e as caçapas ficam maiores.", "{x} vê o caminho inteiro das bolas, e as caçapas ficam maiores."],
	"samurai_cut": ["Uma espada rebate para a caçapa a primeira bola sua que a branca tocar. Se só falta a 8, vale nela.", "Uma espada rebate para a caçapa a primeira bola de {x} que a branca tocar. Se só falta a 8, vale nela."],
	"whirlpool": ["Todas as suas bolas saem rolando para a caçapa mais perto.", "Todas as bolas de {x} saem rolando para a caçapa mais perto."],
	# Mesa toda
	"ice_table": ["O pano virou gelo: as bolas deslizam muito mais, na tacada de qualquer um.", ""],
	"tilted_table": ["Tudo escorrega para o lado das setas. A mesa volta ao normal quando a primeira bola cair, e a 8 não faz ninguém perder.", ""],
}


## Os efeitos ativos para quem está olhando (`me`, -1 = só assistindo), os que mexem com ele primeiro.
## Cada um: {"id", "kind", "line": em quem e de quem, "count": tacadas que faltam (-1 = até usar),
## "when": até quando vale, "plate" (só na defesa do parceiro): o que vai na plaquinha no lugar das tacadas, "who": quem usou, "about": o que faz}.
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
	if count < 0:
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
	return {"id": card.id, "kind": kind, "line": line, "count": count if count < 0 else later, "when": when, "who": who,
		"about": about(card, to < 0 or to == me, to_name)}


## O que o efeito faz, dito para quem está com ele ou para quem só olha.
static func about(card: CardData, mine: bool, to_name: String) -> String:
	if not TEXTS.has(card.id):
		return card.description
	return String(TEXTS[card.id][0 if mine else 1]).replace("{x}", to_name)
