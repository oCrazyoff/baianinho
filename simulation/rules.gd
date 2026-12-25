class_name Rules
extends RefCounted
## Regras da bola 8 (versão simplificada do protótipo).
## Recebe o estado DEPOIS da física e os eventos da tacada; aplica faltas,
## grupos, troca de turno e vitória. Devolve um resumo para a interface.
##
## Simplificações atuais:
##  - Não precisa cantar caçapa.
##  - Falta = branca encaçapada, não acertar nada ou acertar primeiro uma bola errada.
##  - Na falta, a vez passa e quem joga em seguida coloca a branca onde quiser
##    (`MatchState.cue_free`). Se ela caiu, começa no head spot.
##  - Bola especial não tem dono (`MatchState.ownerless`): acertar ou encaçapar vale para qualquer
##    um, não escolhe o grupo e ninguém precisa dela para ir para a 8.
##  - 8 encaçapada na saída volta para o foot spot. Antes da hora, a mesa vota entre acabar a
##    partida e a tacada de ouro (GoldenShot). Na hora certa, mas com falta, perde. Se a mesa
##    tombou na tacada (Bola Torta), nos dois casos ela só volta para a mesa.

const G := MatchState.Group


static func resolve_shot(state: MatchState, events: Array[Dictionary]) -> Dictionary:
	state.shot_running = false
	state.cue_free = false
	var side: int = state.current_side()
	var shooter: int = state.turn_index
	var group_before: int = state.side_groups[side]
	var was_break: bool = state.is_break

	var first_hit: int = -1
	var pocketed: Array[int] = []
	var touched: Array[int] = [] # as que a branca tocou
	for e: Dictionary in events:
		var t: String = e["type"]
		if t == "collision":
			var a: int = int(e["a"])
			var b: int = int(e["b"])
			if first_hit < 0 and PhysicsStep.is_cue(a) != PhysicsStep.is_cue(b): # duas brancas se batendo não conta
				first_hit = b if PhysicsStep.is_cue(a) else a
			if a == 0 or b == 0:
				touched.append(maxi(a, b))
		elif t == "pocket":
			if int(e["ball"]) < SimConstants.EXTRA_CUE:
				pocketed.append(int(e["ball"]))
	# As brancas extras somem com o fim da tacada
	for i: int in range(state.balls.size() - 1, -1, -1):
		if state.balls[i].id >= SimConstants.EXTRA_CUE:
			state.balls.remove_at(i)

	if GoldenShot.shooting(state):
		return GoldenShot.finish_shot(state, pocketed)

	# Quantas bolas do grupo havia na mesa antes da tacada
	var group_cleared_before := false
	if group_before != G.NONE:
		var before: int = state.remaining_in_group(group_before)
		for id: int in pocketed:
			if state.owner_group(id) == group_before:
				before += 1
		group_cleared_before = before == 0

	var foul := false
	var reason := ""
	if 0 in pocketed:
		foul = true
		reason = "Branca encaçapada"
	elif first_hit < 0:
		foul = true
		reason = "Não acertou nenhuma bola"
	elif not was_break:
		if group_before == G.NONE and first_hit == 8:
			foul = true
			reason = "Acertou a 8 primeiro"
		elif group_before != G.NONE and not group_cleared_before and not first_hit in state.ownerless and MatchState.group_of(first_hit) != group_before:
			foul = true
			reason = "Acertou primeiro uma bola do adversário"
		elif group_before != G.NONE and group_cleared_before and first_hit != 8 and not first_hit in state.ownerless:
			foul = true
			reason = "Tinha que acertar a 8 primeiro"

	var result := {
		"foul": foul,
		"reason": reason,
		"pocketed": pocketed,
		"first_hit": first_hit,
		"touched": touched,
		"continue_turn": false,
		"game_over": false,
		"winner_side": -1,
		"message": "",
		"own_pocketed": 0,
	}

	# Bola 8
	var early_eight := false
	if 8 in pocketed:
		if was_break:
			var eight := state.ball(8)
			eight.pocketed = false
			eight.pos = SimTable.free_spot(state.balls, SimTable.foot_spot(), 8)
			pocketed.erase(8)
		elif (foul or not group_cleared_before) and events.any(func(e: Dictionary) -> bool: return e["type"] == "tilt"):
			# A mesa tombou (Bola Torta): a 8 volta, sem falta por ela, sem votação e sem ninguém perder
			result["eight_saved"] = true
			state.ball(8).pocketed = false
			state.ball(8).stop()
			state.ball(8).pos = SimTable.free_spot(state.balls, SimTable.foot_spot(), 8)
			pocketed.erase(8)
		elif not foul and group_cleared_before and CardSystem.voids_pockets(state):
			# Maldição: a 8 da vitória volta, e a partida continua
			result["eight_void"] = true
			state.ball(8).pocketed = false
			state.ball(8).stop()
			state.ball(8).pos = SimTable.free_spot(state.balls, state.was_at(8), 8)
			pocketed.erase(8)
		elif not group_cleared_before and not CardSystem.can_rewind(state):
			# Vale como falta e ela volta para a mesa: é assim que o jogo continua se a disputa salvar
			early_eight = true
			foul = true
			result["foul"] = true
			state.ball(8).pocketed = false
			state.ball(8).stop()
			state.ball(8).pos = SimTable.free_spot(state.balls, SimTable.foot_spot(), 8)
		elif not foul and group_cleared_before or not CardSystem.can_rewind(state):
			var wins: bool = not foul
			state.winner_side = side if wins else 1 - side
			result["game_over"] = true
			result["winner_side"] = state.winner_side
			result["message"] = "Encaçapou a 8!" if wins else "A 8 caiu com falta!"
			state.is_break = false
			state.shot_count += 1
			return result
		else:
			foul = true # a Segunda Chance desfaz: a mesa volta logo abaixo
			result["foul"] = true

	# Escolha de grupo: primeira bola encaçapada legalmente com a mesa aberta
	if group_before == G.NONE and not was_break and not foul:
		for id: int in pocketed:
			var g: int = state.owner_group(id)
			if g != G.NONE:
				state.side_groups[side] = g
				state.side_groups[1 - side] = G.STRIPES if g == G.SOLIDS else G.SOLIDS
				break

	# Continua jogando?
	if not foul:
		var my_group: int = state.side_groups[side]
		for id: int in pocketed:
			if id == 0:
				continue
			if my_group == G.NONE or id in state.ownerless or MatchState.group_of(id) == my_group:
				result["continue_turn"] = true
				result["own_pocketed"] = int(result["own_pocketed"]) + 1

	# Branca volta para a mesa
	var cue := state.ball(0)
	if cue.pocketed:
		cue.pocketed = false
		cue.vel = Vector2.ZERO
		cue.pos = SimTable.free_spot(state.balls, SimTable.head_spot(), 0)

	if foul:
		result["message"] = "Falta: %s" % reason
	elif result["continue_turn"]:
		result["message"] = "Boa! Joga de novo."
	if result.get("eight_saved", false):
		result["message"] = (String(result["message"]) + "  A 8 voltou para a mesa.").strip_edges()

	# Cartas podem perdoar a falta ou dar outra tacada
	CardSystem.modify_result(state, result)
	if not result.get("rewind", false):
		SpecialBalls.after_shot(state, events, result)

	if early_eight: # nenhuma carta perdoa
		result["foul"] = true
		result["continue_turn"] = false

	if not result["continue_turn"]:
		state.turn_index = (state.turn_index + 1) % state.players.size()
		state.cue_free = 0 in pocketed if early_eight else result["foul"]

	state.is_break = false
	state.shot_count += 1
	CardSystem.after_shot(state, shooter, result)
	if early_eight:
		result["golden"] = "start"
		result["message"] = "A 8 caiu antes da hora!"
		GoldenShot.start(state, side)
	return result
