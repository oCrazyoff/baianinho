extends SceneTree
## Testes da simulação e das regras.
## Rodar: Godot --headless --script res://tests/run_tests.gd
## O resultado também vai para user://test_results.txt

const C = preload("res://simulation/constants.gd")

var _passed: int = 0
var _failed: int = 0
var _log: PackedStringArray = []


func _initialize() -> void:
	_run("mira: arrastar na tela não mexe na força", AimTests.power_only_from_bar)
	_run("mira: a barra gira o taco, fino e sem pular", AimTests.slider_turns)
	_run("bola para por causa do atrito", _test_ball_stops)
	_run("batida de frente transfere a velocidade", _test_head_on_collision)
	_run("bola quica na tabela", _test_cushion_bounce)
	_run("bola entra na caçapa do canto", _test_corner_pocket)
	_run("bola entra na caçapa do meio", _test_side_pocket)
	_run("simulação é determinística", _test_deterministic)
	_run("saída não deixa bola sobreposta", _test_break_no_overlap)
	_run("branca encaçapada é falta e volta pra mesa", _test_scratch_foul)
	_run("falta dá a branca na mão, sempre em lugar válido", _test_cue_in_hand)
	_run("arrastar a branca por cima das bolas contorna sem pulos", _test_place_slides)
	_run("primeira bola encaçapada define o grupo", _test_group_assignment)
	_run("8 antes da hora abre a votação; com falta na hora certa perde", _test_early_eight)
	_run("tacada de ouro: votos, mesma jogada para todos, empate e vitória", GoldenTests.flow)
	_run("tacada de ouro: quem se salva volta ao jogo de onde estava", GoldenTests.resume)
	_run("tacada de ouro: a jogada sorteada dá para acertar, mas não de graça", GoldenTests.fair)
	_run("online: tacada de ouro do começo ao fim", GoldenTests.online)
	_run("online: quem some não trava a votação", GoldenTests.online_away)
	_run("bot difícil encaçapa tacada simples", _test_bot_easy_shot)
	_run("2v2 alterna os lados A1 B1 A2 B2", _test_2v2_turn_order)
	_run("partida bot x bot chega ao fim", _test_bot_match_ends)
	_run("bola deslizando passa a rolar a 5/7 da velocidade", _test_slide_to_roll)
	_run("tacada no meio de frente: branca para (stop)", _test_stop_shot)
	_run("efeito embaixo: branca volta (puxe)", _test_draw_shot)
	_run("efeito em cima: branca segue", _test_follow_shot)
	_run("efeito lateral muda a saída da tabela", _test_side_spin_cushion)
	_run("curva de força tem inversa", _test_power_curve)
	_run("todas as cartas e adversários carregam", _test_cards_load)
	_run("cartas: vez, giz e duração", _test_card_rules)
	_run("cartas contra o inimigo valem na vez dele", _test_card_react)
	_run("Caçapa Fechada fecha a caçapa escolhida", _test_card_pocket_choice)
	_run("carta Mira Longa liga o tracejado", _test_card_guide)
	_run("caos: caçapa aumentada não puxa a branca", ChaosTests.greedy_cue)
	_run("caos: a linha da Mão de Mestre é a tacada de verdade", ChaosTests.master_hand_line)
	_run("caos: tirar do inimigo é na própria vez", ChaosTests.taking_turn)
	_run("tracejado mostra a tacada de verdade", _test_shot_preview)
	_run("tracejado da mira sem curva", _test_straight_guide)
	_run("carta Taco Invertido troca a força do inimigo", _test_card_inverted)
	_run("caçapa fechada vira tabela", _test_card_blocked_pocket)
	_run("cartas de física: gelo e explosão", _test_card_physics)
	_run("cartas de regra: tacada dupla e juiz", _test_card_results)
	_run("taco inclinado: branca pula por cima de uma bola", _test_jump_over)
	_run("taco inclinado e fraco: branca não pula", _test_no_jump_when_soft)
	_run("tracejado mostra a altura do pulo", _test_jump_preview)
	_run("roubar, comprar e ganhar cartas", _test_card_draws)
	_run("clonar a partida não mistura as cartas", _test_clone_isolated)
	_run("mesas menores têm os grupos certos", _test_small_racks)
	_run("tudo liberado até a 1.0, e a trava ainda funciona", _test_unlocks)
	_run("jornada completa, salvando a cada passo", _test_run_full)
	_run("jornada: loja e derrota", _test_run_loss_and_shop)
	_run("jornada: partida salva antes das campanhas continua valendo", _test_run_old_save)
	_run("história: atos, falas e prêmios completos", _test_story)
	_run("loja: catálogo completo e preços", ShopTests.catalog)
	_run("loja: só compra o que venceu, sem perder moeda", ShopTests.buying)
	_run("loja: quem já jogava fica com o que usava", ShopTests.old_save)
	_run("loja: peça de adversário nunca fica livre", ShopTests.free_parts)
	_run("loja: cada quadro do Personalizar veste a própria peça", ShopTests.inventory_taps)
	_run("loja: cores de olhos, boca e tênis, e prévia sem chapéu", ShopTests.color_keys)
	_run("loja: adversários jogam com o próprio taco", ShopTests.rival_cues)
	_run("loja: cada confronto na mesa do adversário", ShopTests.rival_tables)
	_run("loja: taco e mesa aparecem no online", ShopTests.online)
	_run("personalizar: personagens da história", ShopTests.heroes)
	_run("personalizar: a cor da blusa não pinta a pele", ShopTests.skin_keeps_color)
	_run("personalizar: olhos só nos olhos e tênis com solado branco", ShopTests.eyes_and_soles)
	_run("perfil: tacadas, bolas e faltas", ProfileTests.shots)
	_run("perfil: partidas, sequências e tempo", ProfileTests.matches)
	_run("perfil: cartas, poderes e a favorita", ProfileTests.plays)
	_run("perfil: salva, volta igual e aceita perfil antigo", ProfileTests.saving)
	_run("conquistas: lista certa e desligadas por enquanto", ProfileTests.achievements)
	_run("campanha nova: capítulos de tamanhos diferentes até o chefe final", _test_campaign)
	_run("ritmo das cartas: carta e giz em toda vez", _test_card_pace)
	_run("caos: avisos dizem quem fez o quê com quem", ChaosTests.play_notice)
	_run("caos: o Espelho devolve a Volta dos Mortos", ChaosTests.mirror_revives)
	_run("caos: o inimigo espera para usar a lendária", ChaosTests.rival_waits)
	_run("caos: o Corte do Samurai vale na 8", ChaosTests.samurai_eight)
	_run("caos: a carta diz por que não dá", ChaosTests.says_why)
	_run("caos: puxar só as bolas de quem jogou", ChaosTests.pulls_only_mine)
	_run("caos: o balão da bola", ChaosTests.ball_info)
	_run("caos: a Mesa Torta para na primeira bola e devolve a 8", ChaosTests.tilt_is_kind)
	_run("caos: quem começa a vez sempre tem o que jogar", ChaosTests.always_something)
	_run("caos: deck e cartas da história", ChaosTests.deck_rules)
	_run("caos: as cartas do deck giram", ChaosTests.deck_cycle)
	_run("caos: os inimigos usam o deck todo", ChaosTests.rival_plan)
	_run("caos: carta roubada volta para o dono", ChaosTests.borrowed_cards)
	_run("caos: ninguém começa de mão cheia", ChaosTests.room_to_win)
	_run("caos: a 8 antes da hora", ChaosTests.early_eight)
	_run("caos: cartas que agem na hora", ChaosTests.quick_cards)
	_run("caos: Escudo e Espelho", ChaosTests.guards)
	_run("caos: uma defesa por vez, e em segredo", ChaosTests.secret_guard)
	_run("caos: o prazo das defesas", ChaosTests.guard_time)
	_run("caos: vender carta", ChaosTests.selling)
	_run("caos: cartas que mexem na mesa", ChaosTests.table_cards)
	_run("caos: cartas de física", ChaosTests.physics_cards)
	_run("caos: lendárias na tacada", ChaosTests.legendary_shots)
	_run("caos: Segunda Chance desfaz a tacada", ChaosTests.second_chance)
	_run("caos: a barra enche mais rápido para quem erra e está atrás", ChaosTests.power_bar)
	_run("caos: todos os poderes", ChaosTests.powers)
	_run("caos: bolas especiais", ChaosTests.special_balls)
	_run("caos: bolas especiais em pares e sem dono", ChaosTests.ownerless_balls)
	_run("caos: lendária só na sorte", ChaosTests.legendary_luck)
	_run("caos: mão cheia ganha giz no lugar da carta", ChaosTests.full_hand_chalk)
	_run("caos: toda tacada para e sai igual", ChaosTests.always_stops)
	_run("caos: o painel conta cada efeito", ChaosTests.effect_panel)
	_run("bots jogam a jornada toda com cartas", _test_card_bot_matches)
	_run("online: sala, lugares e versão", NetTests.room)
	_run("online: app desatualizado", NetTests.app_update)
	_run("online: Normal sem cartas e Caótico com tudo", NetTests.two_modes)
	_run("online: a roupa aparece para os amigos", NetTests.outfits)
	_run("online: o dono dá sinal de vida para cada um", NetTests.host_beat)
	_run("online: a física sai igual nos dois lados", NetTests.same_physics)
	_run("online: quem volta no meio da tacada vê a jogada inteira", NetTests.return_mid_shot)
	_run("online: a mão do outro fica escondida", NetTests.hidden_cards)
	_run("online: mensagens erradas não valem", NetTests.bad_messages)
	_run("online: Mão Leve mostra a mão e deixa escolher", NetTests.steal_choice)
	_run("online: cartas contra o inimigo", NetTests.cards_online)
	_run("online: poder, bolas especiais e cartas de mesa", NetTests.chaos_online)
	_run("online: deck de cada um", NetTests.deck_check)
	_run("online: tudo liberado até a 1.0", NetTests.open_online)
	_run("online: a defesa é segredo, e a venda", NetTests.secret_guard)
	_run("online: a física das cartas novas sai igual", NetTests.chaos_same_physics)
	_run("online: o bot espera as cartas aparecerem", NetTests.bot_waits_for_cards)
	_run("online: partidas inteiras e revanche", NetTests.full_matches)
	_run("online: quedas e desistências", NetTests.disconnects)
	_run("online: código e link de convite", NetTests.codes)
	_run("online: trocar nome e personagem na sala", NetTests.change_profile)
	_run("online: branca na mão depois da falta", NetTests.cue_in_hand)
	_run("online: escolher em qual inimigo a carta cai", NetTests.choose_enemy)
	_run("online: aviso do limite do dia", NetTests.daily_limit)
	_run("online: qual versão é mais nova", NetTests.version_compare)
	_run("online: a sala volta depois de atualizar", NetTests.room_ticket)
	_run("online: tamanho da partida", NetTests.match_size)
	_run("torneio: a chave", NetTests.cup_bracket)
	_run("torneio: do começo ao campeão", NetTests.cup_flow)
	_run("campeonato solo contra bots", NetTests.solo_cup)
	_run("torneio: quem sai, quem cai e bots", NetTests.cup_leaving)
	_run("app: pacote baixado sozinho, assinatura e volta para a versão que funcionava", PackTests.full)

	var summary := "%d passaram, %d falharam" % [_passed, _failed]
	_log.append(summary)
	print(summary)
	var f := FileAccess.open("user://test_results.txt", FileAccess.WRITE)
	if f:
		f.store_string("\n".join(_log))
	quit(1 if _failed > 0 else 0)


func _run(name: String, test: Callable) -> void:
	# `-- --only=texto` ou `-- --skip=texto` roda só uma parte (para dividir em dois processos)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only=") and not name.contains(arg.trim_prefix("--only=")):
			return
		if arg.begins_with("--skip=") and name.contains(arg.trim_prefix("--skip=")):
			return
	var err: String = test.call()
	if err == "":
		_passed += 1
		_log.append("OK   " + name)
	else:
		_failed += 1
		_log.append("FAIL " + name + " -> " + err)
	print(_log[-1])


func _two_players() -> Array[Dictionary]:
	return [
		{"name": "A", "side": 0, "is_bot": false, "difficulty": 0},
		{"name": "B", "side": 1, "is_bot": false, "difficulty": 0},
	]


func _test_unlocks() -> String:
	var p := PlayerProfile.new()
	if not Unlocks.all_open or CardLibrary.unlocked_ids(1).size() != CardLibrary.all_ids().size() - CardLibrary.legendary_ids().size():
		return "tem carta trancada"
	for m: Dictionary in MapCatalog.MAPS:
		if not p.has_map(m["id"]):
			return "mapa trancado: %s" % m["name"]
	if p.powers() != ["master_hand"] or p.has_power("whirlpool"):
		return "poder liberado sem vencer ninguém: %s" % [p.powers()]
	for id: String in CardLibrary.power_ids():
		if id != CardLibrary.FIRST_POWER and Story.owner_of(id) < 0:
			return "ninguém dá o poder %s" % id
	p.story_step = Story.owner_of("whirlpool")
	if p.win_story(p.story_step) != "whirlpool" or not p.has_power("whirlpool") or p.has_power("heist"):
		return "vencer o Seu Zé não deu só o poder dele"
	if p.win_story(p.story_step - 1) != "":
		return "vencer de novo deu o poder outra vez"
	Unlocks.all_open = false
	var locked: bool = not p.has_map("future") and CardLibrary.unlocked_ids(1).size() < CardLibrary.unlocked_ids(99).size()
	Unlocks.all_open = true
	return "" if locked else "a trava da 1.0 deixou de funcionar"


func _test_place_slides() -> String:
	var s := MatchState.create(_two_players())
	for id: int in range(2, 16):
		s.ball(id).pocketed = true
	var at: Vector2 = s.ball(1).pos
	var last := Vector2.INF
	for i: int in 201: # passa 1 cm ao lado do centro da bola, 1 mm por vez
		var p: Vector2 = SimTable.nearest_place(s.balls, at + Vector2(-0.1 + i * 0.001, 0.01))
		if not SimTable.can_place(s.balls, p):
			return "lugar ocupado"
		if last.is_finite() and last.distance_to(p) > 0.008:
			return "pulou %.1f mm" % (last.distance_to(p) * 1000.0)
		last = p
	return ""


func _test_cue_in_hand() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for game: int in 60:
		var s := MatchState.create(_two_players())
		for b: SimBall in s.balls:
			b.pos = Vector2(rng.randf_range(-1.05, 1.05), rng.randf_range(-0.5, 0.5))
		s.is_break = false
		if s.place_cue(Vector2(-0.3, 0.1)):
			return "mexeu na branca sem falta"
		Rules.resolve_shot(s, [])
		if not s.cue_free or s.turn_index != 1 or not s.clone().cue_free:
			return "a falta não deu a branca ao outro"
		for p: Vector2 in [BotPlayer.choose_place(s, 2, rng), BotPlayer.choose_place(s, 0, rng), SimTable.nearest_place(s.balls, Vector2(5, 5)), SimTable.nearest_place(s.balls, s.ball(3).pos)]:
			if p != s.ball(0).pos and not s.place_cue(p):
				return "lugar ruim: %s" % p
		var greedy := ShotParams.new()
		greedy.capture_scale = 1.6
		var alone: Array[SimBall] = [s.ball(0)]
		for e: Dictionary in PhysicsStep.simulate_to_rest(alone, 60, greedy):
			if e["type"] == "pocket":
				return "a branca caiu sozinha em %s" % s.ball(0).pos
		Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1, "speed": 1.0}] as Array[Dictionary])
		if s.cue_free:
			return "continuou na mão depois de uma tacada sem falta"
	return ""


func _test_ball_stops() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.5, 0.0))]
	balls[0].vel = Vector2(0.3, 0.0)
	PhysicsStep.simulate_to_rest(balls)
	if balls[0].is_moving():
		return "ainda se movendo"
	if balls[0].pos.x <= -0.5:
		return "não andou"
	return ""


func _test_head_on_collision() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.3, 0.0)), SimBall.new(1, Vector2(0.0, 0.0))]
	balls[0].vel = Vector2(1.5, 0.0)
	var events: Array[Dictionary] = []
	for i: int in 60:
		PhysicsStep.tick(balls, events)
	if events.is_empty() or events[0]["type"] != "collision":
		return "sem colisão"
	if balls[1].vel.x <= balls[0].vel.x:
		return "a bola 1 devia estar mais rápida que a branca"
	return ""


func _test_cushion_bounce() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(0.5, 0.0))]
	balls[0].vel = Vector2(0.0, 1.5)
	var events := PhysicsStep.simulate_to_rest(balls)
	var bounced := false
	for e: Dictionary in events:
		if e["type"] == "cushion":
			bounced = true
	if not bounced:
		return "não bateu na tabela"
	if absf(balls[0].pos.y) > C.HALF_W:
		return "saiu da mesa"
	return ""


func _test_corner_pocket() -> String:
	var balls: Array[SimBall] = [SimBall.new(1, Vector2(0.6, 0.0))]
	var target: Vector2 = SimTable.pockets()[5]
	balls[0].vel = (target - balls[0].pos).normalized() * 2.0
	var events := PhysicsStep.simulate_to_rest(balls)
	for e: Dictionary in events:
		if e["type"] == "pocket" and int(e["pocket"]) == 5:
			return ""
	return "não caiu (pos final %s)" % balls[0].pos


func _test_side_pocket() -> String:
	var balls: Array[SimBall] = [SimBall.new(1, Vector2(0.0, 0.0))]
	balls[0].vel = Vector2(0.0, 1.2)
	var events := PhysicsStep.simulate_to_rest(balls)
	for e: Dictionary in events:
		if e["type"] == "pocket" and int(e["pocket"]) == 4:
			return ""
	return "não caiu (pos final %s)" % balls[0].pos


func _test_deterministic() -> String:
	var a := MatchState.create(_two_players())
	var b := MatchState.create(_two_players())
	PhysicsStep.strike(a.balls, 0.03, 1.0)
	PhysicsStep.strike(b.balls, 0.03, 1.0)
	PhysicsStep.simulate_to_rest(a.balls)
	PhysicsStep.simulate_to_rest(b.balls)
	for i: int in a.balls.size():
		if a.balls[i].pos != b.balls[i].pos or a.balls[i].pocketed != b.balls[i].pocketed:
			return "bola %d diferente" % i
	return ""


func _test_break_no_overlap() -> String:
	var s := MatchState.create(_two_players())
	PhysicsStep.strike(s.balls, 0.0, 1.0)
	PhysicsStep.simulate_to_rest(s.balls)
	if PhysicsStep.any_moving(s.balls):
		return "não parou"
	for i: int in s.balls.size():
		var a: SimBall = s.balls[i]
		if a.pocketed:
			continue
		if absf(a.pos.x) > C.HALF_L or absf(a.pos.y) > C.HALF_W:
			return "bola %d fora da mesa" % a.id
		for j: int in range(i + 1, s.balls.size()):
			var b: SimBall = s.balls[j]
			if not b.pocketed and a.pos.distance_to(b.pos) < C.BALL_RADIUS * 1.9:
				return "bolas %d e %d sobrepostas" % [a.id, b.id]
	return ""


func _test_scratch_foul() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.ball(0).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 3},
		{"type": "pocket", "ball": 0, "pocket": 0},
	]
	var r := Rules.resolve_shot(s, events)
	if not r["foul"]:
		return "não marcou falta"
	if s.ball(0).pocketed:
		return "branca não voltou"
	if s.turn_index != 1:
		return "vez não passou"
	return ""


func _test_group_assignment() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.ball(10).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 10},
		{"type": "pocket", "ball": 10, "pocket": 2},
	]
	var r := Rules.resolve_shot(s, events)
	if s.side_groups[0] != MatchState.Group.STRIPES or s.side_groups[1] != MatchState.Group.SOLIDS:
		return "grupos errados %s" % [s.side_groups]
	if not r["continue_turn"] or s.turn_index != 0:
		return "devia continuar jogando"
	return ""


func _test_early_eight() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	s.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	s.ball(8).pocketed = true
	var events: Array[Dictionary] = [
		{"type": "collision", "a": 0, "b": 2},
		{"type": "pocket", "ball": 8, "pocket": 2},
	]
	var r := Rules.resolve_shot(s, events)
	if r["game_over"] or r["golden"] != "start" or not GoldenShot.voting(s) or s.golden["loser"] != 0:
		return "devia abrir a votação: %s" % r
	s = MatchState.create(_two_players())
	s.is_break = false
	s.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	for b: SimBall in s.balls:
		b.pocketed = b.id in [0, 1, 2, 3, 4, 5, 6, 7, 8]
	r = Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 8}, {"type": "pocket", "ball": 8, "pocket": 2}, {"type": "pocket", "ball": 0, "pocket": 1}] as Array[Dictionary])
	return "" if r["game_over"] and s.winner_side == 1 else "a 8 com a branca devia perder"


func _test_bot_easy_shot() -> String:
	var s := MatchState.create(_two_players())
	s.is_break = false
	# Só a branca e a bola 1 na mesa, alinhadas com a caçapa do canto
	for b: SimBall in s.balls:
		if b.id != 0 and b.id != 1:
			b.pocketed = true
	s.ball(0).pos = Vector2(0.2, 0.15)
	s.ball(1).pos = Vector2(0.6, 0.3)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var hits: int = 0
	for attempt: int in 5:
		var sim := s.clone()
		var shot := BotPlayer.choose_shot(sim, BotPlayer.Difficulty.HARD, rng)
		PhysicsStep.strike(sim.balls, shot["angle"], shot["power"])
		PhysicsStep.simulate_to_rest(sim.balls)
		if sim.ball(1).pocketed and not sim.ball(0).pocketed:
			hits += 1
	if hits < 4:
		return "acertou só %d de 5" % hits
	return ""


func _test_2v2_turn_order() -> String:
	var players: Array[Dictionary] = [
		{"name": "A1", "side": 0, "is_bot": false, "difficulty": 0},
		{"name": "B1", "side": 1, "is_bot": false, "difficulty": 0},
		{"name": "A2", "side": 0, "is_bot": true, "difficulty": 1},
		{"name": "B2", "side": 1, "is_bot": true, "difficulty": 1},
	]
	var s := MatchState.create(players)
	var order: PackedStringArray = []
	for i: int in 4:
		order.append(s.current_player()["name"])
		s.is_break = false
		Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if ",".join(order) != "A1,B1,A2,B2":
		return "ordem %s" % ",".join(order)
	return ""


func _test_bot_match_ends() -> String:
	var players: Array[Dictionary] = [
		{"name": "A", "side": 0, "is_bot": true, "difficulty": 2},
		{"name": "B", "side": 1, "is_bot": true, "difficulty": 1},
	]
	var s := MatchState.create(players)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var start: int = Time.get_ticks_msec()
	for shot: int in 150:
		var p: Dictionary = s.current_player()
		var choice := BotPlayer.choose_shot(s.clone(), int(p["difficulty"]), rng)
		PhysicsStep.strike(s.balls, choice["angle"], choice["power"])
		var events := PhysicsStep.simulate_to_rest(s.balls)
		Rules.resolve_shot(s, events)
		if s.is_over():
			print("  partida terminou em %d tacadas (%d ms), lado %d venceu" % [s.shot_count, Time.get_ticks_msec() - start, s.winner_side])
			return ""
	return "não terminou em 150 tacadas"


## Branca a 0.4 m da bola 1, tacada reta com o efeito dado.
## Retorna a branca depois de `ticks` (antes da bola 1 voltar da tabela).
func _straight_shot(spin_y: float, power: float = 0.35, ticks: int = C.MAX_SIM_TICKS) -> SimBall:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.4, 0.0)), SimBall.new(1, Vector2(0.0, 0.0))]
	PhysicsStep.strike(balls, 0.0, power, Vector2(0.0, spin_y))
	var events: Array[Dictionary] = []
	for i: int in ticks:
		if not PhysicsStep.tick(balls, events):
			break
	return balls[0]


func _test_slide_to_roll() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.8, 0.0))]
	PhysicsStep.strike(balls, 0.0, 0.4)
	var v0: float = balls[0].vel.length()
	var events: Array[Dictionary] = []
	for i: int in 60:
		PhysicsStep.tick(balls, events)
		if balls[0].spin.is_equal_approx(balls[0].vel):
			var ratio: float = balls[0].vel.length() / v0
			if absf(ratio - 5.0 / 7.0) > 0.03:
				return "rolou a %.2f da velocidade (esperado ~0.71)" % ratio
			return ""
	return "não começou a rolar em 0.5 s"


func _test_stop_shot() -> String:
	var cue := _straight_shot(0.0, 0.6, 60)
	# Bate em x = -2R; deve parar perto daí
	if absf(cue.pos.x - (-C.BALL_RADIUS * 2.0)) > C.BALL_RADIUS * 3.0:
		return "branca parou em x=%.3f, longe do ponto da batida" % cue.pos.x
	return ""


func _test_draw_shot() -> String:
	var cue := _straight_shot(-1.0, 0.6, 60)
	if cue.pos.x > -0.1:
		return "branca não voltou (x=%.3f)" % cue.pos.x
	return ""


func _test_follow_shot() -> String:
	var cue := _straight_shot(1.0, 0.6, 60)
	if cue.pos.x < 0.05:
		return "branca não seguiu (x=%.3f)" % cue.pos.x
	return ""


func _test_side_spin_cushion() -> String:
	# Tacada reta na tabela da direita, com efeito à direita e à esquerda
	var ends: Array[float] = []
	for side: float in [1.0, -1.0]:
		var balls: Array[SimBall] = [SimBall.new(0, Vector2(0.6, 0.0))]
		PhysicsStep.strike(balls, 0.0, 0.4, Vector2(side, 0.0))
		PhysicsStep.simulate_to_rest(balls)
		ends.append(balls[0].pos.y)
	# Indo para +x, a direita do jogador é +y; volta para a direita dele
	if not (ends[0] > 0.03 and ends[1] < -0.03):
		return "saídas y=%.3f (direita) e y=%.3f (esquerda)" % [ends[0], ends[1]]
	return ""


func _test_power_curve() -> String:
	for p: float in [0.1, 0.33, 0.5, 0.9]:
		var back: float = PhysicsStep.power_for_speed(PhysicsStep.speed_for_power(p))
		if absf(back - p) > 0.001:
			return "p=%.2f voltou %.4f" % [p, back]
	return ""


# --- cartas -------------------------------------------------------------------------

## Poucas cartas e pouco giz, só para os testes contarem cada um sem surpresa.
const CALM: Dictionary = {"start_hand": 3, "start_chalk": 1, "chalk_per_turn": 1, "cards_per_turn": 0, "luck": 0.0, "legendary_luck": 0.0, "legendary_after": 0,
	"legendary": 0.0, "power": false, "specials": false}


## Partida com cartas em que o jogador 0 tem exatamente `cards` na mão e giz cheio.
func _card_match(cards: Array[String]) -> MatchState:
	var s := MatchState.create(_two_players())
	var filler: Array[String] = ["long_aim", "long_aim", "long_aim", "long_aim", "long_aim", "long_aim"]
	s.pace = CALM
	CardSystem.setup(s, [filler, filler], [], 5)
	s.is_break = false
	CardSystem.begin_turn(s)
	s.card_slots[0]["hand"] = cards.duplicate()
	s.card_slots[0]["chalk"] = CardSystem.MAX_CHALK
	return s


func _test_cards_load() -> String:
	var ids := CardLibrary.all_ids()
	if ids.size() < 13:
		return "só %d cartas" % ids.size()
	for id: String in ids:
		var c := CardLibrary.get_card(id)
		if c.title == "" or c.description == "" or c.effect == null:
			return "carta %s incompleta" % id
		if FileAccess.file_exists("res://cards/data/%s.tres" % id) == false:
			return "id %s diferente do nome do arquivo" % id
	for o: Dictionary in Opponents.ALL:
		for id: String in o["deck"]:
			if CardLibrary.get_card(id) == null:
				return "%s usa a carta %s, que não existe" % [o["name"], id]
		if not Opponents.TRAITS.has(o["trait"]):
			return "mania %s não existe" % o["trait"]
	return ""


func _test_card_rules() -> String:
	var s := _card_match(["one_eye", "long_aim"])
	if CardSystem.play(s, 1, 0) != "":
		return "jogou carta fora da vez"
	s.card_slots[0]["chalk"] = 1
	if CardSystem.play(s, 0, 0) != "":
		return "usou carta de atrapalhar na própria vez"
	s.turn_index = 1
	if CardSystem.play(s, 0, 0) != "":
		return "jogou sem giz"
	s.card_slots[0]["chalk"] = 3
	if CardSystem.play(s, 0, 0) != "one_eye" or CardSystem.chalk(s, 0) != 1:
		return "não gastou o giz certo"
	if CardSystem.aim_flags(s, 0).has("one_eye") or not CardSystem.aim_flags(s, 1).has("one_eye"):
		return "o olho fechado tinha que ser só do inimigo"
	# Minha tacada não gasta o efeito do inimigo; a dele gasta
	s.turn_index = 0
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if not CardSystem.aim_flags(s, 1).has("one_eye"):
		return "efeito sumiu antes da vez do inimigo"
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if CardSystem.aim_flags(s, 1).has("one_eye"):
		return "efeito não acabou"
	return ""


func _test_card_react() -> String:
	var s := _card_match(["one_eye", "long_aim", "shaky_hand"])
	s.turn_index = 1
	if CardSystem.play(s, 0, 1) != "":
		return "usou carta de ajuda na vez do inimigo"
	if not CardSystem.can_react(s, 0) or CardSystem.play(s, 0, 0) != "one_eye":
		return "não deixou atrapalhar na vez do inimigo"
	if not CardSystem.aim_flags(s, 1).has("one_eye"):
		return "não pegou a tacada que ele está preparando"
	# Bolas rolando: vale para a próxima tacada dele, não para esta
	s.shot_running = true
	if CardSystem.play(s, 0, 1) != "shaky_hand":
		return "não deixou jogar com as bolas rolando"
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if CardSystem.aim_flags(s, 1).has("one_eye") or not CardSystem.aim_flags(s, 1).has("shaky"):
		return "duração errada: %s" % [CardSystem.aim_flags(s, 1)]
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if CardSystem.aim_flags(s, 1).has("shaky"):
		return "efeito não acabou depois da tacada dele"
	# 2v2: na vez do B2, a carta do A1 pega o B2; na vez do A2, também (é o próximo)
	var four: Array[Dictionary] = []
	for i: int in 4:
		four.append({"name": str(i), "side": i % 2, "is_bot": false, "difficulty": 0})
	var m := MatchState.create(four)
	for turn: int in [2, 3]:
		m.turn_index = turn
		if CardSystem.next_enemy(m, 0) != 3:
			return "2v2 na vez do %d acertou o %d" % [turn, CardSystem.next_enemy(m, 0)]
	return ""


func _test_card_pocket_choice() -> String:
	for pocket: int in SimTable.pockets().size():
		var s := _card_match(["blocked_pocket"])
		s.turn_index = 1
		if CardSystem.play(s, 0, 0, 6) != "" or CardSystem.hand(s, 0).size() != 1:
			return "aceitou uma caçapa que não existe"
		CardSystem.play(s, 0, 0, pocket)
		s.turn_index = 0
		if not CardSystem.shot_params(s).blocked_pockets.is_empty():
			return "fechou a caçapa para quem jogou a carta"
		Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
		CardSystem.begin_turn(s)
		if CardSystem.shot_params(s).blocked_pockets != [pocket]:
			return "escolheu %d, fechou %s" % [pocket, CardSystem.shot_params(s).blocked_pockets]
	return ""


func _test_card_guide() -> String:
	var s := _card_match(["long_aim"])
	if CardSystem.aim_flags(s, 0).has("guide"):
		return "tracejado sem carta"
	CardSystem.play(s, 0, 0)
	return "" if int(CardSystem.aim_flags(s, 0).get("guide", 0)) == 2 else "sem tracejado"


func _test_card_inverted() -> String:
	var s := _card_match(["inverted_cue"])
	s.one_screen = true # lado a lado: vale na própria vez, para a próxima do outro
	CardSystem.play(s, 0, 0)
	if CardSystem.resolve_intent(s, 0.0, 0.2, Vector2.ZERO)["power"] != 0.2:
		return "mexeu na minha tacada"
	s.turn_index = 1
	var weak: float = CardSystem.resolve_intent(s, 0.0, 0.2, Vector2.ZERO)["power"]
	var strong: float = CardSystem.resolve_intent(s, 0.0, 1.0, Vector2.ZERO)["power"]
	return "" if weak > 0.8 and strong < 0.2 else "fraca=%.2f forte=%.2f" % [weak, strong]


func _test_card_blocked_pocket() -> String:
	# Bola que cairia no canto e no meio agora volta da tampa
	for pocket: int in [5, 4]:
		var target: Vector2 = SimTable.pockets()[pocket]
		var start := Vector2(0.6, 0.0) if pocket == 5 else Vector2.ZERO
		for blocked: bool in [false, true]:
			var ball := SimBall.new(1, start)
			ball.vel = (target - start).normalized() * 2.0
			var balls: Array[SimBall] = [ball]
			var p := ShotParams.new()
			if blocked:
				p.blocked_pockets.append(pocket)
			var fell_here := false
			for e: Dictionary in PhysicsStep.simulate_to_rest(balls, C.MAX_SIM_TICKS, p):
				if e["type"] == "pocket" and int(e["pocket"]) == pocket:
					fell_here = true
			if fell_here == blocked:
				return "caçapa %d fechada=%s, caiu=%s" % [pocket, blocked, fell_here]
			if absf(ball.pos.x) > C.HALF_L + 0.05 or absf(ball.pos.y) > C.HALF_W + 0.05:
				return "bola saiu da mesa"
	return ""


func _test_card_physics() -> String:
	# Gelo anda mais longe, bola explosiva espalha, caçapa gulosa engole
	var dist: Array[float] = []
	for scale: float in [1.0, 0.3]:
		var balls: Array[SimBall] = [SimBall.new(0, Vector2(-1.0, 0.0))]
		balls[0].vel = Vector2(0.4, 0.0)
		var p := ShotParams.new()
		p.friction_scale = scale
		PhysicsStep.simulate_to_rest(balls, C.MAX_SIM_TICKS, p)
		dist.append(balls[0].pos.x)
	if dist[1] <= dist[0] + 0.1:
		return "gelo não deslizou mais (%s)" % [dist]
	var s := _card_match(["explosive_ball"])
	CardSystem.play(s, 0, 0)
	var bomb: Array[SimBall] = [SimBall.new(0, Vector2(-0.3, 0.0)), SimBall.new(1, Vector2.ZERO), SimBall.new(2, Vector2(0.0, 0.2))]
	PhysicsStep.strike(bomb, 0.0, 0.4)
	var explosions: int = 0
	for e: Dictionary in PhysicsStep.simulate_to_rest(bomb, C.MAX_SIM_TICKS, CardSystem.shot_params(s)):
		explosions += 1 if e["type"] == "explosion" else 0
	if explosions != 1 or bomb[2].pos.distance_to(Vector2(0.0, 0.2)) < 0.05:
		return "explosões=%d, bola 2 em %s" % [explosions, bomb[2].pos]
	return ""


func _test_card_results() -> String:
	var s := _card_match(["double_shot"])
	CardSystem.play(s, 0, 0)
	if not Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])["continue_turn"] or s.turn_index != 0:
		return "tacada dupla não deu outra tacada"
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}])
	if s.turn_index != 1:
		return "tacada dupla valeu duas vezes"
	s = _card_match(["bribed_referee"])
	CardSystem.play(s, 0, 0)
	var r := Rules.resolve_shot(s, [])
	if r["foul"] or s.turn_index != 0:
		return "juiz comprado não perdoou"
	return ""


func _test_card_draws() -> String:
	var s := _card_match(["light_fingers", "card_up_sleeve"])
	var theirs: int = CardSystem.hand(s, 1).size()
	CardSystem.play(s, 0, 0)
	if CardSystem.stealing_from(s, 0) != 1 or CardSystem.hand(s, 1).size() != theirs:
		return "roubou sem deixar escolher"
	if CardSystem.steal(s, 0, "ice_table") != "" or CardSystem.stealing_from(s, 0) != 1:
		return "roubou uma carta que o inimigo não tem"
	if CardSystem.steal(s, 0, "long_aim") != "long_aim" or CardSystem.stealing_from(s, 0) != -1:
		return "não roubou a escolhida"
	if CardSystem.hand(s, 1).size() != theirs - 1 or CardSystem.hand(s, 0).size() != 2:
		return "não roubou"
	CardSystem.play(s, 0, 0)
	if CardSystem.hand(s, 0).size() != 3:
		return "não comprou 2"
	# Encaçapar bola sua dá carta
	s.ball(1).pocketed = true
	Rules.resolve_shot(s, [{"type": "collision", "a": 0, "b": 1}, {"type": "pocket", "ball": 1, "pocket": 0}])
	if CardSystem.hand(s, 0).size() != 4:
		return "encaçapou e não ganhou carta"
	return ""


func _test_clone_isolated() -> String:
	var s := _card_match(["long_aim"])
	var c := s.clone()
	CardSystem.play(c, 0, 0)
	if CardSystem.hand(s, 0).size() != 1 or not s.modifiers.is_empty():
		return "a cópia mexeu no original"
	return ""


# --- jornada --------------------------------------------------------------------------

func _test_small_racks() -> String:
	for n: int in [2, 3, 4, 5, 7]:
		var s := MatchState.create(_two_players(), n)
		if s.balls.size() != n * 2 + 2 or s.ball(8) == null:
			return "mesa de %d com %d bolas" % [n, s.balls.size()]
		if s.remaining_in_group(MatchState.Group.SOLIDS) != n or s.remaining_in_group(MatchState.Group.STRIPES) != n:
			return "grupos errados com %d" % n
	return ""


func _test_run_full() -> String:
	var r := RunState.create(11, 7)
	var guard: int = 0
	while not r.is_over() and guard < 60:
		guard += 1
		# Salva e carrega a cada passo: tem que continuar igual
		var copy := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
		if copy == null or JSON.stringify(copy.to_dict()) != JSON.stringify(r.to_dict()):
			return "salvar e carregar mudou a jornada no passo %d" % guard
		r = copy
		match r.step:
			RunState.Step.ROUTE:
				if r.routes.size() != (1 if r.is_boss_stage() else 2):
					return "caminhos errados na partida %d" % r.stage
				r.choose_route(r.routes.size() - 1)
				r.report_result(true)
			RunState.Step.CARD_REWARD:
				if r.offers.size() != 3:
					return "ofereceu %d cartas" % r.offers.size()
				r.take_card(0)
			RunState.Step.AMULET_REWARD:
				r.take_amulet(0)
	if r.step != RunState.Step.WON or r.wins != 9 or r.amulets.size() != 2:
		return "passo %d, %d vitórias, %d amuletos" % [r.step, r.wins, r.amulets.size()]
	if r.deck.size() != RunState.START_DECK.size() + 8:
		return "baralho com %d cartas" % r.deck.size()
	return ""


func _test_run_loss_and_shop() -> String:
	var r := RunState.create(3, 1)
	r.chips = 200
	var size: int = r.deck.size()
	if not r.buy_card(0) or r.deck.size() != size + 1 or not r.heal() or not r.remove_card("long_aim"):
		return "loja não funcionou"
	r.chips = 0
	if r.buy_card(0) or r.heal() or r.remove_card("long_aim"):
		return "comprou sem fichas"
	r.lives = 2
	for i: int in 2:
		r.choose_route(0)
		r.report_result(false)
	return "" if r.step == RunState.Step.LOST else "não acabou sem vidas"


## Salvo de versões sem o campo "campaign": é a Jornada, no mesmo ponto.
func _test_run_old_save() -> String:
	var r := RunState.create(5, 7)
	r.stage = 4
	var d := r.to_dict()
	d.erase("campaign")
	var old := RunState.from_dict(d)
	if old == null or old.campaign != "jornada" or old.act() != 1 or old.map_id() != "beach" or old.balls_per_group() != 4:
		return "a jornada salva mudou de lugar"
	d["campaign"] = "nao_existe"
	return "" if RunState.from_dict(d) == null else "aceitou uma campanha que não existe"


## Uma campanha só de dados, com 5 capítulos, roda do começo ao fim sem mexer no RunState.
func _test_story() -> String:
	if Story.ACTS.size() != 5 or Story.total() != 20:
		return "são %d atos e %d confrontos" % [Story.ACTS.size(), Story.total()]
	var p := PlayerProfile.new()
	var met: Dictionary = {}
	for i: int in Story.total():
		var f: Dictionary = Story.fight(i)
		var looks: Array[Dictionary] = []
		var players: Array[Dictionary] = Story.players(i, p, looks)
		if players.size() != (4 if f["rivals"].size() == 2 else 2) or looks.size() != players.size():
			return "confronto %d com %d jogadores" % [i, players.size()]
		if MatchState.create(players, int(f["balls"])).balls.size() != int(f["balls"]) * 2 + 2:
			return "mesa errada no confronto %d" % i
		for id: String in f["rivals"]:
			met[id] = true
		for line: Array in f["before"] + f["after"] + f.get("lose", []):
			if not (line[0] in ["", Story.YOU] or Story.PEOPLE.has(line[0])) or line[1] == "":
				return "fala errada no confronto %d: %s" % [i, line]
			if line.size() > 2 and line[2] != "" and not Story.SCENES.has(line[2]):
				return "cena que não existe no confronto %d: %s" % [i, line[2]]
		if f.has("power") and not CardLibrary.is_power(f["power"]):
			return "poder que não existe: %s" % f["power"]
		if not (MapCatalog.MAPS + MapCatalog.STORY_MAPS).any(func(m: Dictionary) -> bool: return m["id"] == Story.act_of(i)["map"]):
			return "cenário que não existe no confronto %d" % i
	for act: Dictionary in Story.ACTS:
		for line: Array in act.get("intro", []) + act.get("outro", []):
			if not (line[0] in ["", Story.YOU] or Story.PEOPLE.has(line[0])) or line[1] == "" or (line.size() > 2 and line[2] != "" and not Story.SCENES.has(line[2])):
				return "fala errada na abertura ou no fecho do ato: %s" % [line]
	for a: int in Story.OPEN_ACTS:
		if (Story.ACTS[a]["spots"] as Array).size() != (Story.ACTS[a]["fights"] as Array).size() + 1:
			return "ato %d aberto sem lugar no mapa para todos" % a
	if met.size() != Story.PEOPLE.size():
		return "tem personagem sem confronto"
	# O mapa só anda na ordem; o poder do chefe vem uma vez
	p.win_story(5)
	if p.story_step != 0:
		return "pulou confrontos"
	for i: int in 4:
		var prize: String = p.win_story(i)
		if prize != ("whirlpool" if i == 3 else ""):
			return "prêmio errado no confronto %d: %s" % [i, prize]
	return "" if p.story_step == 4 and p.win_story(3) == "" and p.story_step == 4 else "o progresso não andou certo"


func _test_campaign() -> String:
	var before: Array[Dictionary] = Opponents.ALL.duplicate()
	var chapters: Array = []
	for c: int in 5:
		chapters.append({"name": "Cap %d" % c, "map": "neon", "balls": [2, 3, 4].slice(0, 1 + c % 3)})
		for level: int in 3:
			Opponents.ALL.append({"id": "t%d_%d" % [c, level], "name": "T", "look": 0, "campaign": "teste", "act": c, "level": level, "difficulty": 0, "trait": "none", "deck": ["long_aim"]})
	Campaign.ALL["teste"] = {"title": "Teste", "chapters": chapters}
	var r := RunState.create(2, 7, "teste")
	var bosses: int = 0
	var problem: String = ""
	while not r.is_over() and problem == "":
		match r.step:
			RunState.Step.ROUTE:
				r = RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
				for id: String in r.routes:
					if not id.begins_with("t%d_" % r.act()):
						problem = "%s apareceu no capítulo %d" % [id, r.act()]
				bosses += 1 if r.is_boss_stage() else 0
				r.choose_route(0)
				r.report_result(true)
			RunState.Step.CARD_REWARD:
				r.take_card(0)
			RunState.Step.AMULET_REWARD:
				r.take_amulet(0)
	Campaign.ALL.erase("teste")
	Opponents.ALL = before
	if problem != "":
		return problem
	if r.step != RunState.Step.WON or r.wins != 9 or bosses != 5:
		return "%d vitórias e %d chefes" % [r.wins, bosses]
	return ""


func _test_card_pace() -> String:
	for pace: Dictionary in [CALM, CardPace.CHAOS]:
		var s := MatchState.create(_two_players())
		s.pace = pace.merged({"legendary": 0.0}, true)
		CardSystem.setup(s, [CardLibrary.all_ids(), CardLibrary.all_ids()], [], 1)
		var cards: int = CardSystem.hand(s, 0).size()
		var chalk: int = CardSystem.chalk(s, 0)
		s.card_slots[0]["played"] = true # a primeira vez de cada um não dá carta
		CardSystem.begin_turn(s)
		CardSystem.begin_turn(s) # a mesma vez não paga duas vezes
		if cards != int(pace["start_hand"]) or CardSystem.hand(s, 0).size() - cards != int(pace["cards_per_turn"]):
			return "cartas erradas em %s" % pace
		if CardSystem.chalk(s, 0) - chalk != int(pace["chalk_per_turn"]) or s.clone().pace != s.pace:
			return "giz errado em %s" % pace
	return ""


## Bots jogam a jornada inteira com cartas: nenhuma partida pode travar.
func _test_card_bot_matches() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var played_ids: Dictionary = {}
	var attacks: int = 0
	var start: int = Time.get_ticks_msec()
	for o: Dictionary in Opponents.ALL:
		var r := RunState.create(1, 7)
		r.stage = int(o["act"]) * 3 + int(o["level"])
		r.deck = CardLibrary.all_ids()
		r.current_opponent = o["id"]
		var players := _two_players()
		for p: Dictionary in players:
			p["is_bot"] = true
		var s := MatchState.create(players, r.balls_per_group())
		r.setup_match(s, 9)
		var shots: int = 0
		while not s.is_over() and shots < 150:
			shots += 1
			CardSystem.begin_turn(s)
			for play: Dictionary in CardSystem.bot_play(s, 2, rng):
				played_ids[play["id"]] = true
			for a: Dictionary in CardSystem.bots_react(s, 2, rng):
				if a["id"] == "" or int(a["player"]) == s.turn_index:
					return "bot atrapalhou errado: %s" % a
				played_ids[a["id"]] = true
				attacks += 1
			var c := BotPlayer.choose_shot(s.clone(), 1, rng)
			var shot := CardSystem.resolve_intent(s, c["angle"], c["power"], Vector2.ZERO)
			PhysicsStep.strike(s.balls, shot["angle"], shot["power"], shot["spin"])
			var events := PhysicsStep.simulate_to_rest(s.balls, C.MAX_SIM_TICKS, CardSystem.shot_params(s))
			for b: SimBall in s.balls:
				if not b.pocketed and (absf(b.pos.x) > C.HALF_L + 0.06 or absf(b.pos.y) > C.HALF_W + 0.06):
					return "bola %d fora da mesa contra %s" % [b.id, o["name"]]
			Rules.resolve_shot(s, events)
			if GoldenShot.voting(s):
				for i: int in 2:
					GoldenShot.vote(s, i, GoldenShot.bot_vote(s, i, rng))
				GoldenShot.close_vote(s, rng)
			if GoldenShot.shooting(s):
				GoldenShot.place(s)
		if not s.is_over():
			return "partida contra %s não terminou" % o["name"]
	print("  %d partidas com cartas em %d ms, %d cartas diferentes usadas, %d para atrapalhar" % [Opponents.ALL.size(), Time.get_ticks_msec() - start, played_ids.size(), attacks])
	if played_ids.size() < 18:
		return "bots só usaram %s" % [played_ids.keys()]
	return ""


## O tracejado (feito de uma vez ou aos poucos) bate com a tacada real.
func _test_shot_preview() -> String:
	for i: int in 12:
		var s := MatchState.create(_two_players(), 4)
		var angle: float = -0.12 + i * 0.02
		var whole := ShotPreview.trace(s, angle, 0.6, Vector2(0.2, -0.3), 2)
		var parts := ShotPreview.new(s, angle, 0.6, Vector2(0.2, -0.3), 2)
		var pieces: int = 1
		while not parts.advance(50):
			pieces += 1
		if parts.result() != whole:
			return "aos poucos deu diferente no ângulo %.2f" % angle
		if pieces < 2:
			return "não dividiu a conta"
		if s.ball(0).pos != SimTable.head_spot():
			return "o tracejado mexeu na mesa"
		var balls: Array[SimBall] = s.balls
		PhysicsStep.strike(balls, angle, 0.6, Vector2(0.2, -0.3))
		var events: Array[Dictionary] = []
		var path: PackedVector2Array = parts.cue_path # o desenho troca as curvas por retas
		for t: int in range(1, path.size()):
			PhysicsStep.tick(balls, events)
			if not s.ball(0).pocketed and path[t] != s.ball(0).pos:
				return "caminho da branca diferente no tick %d" % t
	return ""


## Pedido do dono: o tracejado não faz curva. Entre uma batida e outra ele é uma reta, e as batidas e
## o fim são os da tacada de verdade.
func _test_straight_guide() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i: int in 60:
		var s := MatchState.create(_two_players(), 4)
		s.is_break = false
		for b: SimBall in s.balls:
			b.pos = Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.45, 0.45)) if b.id != 0 else Vector2(-0.6, 0.0)
			b.pocketed = b.id > 5
		var angle: float = (s.ball(1).pos - s.ball(0).pos).angle() + rng.randf_range(-0.05, 0.05)
		var spin := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		for level: int in [2, ShotPreview.WHOLE]:
			var p := ShotPreview.new(s, angle, rng.randf_range(0.2, 1.0), spin, level)
			p.advance()
			var line: PackedVector2Array = p.result()["cue"]
			var corners: Array = p.get("_corners").get(0, [])
			if line.size() != p.cue_path.size() or line[-1] != p.cue_path[-1]:
				return "o fim da linha mudou de lugar"
			for k: int in range(1, line.size() - 1):
				if k in corners:
					if line[k] != p.cue_path[k]:
						return "a batida mudou de lugar"
				elif line[k].distance_to(line[k - 1]) > 0.0001 and line[k + 1].distance_to(line[k]) > 0.0001 \
						and line[k - 1].direction_to(line[k]).dot(line[k].direction_to(line[k + 1])) < 0.999:
					return "fez curva no ponto %d (nível %d)" % [k, level]
	return ""


func _test_jump_over() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.6, 0.0)), SimBall.new(1, Vector2(-0.3, 0.0))]
	PhysicsStep.strike(balls, 0.0, 0.85, Vector2.ZERO, C.MAX_ELEVATION)
	if balls[0].vz <= 0.0:
		return "a branca não saiu do pano"
	# Só o voo e a queda (depois ela ainda volta da tabela e pode bater nela)
	var events: Array[Dictionary] = PhysicsStep.simulate_to_rest(balls, 90)
	for e: Dictionary in events:
		if e["type"] == "collision":
			return "bateu na bola do meio (%s)" % str(e)
	if balls[1].pos != Vector2(-0.3, 0.0):
		return "a bola do meio se mexeu"
	if balls[0].z != 0.0 or balls[0].vz != 0.0:
		return "a branca não assentou"
	if balls[0].pos.x < -0.25:
		return "a branca não passou da bola"
	var landed: bool = false
	for e: Dictionary in events:
		if e["type"] == "land":
			landed = true
	return "" if landed else "não registrou a queda no pano"


func _test_no_jump_when_soft() -> String:
	var balls: Array[SimBall] = [SimBall.new(0, Vector2(-0.6, 0.0)), SimBall.new(1, Vector2(-0.3, 0.0))]
	PhysicsStep.strike(balls, 0.0, 0.3, Vector2.ZERO, C.MAX_ELEVATION)
	if balls[0].vz != 0.0:
		return "pulou com tacada fraca"
	var events: Array[Dictionary] = PhysicsStep.simulate_to_rest(balls)
	for e: Dictionary in events:
		if e["type"] == "collision":
			return ""
	return "deveria bater na bola da frente"


func _test_jump_preview() -> String:
	var s := MatchState.new()
	s.balls = [SimBall.new(0, Vector2(-0.6, 0.0)), SimBall.new(1, Vector2(-0.3, 0.0))]
	var flat: Dictionary = ShotPreview.trace(s, 0.0, 0.85, Vector2.ZERO, 2)
	var jump: Dictionary = ShotPreview.trace(s, 0.0, 0.85, Vector2.ZERO, 2, C.MAX_ELEVATION)
	var top: float = 0.0
	for z: float in jump["cue_z"]:
		top = maxf(top, z)
	if top < C.BALL_RADIUS * 2.0:
		return "pulo baixo demais no tracejado (%.3f)" % top
	if flat["hit"] == null:
		return "sem pulo deveria bater na bola"
	if jump["hit"] != null and (jump["hit"] as Vector2).x < -0.3:
		return "com pulo não deveria bater na bola do meio"
	return ""
