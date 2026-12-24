class_name MatchState
extends RefCounted
## Estado completo de uma partida de sinuca (bola 8). Sem nós de cena.

enum Group { NONE, SOLIDS, STRIPES }

var balls: Array[SimBall] = []
## Cada jogador: {"name": String, "side": int, "is_bot": bool, "difficulty": int}
## A ordem da lista é a ordem dos turnos (no 2v2: A1, B1, A2, B2).
var players: Array[Dictionary] = []
var turn_index: int = 0
var side_groups: Array[int] = [Group.NONE, Group.NONE]
var is_break: bool = true
var winner_side: int = -1
## O outro lado fez falta: quem está na vez pode colocar a branca onde quiser, antes de tacar.
var cue_free: bool = false
var shot_count: int = 0
## Bolas de cada grupo no começo (7 = jogo completo; a jornada usa mesas menores).
var per_group: int = 7

# Cartas (vazio = partida sem cartas). Quem mexe aqui é o CardSystem.
## Por jogador: {"deck", "hand", "discard": Array[String], "chalk": int, "perks": Dictionary}
var card_slots: Array[Dictionary] = []
## Efeitos ativos: {"card": id, "player": int (-1 = todos), "shots": int (-1 = sempre), "data": Dictionary}
var modifiers: Array[Dictionary] = []
## Quantas cartas e quanto giz entram (veja CardPace).
var pace: Dictionary = CardPace.CHAOS
## Bolas especiais que ainda estão na mesa: número da bola -> tipo (veja SpecialBalls).
var specials: Dictionary = {}
## Bolas sem dono: as que nasceram especiais, mesmo depois de usadas. Qualquer um acerta e encaçapa
## sem falta, e ninguém precisa delas para ir para a 8.
var ownerless: Array[int] = []
## Onde as bolas estavam antes desta tacada: [id, posição, encaçapada] (Segunda Chance).
var before_shot: Array[Array] = []
## A última carta ou poder usado, para a tela contar o que houve:
## {"id", "by", "to": inimigo em quem ela foi jogada (-1 = em ninguém), "on": quem ficou com o efeito,
##  "how": "" | "blocked" | "reflected", "hit": false = voltou e não teve efeito, "taken": cartas roubadas,
##  "count": quantas bolas voltaram ou quanto giz saiu (-1 = a carta não é dessas),
##  "extra": ids soltos pelo Baralho Maluco, "extra_on": em quem caiu cada um}
var last_play: Dictionary = {}
## Tacada de ouro: a 8 caiu antes da hora (veja GoldenShot). {} = partida normal.
var golden: Dictionary = {}
## A vez atual já começou (já ganhou o giz)?
var turn_started: bool = false
## As bolas estão rolando? Carta jogada agora contra quem tacou vale para a próxima tacada dele.
var shot_running: bool = false
## Dois jogadores no mesmo aparelho: só a mão de quem está na vez aparece, então as cartas
## que atrapalham valem na própria vez, para a próxima tacada do outro.
var one_screen: bool = false
var card_rng := RandomNumberGenerator.new()


static func create(p_players: Array[Dictionary], p_per_group: int = 7) -> MatchState:
	var s := MatchState.new()
	s.players = p_players
	s.per_group = p_per_group
	s.balls = SimTable.rack(p_per_group)
	return s


func clone() -> MatchState:
	var s := MatchState.new()
	for b: SimBall in balls:
		s.balls.append(b.copy())
	s.players = players.duplicate(true)
	s.turn_index = turn_index
	s.side_groups = side_groups.duplicate()
	s.is_break = is_break
	s.winner_side = winner_side
	s.cue_free = cue_free
	s.shot_count = shot_count
	s.per_group = per_group
	s.card_slots = card_slots.duplicate(true)
	s.pace = pace
	s.specials = specials.duplicate()
	s.ownerless = ownerless.duplicate()
	s.golden = golden.duplicate(true)
	s.before_shot = before_shot.duplicate()
	s.modifiers = modifiers.duplicate(true)
	s.turn_started = turn_started
	s.shot_running = shot_running
	s.one_screen = one_screen
	s.card_rng.state = card_rng.state
	return s


func current_player() -> Dictionary:
	return players[turn_index]


func current_side() -> int:
	return int(players[turn_index]["side"])


func is_over() -> bool:
	return winner_side >= 0


func ball(id: int) -> SimBall:
	return PhysicsStep.find_ball(balls, id)


## Coloca a branca (só depois de uma falta). false = não pode ou o lugar está ocupado.
func place_cue(p: Vector2) -> bool:
	if not cue_free or shot_running or not SimTable.can_place(balls, p):
		return false
	ball(0).pos = p
	return true


static func group_of(id: int) -> int:
	if id >= 1 and id <= 7:
		return Group.SOLIDS
	if id >= 9 and id <= 15:
		return Group.STRIPES
	return Group.NONE


## De que grupo a bola é nesta partida: as especiais não são de ninguém.
func owner_group(id: int) -> int:
	return Group.NONE if id in ownerless else group_of(id)


## Quantas bolas cada lado precisa encaçapar antes da 8.
func own_count() -> int:
	return per_group - (ownerless.size() >> 1)


static func group_name(g: int) -> String:
	match g:
		Group.SOLIDS:
			return "Lisas"
		Group.STRIPES:
			return "Listradas"
	return "Mesa aberta"


## Bolas da mesa que ainda faltam para o grupo.
func remaining_in_group(g: int) -> int:
	var count: int = 0
	for b: SimBall in balls:
		if not b.pocketed and owner_group(b.id) == g:
			count += 1
	return count


## Ids das bolas que o lado `side` (o da vez, se não disser) pode acertar primeiro.
func legal_targets(side: int = -1) -> Array[int]:
	if GoldenShot.shooting(self):
		return [8]
	var out: Array[int] = []
	var g: int = side_groups[side if side >= 0 else current_side()]
	if g == Group.NONE:
		for b: SimBall in balls:
			if not b.pocketed and b.id != 0 and b.id != 8:
				out.append(b.id)
		if out.is_empty():
			out.append(8)
	elif remaining_in_group(g) > 0:
		for b: SimBall in balls:
			if not b.pocketed and owner_group(b.id) == g:
				out.append(b.id)
		out.append_array(_free_balls())
	else:
		out.append(8)
		out.append_array(_free_balls())
	return out


## O que uma carta pode puxar ou derrubar por quem joga: só as bolas dele. As sem dono e a 8 ficam de
## fora. Com a mesa aberta ninguém tem bola ainda, e valem todas (menos a 8).
func own_targets(side: int = -1) -> Array[int]:
	var open: bool = side_groups[side if side >= 0 else current_side()] == Group.NONE
	var out: Array[int] = legal_targets(side)
	out.erase(8)
	return out if open else out.filter(func(id: int) -> bool: return not id in ownerless)


## O time de `player` já tem lisas ou listradas?
func has_group(player: int) -> bool:
	return side_groups[int(players[player]["side"])] != Group.NONE


## As de quem está na vez, com a 8 quando ela já vale: o que a tacada dele pode encaçapar a favor.
func my_balls() -> Array[int]:
	var out: Array[int] = own_targets()
	if 8 in legal_targets():
		out.append(8)
	return out


## Onde a bola estava antes da última tacada.
func was_at(id: int) -> Vector2:
	for saved: Array in before_shot:
		if int(saved[0]) == id:
			return saved[1]
	return SimTable.foot_spot()


## As que dão falta se a branca bater nelas primeiro.
func foul_balls() -> Array[int]:
	var ok: Array[int] = legal_targets()
	var out: Array[int] = []
	for b: SimBall in balls:
		if b.id != 0 and not b.pocketed and not b.id in ok:
			out.append(b.id)
	return out


## As bolas sem dono que ainda estão na mesa.
func _free_balls() -> Array[int]:
	return ownerless.filter(func(id: int) -> bool: return not ball(id).pocketed)
