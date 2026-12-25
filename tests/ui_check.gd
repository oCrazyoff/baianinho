extends SceneTree
## Ferramenta de desenvolvimento: fotografa todas as telas da interface, para conferir de uma vez se
## seguem o guia (docs/concept/ui_guide.png), e avisa o que sai da tela. Prints em user://ui_*.png.
##   Godot --path . --fixed-fps 60 --script res://tests/ui_check.gd [-- --part=menu|custom|online|cards|match|end] [--tag=largo]
## Rode também com --resolution 1600x720, a tela de um celular. Não mexe no progresso salvo.
## Enquanto espera, não desenha (sem placa de vídeo, é o 3D que pesa). Precisa do --fixed-fps.

var _main: Node
var _hud: Hud
var _part: String = ""
var _tag: String = ""
var _failed: int = 0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--part="):
			_part = a.trim_prefix("--part=")
		elif a.begins_with("--tag="):
			_tag = a.trim_prefix("--tag=") + "_"
	_go()


func _wait(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	await create_timer(seconds).timeout
	RenderingServer.render_loop_enabled = true


func _save(shot: String, seconds: float = 0.5) -> void:
	await _wait(seconds)
	for i: int in 5:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://ui_%s%s.png" % [_tag, shot])
	_look(_hud.get("_root"), shot, root.get_visible_rect().grow(2.0))
	print("salvo ", shot)


## Painel ou botão à vista que passa da borda da tela.
func _look(c: Control, shot: String, screen: Rect2) -> void:
	if not c.visible or c.modulate.a < 0.1 or c is ScrollContainer or c is HandView or c is CardFlights:
		return
	if (c is PanelContainer or c is Button) and c.size.x > 1.0 and not screen.encloses(c.get_global_rect()):
		print("ERRO %s: %s sai da tela, %s" % [shot, c.get_path().get_concatenated_names().right(70), c.get_global_rect()])
		_failed += 1
	for child: Node in c.get_children():
		if child is Control:
			_look(child as Control, shot, screen)


func _on(part: String) -> bool:
	return _part == "" or _part == part


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_hud = _main.get("_hud")
	var p: PlayerProfile = _main.get("profile")
	p.name = "Walysson"
	p.level = 8
	p.xp = 40
	p.coins = 530
	p.story_step = 5
	p.cards_seen = 4
	_hud.refresh_profile()
	_hud.refresh_modes()
	Titles.collect(p) # sem os avisos de conquista por cima das fotos
	if _on("menu"):
		await _menu()
	if _on("custom"):
		await _custom(p)
	if _on("online"):
		await _online()
	if _on("cards"):
		await _cards(p)
	if _on("match"):
		await _match()
	if _on("end"):
		await _end()
	print("UI OK" if _failed == 0 else "%d coisas fora da tela" % _failed)
	quit(mini(_failed, 1))


func _menu() -> void:
	await _save("menu", 1.0)
	_hud.toast("Salão Futurista é seu!", "good")
	await _save("aviso_bom", 0.1)
	_hud.toast("Chalé: chegue ao nível 5 ou junte 600 moedas", "bad")
	await _save("aviso_ruim", 0.1)
	_hud.toast("Em breve!")
	await _save("aviso_info", 0.1)
	await _wait(3.0)
	_hud.call("_open_modes")
	await _save("jogar")
	_hud.call("_open_solo")
	await _save("solo")
	for mode: String in ["2v2_bots", "cup"]:
		_hud.open_room(mode)
		await _save("sala_" + mode)
	_hud.get("_room").visible = false
	_hud.call("_open_settings")
	await _save("configuracoes")
	_hud.get("_settings").visible = false
	_hud.confirm("Comprar Praia por 300 moedas? Ele também libera de graça no nível 3.", "Comprar", func() -> void: pass, "Agora não")
	await _save("pergunta")
	(_hud.get("_asking") as Control).queue_free()
	_hud.set("_asking", null)
	_hud.update_notice.set_version("0.27.0")
	_hud.update_notice.refresh(true, false, 0.0, 0.0)
	await _save("versao_nova", 0.1)
	_hud.update_notice.visible = false


func _custom(p: PlayerProfile) -> void:
	_hud.call("_open_customize")
	for i: int in 5:
		_hud.call("_show_custom_page", i)
		await _wait(0.5)
		RenderingServer.render_loop_enabled = true
		for f: int in 90: # as fotos dos quadros saem uma por quadro
			await process_frame
		await _save("personalizar_%d" % (i + 1))
	_hud.get("_custom").visible = false
	for i: int in 3:
		_hud.open_shop(i)
		for f: int in 90:
			await process_frame
		await _save("loja_%d" % (i + 1))
	_hud.shop.call("_ask_buy")
	await _save("loja_comprar")
	_hud.shop.close()
	_hud.shop.close()
	for tab: int in 3:
		_hud.profile_screen.open()
		_hud.profile_screen.call("_open_tab", tab)
		await _save("perfil_%d" % (tab + 1))
	_hud.profile_screen.close()
	p.title = ""


func _online() -> void:
	var o: OnlineScreen = _hud.online_screen
	o.open()
	await _save("online")
	o.open("Essa sala está cheia")
	o.call("_type", "AB2")
	await _save("online_erro")
	o.show_waiting("Entrando na sala...")
	await _save("online_espera")
	o.asked_name = true
	var people: Array = []
	for i: int in 4:
		people.append({"name": ["Walysson", "Cuzin", "Rubi", "Bot"][i], "seat": [1, 2, 3, 0][i], "level": 8 - i, "character": i, "outfit": {}, "online": true, "deck_ok": i != 1, "title": ""})
	for host: bool in [true, false]:
		o.show_room({"players": people, "host": host, "you": 0 if host else 1, "cup": false, "cards": true, "map": "neon", "difficulty": 1, "balls": 7}, "AB2CD")
		await _save("online_sala_" + ("dono" if host else "convidado"))
	o.close()


func _cards(_p: PlayerProfile) -> void:
	_hud.deck_screen.open(false, true)
	await _save("deck")
	_hud.get("_power_picker").open()
	await _save("poder")
	_hud.get("_power_picker").close()
	_hud.deck_screen.close()
	_hud.story_requested.emit()
	await _wait(1.0)
	if _hud.dialogue.visible:
		await _save("conversa", 1.5)
		_hud.dialogue.skip_all()
	await _save("cartas_novas", 2.0)
	(_hud.story_map.get("_news") as Control).visible = false
	await _save("mapa")
	if _hud.dialogue.visible:
		_hud.dialogue.skip_all()
	_hud.dialogue.open([["cleide", "Vi o corte do Kyle. Você lê bem a mesa, mas aguenta relógio?"]], "cleide", _main.get("profile"))
	await _save("conversa_2", 2.5)
	_hud.dialogue.skip_all()
	_main.call("_back_to_menu")


func _match() -> void:
	(_main.get("profile") as PlayerProfile).cards_on = true
	for mode: String in ["vs_bot", "2v2_bots"]:
		_main.call("_start_match", mode, 1)
		await _wait(6.0) # os avisos do começo passam
		var s: MatchState = _main.get("state")
		s.is_break = false
		s.modifiers.clear()
		s.side_groups = [MatchState.Group.STRIPES, MatchState.Group.SOLIDS]
		var hand: Array[String] = ["long_aim", "turbo", "greedy_pockets", "explosive_ball"]
		s.card_slots[0]["hand"] = hand
		s.card_slots[0]["chalk"] = 4
		_main.call("_refresh_cards")
		await _save("partida_" + mode, 2.0)
		_hud.get("_hand").set("_selected", 1)
		await _save("partida_carta_" + mode)
		_hud.get("_hand").set("_selected", -1)
		if mode == "vs_bot":
			s.card_slots[0]["charge"] = 100
			_main.call("_refresh_cards")
			await _save("partida_poder", 4.0)
			_hud.set_message("Boa! Joga de novo.")
			await _save("partida_mensagem")
			_hud.show_turn_banner("SUA VEZ!", "Você joga com as listradas", 0, true)
			await _save("faixa_sua", 0.4)
			await _wait(2.0)
			_hud.show_turn_banner("VEZ DE RUBI", "Lisas", 1, false)
			await _save("faixa_outro", 0.4)
			await _wait(2.0)
			_hud.set_paused(true)
			await _save("pausa")
			_hud.set_paused(false)
	_main.call("_back_to_menu")


func _end() -> void:
	(_main.get("profile") as PlayerProfile).cards_on = false
	_main.call("_start_match", "vs_bot", 1)
	await _save("partida_normal", 3.0)
	_hud.show_game_over("Encaçapou a 8!\nWalysson venceu!\nPlacar: 7 a 3\n+50 moedas  •  +60 XP", true)
	await _save("fim")
	_hud.hide_game_over()
	_hud.awards.tell([{"kind": "achievement", "name": "Primeira vitória", "title": "Estreante"}] as Array[Dictionary])
	await _save("conquista", 0.8)
