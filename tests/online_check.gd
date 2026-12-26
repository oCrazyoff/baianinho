extends SceneTree
## Ferramenta de desenvolvimento: joga online de verdade, com um ou mais jogos abertos
## conversando pelo servidor de salas (`npx wrangler dev --port 8799` em server/relay).
##   Godot --path . --script res://tests/online_check.gd -- --server=ws://127.0.0.1:8799 --role=host --people=2 --file=C:/x/sala.txt
##   (os outros com --role=guest). Opções: --shots=6, --cards, --power=whirlpool (usa esse poder em toda vez), --deck=meteor,mirror,magnet,turbo,recycle, --name=, --customize, --hold=5, --foul, --drop (cai e volta), --outfit=hat:straw_hat,skin:void, --normal (sem cartas), --eight (a 8 cai antes da hora e vira tacada de ouro), --steal (todos com a Mão Leve), --slow=16 (mira por muito tempo), --freeze=6 (trava uns segundos na vez do outro, como um celular guardado), --tilt (Bola Torta e mão cheia em toda tacada, uma em cada três mirando a 8 antes da hora), --limit (servidor no limite do dia)
## Quem é host grava o código em --file. Cada jogo taca com um bot pela tela de verdade
## e imprime a mesa depois de cada resultado, para comparar os dois lados. No fim diz quantas
## tacadas a tela mostrou rolando: tem de ser igual ao número de resultados.

var _main: Node
var _args: Dictionary = {}
var _results: int = 0
var _applied: int = 0
var _seen: int = 0 # resultados que chegaram depois de a tela mostrar as bolas rolando
var _rolled: int = 0 # quadros com bola rolando desde o último resultado
var _last_shot: int = -1
var _notice: String = ""
var _glide_from := Vector2.INF
var _glide_steps: int = 0
var _glide_worst: float = 0.0


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_go()


## A cada quadro: a tacada apareceu na tela antes do resultado?
func _watch() -> void:
	if _main.get("_mode") != "online" or _main.get("state") == null:
		return
	if int(_main.get("phase")) == 4:
		_rolled += 1
	if _main.get("_placing") and int(_main.get("phase")) == 2:
		var at: Vector2 = (_main.get("state") as MatchState).ball(0).pos
		if _glide_from.is_finite() and at != _glide_from:
			_glide_steps += 1
			_glide_worst = maxf(_glide_worst, at.distance_to(_glide_from))
		_glide_from = at
	elif _glide_from.is_finite():
		_glide_from = Vector2.INF
		print("BRANCA ASSISTIDA: %d quadros andando, maior passo %.1f mm" % [_glide_steps, _glide_worst * 1000.0])
	var overlay: SyncOverlay = (_main.get("_hud") as Hud).sync_overlay
	if overlay.visible and (overlay.get("_label") as Label).text != _notice:
		_notice = (overlay.get("_label") as Label).text
		print("CARREGANDO ", _notice)
		_save("sync%d" % _applied)
	elif not overlay.visible:
		_notice = ""
	var shots: int = (_main.get("state") as MatchState).shot_count
	if shots > _last_shot and _last_shot >= 0:
		_applied += 1
		if _rolled > 5:
			_seen += 1
		else:
			print("SEM JOGADA: o resultado %d apareceu sem a bola rolar" % shots)
		_rolled = 0
	_last_shot = shots


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## A cena do poder abriu nesta tela: conta de quem é e tira a foto no meio dela.
func _on_power_scene(used: bool) -> void:
	var scene: PowerScene = (_main.get("_hud") as Hud).power_scene
	print("CENA DO PODER: %s, %s" % ["usado" if used else "pronto", scene.get("_top").text])
	await _wait(0.8)
	await _save("poder_%s" % ("usado" if used else "pronto"))


func _save(shot: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://online_%s_%s.png" % [_args["role"], shot])


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	_main.ready.connect(func() -> void: (_main.get("_hud") as Hud).power_scene.started.connect(_on_power_scene))
	root.add_child(_main)
	process_frame.connect(_watch)
	await _wait(1.0)
	var host: bool = _args["role"] == "host"
	var people: int = int(_args.get("people", "2"))
	var profile: PlayerProfile = _main.get("profile")
	profile.name = String(_args.get("name", "Dono" if host else "Amigo"))
	profile.level = 6
	profile.character = 0 if host else 3
	if _args.has("outfit"): # --outfit=hat:straw_hat,shirt:ff8a1f
		for piece: String in String(_args["outfit"]).split(","):
			profile.outfit[piece.get_slice(":", 0)] = piece.get_slice(":", 1)
	if not Unlocks.online_open:
		profile.story_step = Story.total() # todos os poderes, para testar
	if _args.has("deck"): # --deck=meteor,mirror,magnet,turbo,recycle
		profile.deck_in(true).assign(String(_args["deck"]).split(","))
	profile.set_power(String(_args.get("power", CardLibrary.FIRST_POWER)), true)
	var hud: Hud = _main.get("_hud")
	var online: OnlineSession = _main.get("_online")
	online.message.connect(func(d: Dictionary) -> void:
		_watch_guards(d)
		if d["type"] == "result":
			_results += 1
			var balls: String = ""
			for b: Array in d["state"]["balls"]:
				balls += "%d:%.4f,%.4f,%d " % [int(b[0]), b[1], b[2], int(b[3])]
			print("RESULT %d %s | %s" % [_results, d["result"]["message"], balls])
		elif d["type"] == "card":
			print("CARD %s" % [d["play"]]))
	hud.call("_open_online")
	await _wait(0.4)
	await _save("entry")
	if _args.has("limit"): # servidor com `--var DAILY_BUDGET:0`: só confere o aviso
		online.ended.connect(func(text: String) -> void: print("AVISO ", text))
		hud.online_screen.create_requested.emit()
		await _wait(2.5)
		hud.online_screen.join_requested.emit("ZZZZZ")
		await _wait(2.5)
		await _save("limit")
		quit()
		return
	if host:
		hud.online_screen.create_requested.emit()
		while online.room_code() == "":
			await process_frame
		var f := FileAccess.open(_args["file"], FileAccess.WRITE)
		f.store_string(online.room_code())
		f.close()
		while online.server.humans() < people:
			await process_frame
		if _args.has("normal"): # modo Normal, sem cartas
			online.server.set_options(online.server.map, false, 1)
		if _args.has("cup"): # --cup=4 ou 8: torneio inteiro (--balls=3)
			hud.online_screen.size_requested.emit(int(_args["cup"]), true)
		if _args.has("balls"):
			online.server.set_options(online.server.map, online.server.cards_on, 1, int(_args["balls"]))
		if _args.has("size"):
			online.server.set_size(int(_args["size"]))
		await _wait(0.8)
		await _save("room")
		await _wait(float(_args.get("hold", "0"))) # tempo para mexer na sala
		if _args.has("customize"): # troca o nome dentro da sala
			hud.call("_open_customize")
			await _wait(0.6)
			await _save("customize")
			profile.name = "Walysson"
			profile.character = 7
			hud.call("_close_customize")
			await _wait(0.6)
			await _save("room2")
		print("ROOM")
		hud.online_screen.start_requested.emit()
		if _args.has("eight"):
			var s: MatchState = online.server.state
			s.is_break = false
			s.side_groups = [1, 2]
			s.turn_index = 0
			for b: SimBall in s.balls:
				b.pocketed = b.id not in [0, 1, 8, 9]
			s.ball(1).pos = Vector2(-0.6, 0.3)
			s.ball(9).pos = Vector2(-0.6, -0.3)
			s.ball(8).pos = SimTable.pocket_aim_point(2)
			s.ball(0).pos = Vector2(0.5, 0.0)
			online.server.call("_begin_turn")
		if _args.has("steal"):
			for slot: Dictionary in online.server.state.card_slots:
				slot["hand"][0] = "light_fingers"
				slot["chalk"] = 5
			online.server.sync_all()
	else:
		if _args.has("cup"):
			_room_shot()
		while not FileAccess.file_exists(_args["file"]):
			await _wait(0.2)
		await _wait(0.3)
		hud.online_screen.join_requested.emit(FileAccess.get_file_as_string(_args["file"]))
	if _args.has("cup"):
		await _play_cup(online)
		return
	while _main.get("_mode") != "online":
		await process_frame
	await _play(online, int(_args.get("shots", "6")))
	print("ENVIOS ", (online.get("_client") as RoomClient).packets_sent)
	print("FIM ", _main.get("phase"))
	print("PERFIL ", JSON.stringify((_main.get("profile") as PlayerProfile).stats.pack()))
	print("VISTAS %d de %d" % [_seen, _applied])
	online.leave()
	await _wait(0.5)
	quit()


func _room_shot() -> void:
	await _wait(9.0)
	await _save("%sroom" % _args.get("name", ""))


## O torneio inteiro. Quem está na vez taca com um bot bom; no fim o dono volta para a sala.
## --leave=N ou --drop=N: sai de vez, ou cai e volta, depois de N resultados.
func _play_cup(online: OnlineSession) -> void:
	var hud: Hud = _main.get("_hud")
	var who: String = _args.get("name", "dono")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who)
	var last: String = ""
	var worst: float = 0.0
	var slow: int = 0
	var asked: bool = false
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 1000 * int(_args.get("limit_s", "400")):
		await process_frame
		var ms: float = Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		worst = maxf(worst, ms)
		slow += 1 if ms > 30.0 else 0
		var state: MatchState = _main.get("state")
		var phase: int = _main.get("phase")
		var info: Dictionary = _main.get("_cup_info")
		var now: String = "%s chave=%s eu=%s jogo=%s fim=%s" % [info.get("phase", "sala"), hud.cup_view.visible, _main.get("_me"), _main.get("_net_game"), phase == 6]
		if now != last:
			last = now
			print("TORNEIO %d s: %s" % [(Time.get_ticks_msec() - began) / 1000, now])
			_late_shot("%s_%s" % [who, now.replace(" ", "_").replace("=", "")])
		if info.get("phase", "") == "done" and hud.cup_view.visible and online.server != null and not asked:
			asked = true
			await _wait(5.0)
			hud.cup_view.room_requested.emit()
		if info.is_empty() and began > 0 and hud.online_screen.visible and _results > 0:
			await _wait(1.5)
			print("NA SALA ", hud.online_screen.get("_summary").text.replace("\n", " | "))
			break
		if _args.has("leave") and _results >= int(_args["leave"]):
			print("SAI")
			break
		if _args.has("drop") and _results >= int(_args["drop"]):
			_args.erase("drop")
			print("CAIU")
			(online.get("_client") as RoomClient).get("_socket").close(3000)
		if phase == 7 and hud.golden_vote.get("_can_vote"):
			hud.golden_vote.call("_vote", true)
		if phase != 1 or float(_main.get("_shot_wait")) >= 0.0:
			continue
		await _wait(1.0)
		if int(_main.get("phase")) != 1:
			continue
		if _main.get("_placing"):
			_main.call("_finish_placing")
			await _wait(0.5)
		var s: Dictionary = BotPlayer.choose_shot(state.clone(), 2, rng)
		var aim: AimController = _main.get("_aim")
		aim.call("_set_angle", s["angle"])
		aim.set_external_power(s["power"])
		await _wait(0.3)
		aim.release_power()
		await _wait(0.3)
	print("PESO pior passo %.1f ms, %d quadros acima de 30 ms" % [worst, slow])
	print("ENVIOS ", (online.get("_client") as RoomClient).packets_sent)
	online.leave()
	await _wait(0.5)
	quit()


func _late_shot(shot: String) -> void:
	await _wait(1.6)
	await _save(shot)


func _cards_text(state: MatchState) -> String:
	var out: String = "vez=%d placar=%s mods=%s" % [state.turn_index, state.side_groups, state.modifiers.map(func(m: Dictionary) -> String: return "%s:%d" % [m["card"], int(m["shots"])])]
	for i: int in state.players.size():
		out += " | %d cartas, giz %d" % [CardSystem.hand(state, i).size(), CardSystem.chalk(state, i)]
	return out


## --tilt: a 1 é a Bola Torta, mãos cheias e, conforme a tacada, bolas na boca da caçapa, a 8 antes da hora ou bolas soltas.
func _stage_tilt(server: MatchServer) -> void:
	var s: MatchState = server.state
	s.is_break = false
	s.side_groups = [1, 2]
	s.modifiers.clear()
	s.specials = {1: "tilt"}
	s.ownerless = [1, 9] as Array[int]
	for slot: Dictionary in s.card_slots:
		while (slot["hand"] as Array).size() < CardSystem.MAX_HAND:
			slot["hand"].append("long_aim")
		slot["chalk"] = 1
	for b: SimBall in s.balls:
		b.pocketed = b.id not in [0, 1, 2, 8, 9, 10]
		b.stop()
	s.ball(0).pos = Vector2(0.45, 0.05)
	s.ball(1).pos = Vector2(-0.3, 0.3)
	s.ball(9).pos = Vector2(-0.3, -0.3)
	s.ball(2).pos = Vector2(0.1, 0.25)
	s.ball(10).pos = Vector2(0.1, -0.25)
	s.ball(8).pos = Vector2(-0.7, 0.0)
	if s.shot_count % 3 == 0:
		var mine: int = 1 if int(s.current_player()["side"]) == 0 else 9
		s.ball(mine).pos = SimTable.pocket_aim_point(0)
		s.ball(mine + 1).pos = SimTable.pocket_aim_point(2)
	elif s.shot_count % 3 == 1:
		s.ball(8).pos = SimTable.pocket_aim_point(2)
	else:
		s.ball(1).pos = SimTable.pocket_aim_point(2) # a especial só age quando cai
	server.sync_all()


## A defesa (Escudo, Espelho) só pode chegar pela rede para quem é do time. Olha a mensagem crua.
func _watch_guards(d: Dictionary) -> void:
	var me: int = _main.get("_me")
	if me < 0 or not d.get("state") is Dictionary:
		return
	var seen: Array = (d["state"].get("mods", []) as Array).duplicate()
	var play: Dictionary = d["play"] if d.get("play") is Dictionary else {}
	if play.has("id") and String(play.get("how", "")) == "":
		seen.append({"card": play["id"], "player": play["by"]})
	for m: Dictionary in seen:
		if String(m["card"]) in ["chalk_shield", "mirror"]:
			var mate: bool = int(m["player"]) % 2 == me % 2
			print("DEFESA %s de %d, vista por %d: %s" % [m["card"], int(m["player"]), me, "do time" if mate else "VAZOU"])


func _play(online: OnlineSession, shots: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 if _args["role"] == "host" else 8
	var n: int = 0
	var dropped: bool = false
	var fouled: bool = false
	var frozen: int = -1
	var staged: int = -1
	var told: int = 0
	while _results < shots and _main.get("_mode") == "online" and int(_main.get("phase")) != 6:
		await process_frame
		var state: MatchState = _main.get("state")
		var phase: int = _main.get("phase")
		if _args.has("tilt"):
			if _applied > told: # as duas telas têm de imprimir o mesmo
				told = _applied
				print("TELA %d %s" % [_applied, _cards_text(state)])
				await _save("%stilt%d" % [_args.get("name", ""), _applied])
			if online.server != null and phase in [1, 2] and state.shot_count != staged and state.shot_count == online.server.state.shot_count:
				staged = state.shot_count
				_stage_tilt(online.server)
		if phase == 7: # votação da tacada de ouro
			var panel: GoldenVote = (_main.get("_hud") as Hud).golden_vote
			if panel.get("_can_vote"):
				await _wait(1.0)
				await _save("%svote%d" % [_args.get("name", ""), _results])
				print("VOTEI ", state.golden["votes"])
				panel.call("_vote", true)
			continue
		if phase == 2 and n % 4 == 0:
			await _wait(1.0)
			await _save("%swatch%d" % [_args.get("name", ""), n])
			n += 1
		var picker: StealPicker = (_main.get("_hud") as Hud).steal_picker
		if picker.visible and not picker.get("_sent"):
			await _wait(0.8)
			await _save("%ssteal" % _args.get("name", ""))
			print("ROUBEI de ", picker.get("_ids"))
			picker.call("_choose", (picker.get("_ids") as Array)[-1])
		if _args.has("cards") and phase in [1, 2, 4, 5]:
			for i: int in CardSystem.hand(state, _main.get("_me")).size():
				if CardSystem.why_not(state, _main.get("_me"), i) == "":
					var enemy: int = -1
					for e: int in CardSystem.enemies(state, _main.get("_me")):
						if CardSystem.why_not(state, _main.get("_me"), i, e) == "":
							enemy = e # o último a jogar que servir: testa a escolha
					var effect: CardEffect = CardLibrary.get_card(CardSystem.hand(state, _main.get("_me"))[i]).effect
					_main.call("_on_card_play", i, 1, enemy, effect.pick_balls(state, _main.get("_me")))
					await _wait(0.4)
					break
		if _args.has("power"):
			if online.server != null: # enche a barra de todos, para ver os poderes
				for slot: Dictionary in online.server.state.card_slots:
					slot["charge"] = 100
			if phase == 1 and not _main.get("_placing") and CardSystem.why_not_power(state, _main.get("_me")) == "":
				_main.call("_use_power")
				await _wait(0.4)
		if _args.has("freeze") and phase == 2 and state.shot_count != frozen and not bool(state.current_player()["is_bot"]):
			frozen = state.shot_count
			await _wait(1.2)
			print("TRAVOU")
			OS.delay_msec(int(float(_args["freeze"]) * 1000.0))
		if _args.has("drop") and not dropped and _results >= 2:
			dropped = true
			print("CAIU")
			var client: RoomClient = online.get("_client")
			client.get("_socket").close(3000)
		if _args.has("pick") and phase == 1 and CardSystem.enabled(state) and n == 0:
			state.card_slots[_main.get("_me")]["hand"][0] = "one_eye" # só para ver a tela de escolher
			state.card_slots[_main.get("_me")]["chalk"] = 5
			_main.call("_on_card_play", 0)
			await _wait(0.8)
			await _save("pick")
			_main.call("_on_enemy_picked", -1)
		if phase != 1 or float(_main.get("_shot_wait")) >= 0.0:
			continue
		n += 1
		await _wait(1.6)
		if int(_main.get("phase")) != 1:
			continue
		if _main.get("_placing"): # falta do outro lado: arrasta a branca e confirma
			for step: int in 12:
				_main.call("_move_cue_ball", Vector2(-0.8 + step * 0.05, 0.3 - step * 0.04))
				await _wait(0.08)
			await _save("%splace%d" % [_args.get("name", ""), n])
			print("BRANCA ", state.ball(0).pos)
			_main.call("_finish_placing")
			await _wait(1.6)
		var slow: float = float(_args.get("slow", "0")) # demora mirando: ninguém pode achar que caiu
		while slow > 0.0 and int(_main.get("phase")) == 1:
			(_main.get("_aim") as AimController).call("_set_angle", slow)
			await _wait(0.3)
			slow -= 0.3
		var s: Dictionary = BotPlayer.choose_shot(state.clone(), 2, rng)
		if _args.has("eight") and state.golden.is_empty():
			s = {"angle": (state.ball(8).pos - state.ball(0).pos).angle(), "power": 0.4}
		if _args.has("tilt") and state.shot_count % 3 == 1:
			s = {"angle": (state.ball(8).pos - state.ball(0).pos).angle(), "power": 0.4}
		if _args.has("foul") and not fouled: # primeira tacada fraca, sem acertar nada
			fouled = true
			s = {"angle": PI * 0.5, "power": 0.06}
		var aim: AimController = _main.get("_aim")
		aim.call("_set_angle", s["angle"])
		await _wait(0.5)
		aim.set_external_power(s["power"])
		await _save("%saim%d" % [_args.get("name", ""), n])
		await _wait(0.4)
		aim.release_power()
		await _wait(0.3)
	while _results < shots and online.is_active() and int(_main.get("phase")) != 6:
		await process_frame
	await _wait(2.5)
	await _save("end")
