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
var shot_count: int = 0


static func create(p_players: Array[Dictionary]) -> MatchState:
	var s := MatchState.new()
	s.players = p_players
	s.balls = SimTable.rack()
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
	s.shot_count = shot_count
	return s


func current_player() -> Dictionary:
	return players[turn_index]


func current_side() -> int:
	return int(players[turn_index]["side"])


func is_over() -> bool:
	return winner_side >= 0


func ball(id: int) -> SimBall:
	return PhysicsStep.find_ball(balls, id)


static func group_of(id: int) -> int:
	if id >= 1 and id <= 7:
		return Group.SOLIDS
	if id >= 9 and id <= 15:
		return Group.STRIPES
	return Group.NONE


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
		if not b.pocketed and group_of(b.id) == g:
			count += 1
	return count


## Ids das bolas que o jogador da vez pode acertar primeiro.
func legal_targets() -> Array[int]:
	var out: Array[int] = []
	var g: int = side_groups[current_side()]
	if g == Group.NONE:
		for b: SimBall in balls:
			if not b.pocketed and b.id != 0 and b.id != 8:
				out.append(b.id)
	elif remaining_in_group(g) > 0:
		for b: SimBall in balls:
			if not b.pocketed and group_of(b.id) == g:
				out.append(b.id)
	else:
		out.append(8)
	return out
