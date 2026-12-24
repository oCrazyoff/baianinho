extends SceneTree
## Ferramenta de desenvolvimento: abre o jogo, passa pelas telas e salva prints em user://.
## Rodar (sem --headless): Godot --path . --script res://tests/screenshot.gd
## Usa um perfil só na memória: não mexe no progresso salvo.

var _main: Node
var _hud: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://shot_%s.png" % shot)
	print("salvo ", shot)


func _give(cards: Array[String]) -> void:
	var s: MatchState = _main.get("state")
	s.card_slots[0]["hand"] = cards
	s.card_slots[0]["chalk"] = 5
	_main.call("_refresh_cards")


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_hud = _main.get("_hud")
	var profile: PlayerProfile = _main.get("profile")
	profile.level = 2
	profile.coins = 340
	_hud.call("refresh_profile")
	await _save("lobby")
	_hud.call("_open_modes")
	await _wait(0.3)
	await _save("modes")
	_hud.call("_open_solo")
	await _wait(0.3)
	await _save("solo")
	_hud.open_room("cup")
	await _wait(0.5)
	await _save("room_cup")
	_hud.open_room("2v2_bots")
	await _wait(0.5)
	await _save("room")
	_hud.get("_room").visible = false
	_hud.call("_open_customize")
	await _wait(0.4)
	await _save("customize")
	_hud.get("_custom").visible = false
	_hud.call("_open_settings")
	await _wait(0.2)
	await _save("settings")
	_hud.get("_settings").visible = false
	_hud.get("deck_screen").open()
	await _wait(0.3)
	await _save("collection")
	_hud.get("deck_screen").close()

	# Jornada: caminho, prêmio, amuleto
	_main.call("_on_run_requested", true)
	await _wait(1.2)
	await _save("run_route")
	var run: RunState = _main.get("_run")
	run.choose_route(1)
	run.report_result(true)
	_main.call("_open_run")
	await _wait(0.5)
	await _save("run_reward")
	run.take_card(0)
	for i: int in 2:
		run.choose_route(0)
		run.report_result(true)
		run.take_card(0)
	_main.call("_open_run")
	await _wait(0.5)
	await _save("run_amulet")
	run.take_amulet(0)
	run.chips = 60
	_main.call("_open_run")
	await _wait(1.0)
	await _save("run_beach")

	# Partida na praia com cartas
	_main.call("_start_run_match", 0)
	await _wait(2.5)
	var hand: Array[String] = ["long_aim", "inverted_cue", "greedy_pockets", "explosive_ball", "one_eye"]
	_give(hand)
	(_main.get("state") as MatchState).is_break = false
	await _wait(0.6)
	await _save("match_hand")
	_hud.get("_hand").set("_selected", 1)
	await _wait(0.4)
	await _save("match_card_info")
	_hud.call("set_paused", true)
	await _wait(0.4)
	await _save("pause")
	print("pausado: ", paused)
	_hud.call("set_paused", false)
	for i: int in 4:
		_main.call("_on_card_play", 0)
		(_main.get("state") as MatchState).card_slots[0]["chalk"] = 5
	_main.call("_refresh_cards")
	await _wait(0.8)
	await _save("match_guide")
	_main.get("_aim").call("set_external_power", 0.75)
	await _wait(0.3)
	_main.get("_aim").call("release_power")
	await _wait(0.45)
	await _save("explosion")
	await _wait(1.2)
	await _save("rolling")

	# Efeitos do inimigo em cima de mim, em cada mapa
	profile.bought_maps = ["beach", "cabin", "future"]
	var tests: Dictionary = {"cabin": ["blocked_pocket"], "future": ["ice_table"], "beach": ["one_eye"], "neon": ["inverted_cue", "greedy_pockets"]}
	for map_id: String in tests:
		_main.call("_back_to_menu")
		profile.map = map_id
		_main.call("_set_map", map_id)
		await _wait(1.6)
		await _save("lobby_" + map_id)
		_main.call("_start_match", "vs_bot", 1)
		await _wait(2.6)
		var s: MatchState = _main.get("state")
		s.is_break = false
		for id: String in tests[map_id]:
			CardSystem.add_modifier(s, id, 0, 1)
		CardSystem.begin_turn(s)
		_main.call("_refresh_cards")
		await _wait(1.0)
		await _save("effects_" + map_id)
		_main.get("_aim").call("set_external_power", 0.9)
		_main.get("_aim").call("release_power")
		await _wait(2.4)
		_main.call("_toggle_view")
		await _wait(1.3)
		await _save("free_" + map_id)
		_main.set("watch_mode", "top")
	var shown: Array[String] = ["inverted_cue", "one_eye"]
	_hud.call("announce_cards", "Rubi Neon usou", shown)
	await _wait(0.9)
	await _save("announce")

	# Meio de jogo: grupos definidos, vez do bot com tempo para atrapalhar e a escolha da caçapa
	var m: MatchState = _main.get("state")
	m.side_groups = [MatchState.Group.STRIPES, MatchState.Group.SOLIDS]
	for id: int in [2, 5, 9, 12, 14]:
		m.ball(id).pocketed = true
	m.is_break = false
	m.turn_index = 1
	m.turn_started = false
	m.modifiers.clear()
	var attacks: Array[String] = ["blocked_pocket", "long_aim", "shaky_hand"]
	_main.get("_table").sync_balls(m.balls)
	_main.call("_begin_turn")
	_give(attacks)
	await _wait(1.2)
	await _save("react")
	_main.call("_on_card_play", 0)
	await _wait(1.4)
	await _save("pick_pocket")
	_main.call("_on_pocket_picked", 2)
	await _wait(1.0)
	await _save("react_played")

	# Ganhar carta de verdade: bola 1 na boca da caçapa, tacada reta
	_main.call("_back_to_menu")
	_main.call("_start_match", "vs_bot", 0)
	await _wait(2.5)
	var w: MatchState = _main.get("state")
	w.is_break = false
	var corner: Vector2 = SimTable.pocket_aim_point(5)
	var dir := Vector2(1, 1).normalized()
	w.ball(1).pos = corner - dir * 0.1
	w.ball(0).pos = corner - dir * 0.5
	_main.set("_spin", Vector2(0, -0.7)) # puxe, para a branca não cair junto
	_main.call("_on_shot_requested", dir.angle(), 0.35)
	await _wait(2.6)
	await _save("card_won")
	print("mão depois da bola: ", CardSystem.hand(w, 0).size())
	_hud.call("show_game_over", "Encaçapou a 8!\nJogador venceu!\nPlacar: 7 a 3\n" + String(_main.call("_give_rewards", true)), true)
	await _wait(0.4)
	await _save("game_over")
	quit()
