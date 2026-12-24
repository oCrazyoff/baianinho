extends Node
## Só no app de teste (tools/android_test_build.sh): conta ao computador o que está na tela do
## celular simulado, em spy.txt, e joga sozinho enquanto existir o arquivo "autoplay".
## O arquivo "cena" monta uma situação difícil de acontecer sozinha (_stage), com prints em cena_*.png.
## Linhas: "S chave=valor ..." com o estado e "B x y sinais texto" por botão, no centro dele, em
## pixels da tela. Sinais: d = desligado, f = passa da borda da tela, c = embaixo do furo da
## câmera, r = rolado para fora da lista, - = nada.

var _dir: String = "user://"
var _next: float = 0.0
var _playing: bool = false
var _was_flat: bool = false
var _staging: bool = false
var _show: bool = false # a cena montada precisa do 3D
var _rng := RandomNumberGenerator.new()
var _low: float = 0.0 # quanto a música está abaixada agora, em dB
var _low_since: int = 0
var _low_peak: float = -80.0 # o efeito mais alto tocado enquanto ela está abaixada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() != "Android": # no PC, não mexe no progresso de ninguém
		_dir = OS.get_environment("SPY_DIR") + "/"
		(load("res://profile/player_profile.gd") as GDScript).set("persist", false)
		(load("res://run/run_state.gd") as GDScript).set("persist", false)


func _process(delta: float) -> void:
	_next -= delta
	var main: Node = get_tree().current_scene
	_hear(main)
	if _next > 0.0 or main == null:
		return
	_next = 0.3
	# "rapido": o 3D, que pesa demais no simulador, só aparece com "show3d" (na hora do print)
	var flat: bool = FileAccess.file_exists(_dir + "rapido") and not FileAccess.file_exists(_dir + "show3d") and not _show
	if flat or _was_flat:
		get_viewport().disable_3d = flat
	_was_flat = flat
	var scene: String = FileAccess.get_file_as_string(_dir + "cena").strip_edges() if FileAccess.file_exists(_dir + "cena") else ""
	if scene != "" and not _staging:
		_stage(main, scene)
	if FileAccess.file_exists(_dir + "autoplay") and not _playing:
		_play(main)
	var tips: PackedStringArray = []
	_tips(get_tree().root, tips)
	var lines: PackedStringArray = [_state(main) + _build(main) + _extras(main) + " dica=" + (",".join(tips) if not tips.is_empty() else "nao")]
	_buttons(get_tree().root, lines)
	_effects(main, lines)
	var f := FileAccess.open(_dir + "spy.tmp", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	DirAccess.rename_absolute(_dir + "spy.tmp", _dir + "spy.txt")


func _state(main: Node) -> String:
	var s: Object = main.get("state")
	var p: Object = main.get("profile")
	var cup: Variant = main.get("_cup_info")
	var info: Dictionary = cup if cup is Dictionary else {}
	var hud: Object = main.get("_hud")
	return "S tela=%s segura=%s fps=%d fase=%s modo=%s mapa=%s tacadas=%s historia=%s moedas=%s eu=%s torneio=%s jogo=%s mesa=%s efeito=%s grande=%s cena=%s mao=%s" % [
		str(DisplayServer.screen_get_size()).replace(" ", ""), str(DisplayServer.get_display_safe_area()).replace(" ", ""),
		Engine.get_frames_per_second(), main.get("phase"), main.get("_mode"), main.get("_map_id"),
		s.get("shot_count") if s != null else -1, p.get("story_step") if p != null else -1, p.get("coins") if p != null else -1,
		main.get("_me"), info.get("phase", "nao"), main.get("_net_game"), main.get("_story_table"),
		str(main.get("_spin")).replace(" ", ""), _ask(hud, "_spin_window", "is_open"), _ask(_child(hud, "dialogue", "cutscene"), "", "get", ["scene"]),
		",".join(CardSystem.hand(s, maxi(0, int(main.get("_me"))))) if s != null and CardSystem.enabled(s) else ""]


## O espião também roda na versão anterior, que pode não ter a peça: aí vale "-".
func _child(from: Object, key: String, deeper: String = "") -> Object:
	var got: Variant = from.get(key)
	return got if deeper == "" or got == null else (got as Object).get(deeper)


func _ask(from: Object, key: String, method: String, args: Array = []) -> String:
	var who: Object = from if key == "" else _child(from, key)
	return str(who.callv(method, args)) if who != null else "-"


func _buttons(n: Node, lines: PackedStringArray) -> void:
	for c: Node in n.get_children(true):
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is CanvasLayer and not (c as CanvasLayer).visible:
			continue
		if c is Button:
			_describe(c as Button, lines)
		elif c is SpinPicker:
			var ball: SpinPicker = c
			var at: Vector2 = ball.get_global_rect().get_center() * float(DisplayServer.screen_get_size().x) / ball.get_viewport_rect().size.x
			lines.append("B %d %d - %s" % [at.x, at.y, "[bola grande]" if ball.get("big") else "[efeito]"])
		_buttons(c, lines)


func _describe(b: Button, lines: PackedStringArray) -> void:
	var view: Rect2 = b.get_viewport_rect()
	var scale: float = float(DisplayServer.screen_get_size().x) / view.size.x
	var r: Rect2 = b.get_global_rect()
	var flags: String = "d" if b.disabled else ""
	var up: Node = b.get_parent()
	var clipped: bool = false
	while up != null:
		if up is ScrollContainer and not (up as Control).get_global_rect().grow(1.0).encloses(r):
			clipped = true
		up = up.get_parent()
	if clipped:
		flags += "r"
	elif not view.grow(1.0).encloses(r):
		flags += "f"
	var safe: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	if not clipped and safe.size.x > 0.0 and (r.position.x * scale < safe.position.x - 1.0 or r.end.x * scale > safe.end.x + 1.0):
		flags += "c"
	var at: Vector2 = r.get_center() * scale
	lines.append("B %d %d %s %s" % [at.x, at.y, flags if flags != "" else "-", _text(b)])


## O texto do botão ou o primeiro escrito dentro dele.
func _text(b: Button) -> String:
	if b.get_script() != null and (b.get_script() as Script).resource_path.ends_with("power_meter.gd"):
		return "[poder]"
	if b.text != "":
		return b.text.replace("\n", " ")
	if b.get("icon_kind") != null:
		return "[%s]" % b.get("icon_kind")
	for l: Node in b.find_children("*", "Label", true, false):
		var t: String = (l as Label).text
		if t != "" and t != "NOVO":
			return t.replace("\n", " ")
	return "?"


## Taca pela tela de verdade, com um bot escolhendo.
func _play(main: Node) -> void:
	_playing = true
	while FileAccess.file_exists(_dir + "autoplay"):
		await get_tree().process_frame
		var phase: int = main.get("phase")
		var vote: Object = (main.get("_hud") as Object).get("golden_vote")
		if phase == 7 and vote.get("_can_vote"):
			vote.call("_vote", true)
		if phase != 1 or float(main.get("_shot_wait")) >= 0.0:
			continue
		await get_tree().create_timer(1.0).timeout
		if int(main.get("phase")) != 1:
			continue
		if main.get("_placing"):
			main.call("_finish_placing")
			await get_tree().create_timer(0.5).timeout
		var bots: GDScript = load("res://bots/bot_player.gd")
		var shot: Dictionary = bots.call("choose_shot", (main.get("state") as Object).call("clone"), 2, _rng)
		var aim: Object = main.get("_aim")
		aim.call("_set_angle", shot["angle"])
		aim.call("set_external_power", shot["power"])
		await get_tree().create_timer(0.3).timeout
		aim.call("release_power")
		await get_tree().create_timer(0.3).timeout
	_playing = false


func _note(text: String) -> void:
	print("CENA ", text)
	var path: String = _dir + "cena.log"
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(text)
	f.close()


func _photo(shot: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + "cena_%s.png" % shot)
	_note("foto " + shot)


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## "lendarias": mão cheia, com lendárias nas duas mãos. "torta" e "torta8": Mesa Torta e mão cheia, com
## uma bola sua (ou a 8, antes da hora) na boca da caçapa, e a tacada que a derruba. "poder": a barra cheia.
## "final": na partida em andamento, só falta a sua 8, que cai. "cenas": as conversas com cena, no lobby.
func _stage(main: Node, scene: String) -> void:
	_staging = true
	DirAccess.remove_absolute(_dir + "cena")
	var hud: Object = main.get("_hud")
	if scene == "cenas":
		await _stage_talks(hud, main.get("profile"))
		_note("pronta cenas")
		_staging = false
		return
	_show = scene != "final"
	if scene.begins_with("entrada"):
		await _stage_entry(main, hud, int(scene.get_slice("_", 1)))
		_note("pronta " + scene)
		_staging = false
		_show = false
		return
	if scene == "perder":
		await _stage_loss(main)
		_note("pronta perder")
		_staging = false
		_show = false
		return
	if int(main.get("phase")) in [0, 6]:
		main.call("_start_match", "vs_bot", 0)
	while int(main.get("phase")) != 1:
		await get_tree().process_frame
	await _pause(2.0)
	var s: MatchState = main.get("state")
	if scene == "efeitos":
		s.modifiers.clear()
		for m: Array in [["chalk_shield", 0, -1, 0], ["shaky_hand", 0, 1, 1], ["tilted_table", -1, 2, 1], ["sticky_ball", 1, 1, 0]]:
			CardSystem.add_modifier(s, m[0], m[1], m[2])
			s.modifiers[-1]["data"] = CardLibrary.get_card(m[0]).effect.new_data(s, m[1])
			s.modifiers[-1]["by"] = m[3]
		main.call("_refresh_cards")
		await _pause(2.0)
	if scene in ["final", "derrota", "poder", "efeitos"]:
		if scene in ["final", "derrota"]:
			await _stage_last_ball(main, s, scene == "derrota")
		elif scene == "efeitos":
			pass
		else:
			s.card_slots[0]["charge"] = 100
			main.call("_refresh_cards")
			await _pause(1.0)
			await _photo("poder_1_pronto")
			await _pause(4.0)
		_note("pronta " + scene)
		_staging = false
		_show = false
		return
	var mine: Array[String] = ["stop_time", "black_hole", "light_fingers", "giant_pocket", "meteor"]
	var theirs: Array[String] = ["swap_fate", "crazy_deck", "living_dead", "cue_rain", "ice_table"]
	s.card_slots[0]["hand"] = mine
	s.card_slots[1]["hand"] = theirs
	s.card_slots[0]["chalk"] = 5 if scene == "lendarias" else 1
	if scene == "lendarias":
		s.modifiers.clear() # sem Espelho nem Escudo do bot: a escolha da Mão Leve tem de abrir
		main.call("_refresh_cards")
		await _pause(2.0)
		_note("pronta lendarias")
		_staging = false
		_show = false
		return
	s.is_break = false
	s.cue_free = false
	s.side_groups = [1, 2]
	s.modifiers.clear()
	CardSystem.add_modifier(s, "tilted_table", 0, 2)
	s.modifiers[-1]["data"] = {"side": 1}
	for b: SimBall in s.balls:
		b.pocketed = b.id not in [0, 1, 2, 8, 9, 10]
		b.stop()
	s.ball(0).pos = Vector2(0.3, 0.05)
	s.ball(1).pos = SimTable.pocket_aim_point(0)
	s.ball(2).pos = Vector2(0.1, 0.35)
	s.ball(9).pos = Vector2(-0.3, -0.3)
	s.ball(10).pos = Vector2(0.6, -0.25)
	s.ball(8).pos = Vector2(-0.7, 0.1)
	var target: int = 1
	if scene == "torta8":
		target = 8
		s.ball(8).pos = SimTable.pocket_aim_point(0)
		s.ball(1).pos = Vector2(-0.7, 0.1)
	var table: Object = main.get("_table")
	table.call("sync_balls", s.balls)
	main.call("_refresh_cards")
	await _pause(1.5)
	await _photo(scene + "_1_antes")
	var aim: Object = main.get("_aim")
	aim.call("_set_angle", (s.ball(target).pos - s.ball(0).pos).angle())
	aim.call("set_external_power", 0.55)
	await _pause(0.4)
	aim.call("release_power")
	var began: int = Time.get_ticks_msec()
	var arrows: Node3D = table.get("_tilt")
	var hand: Object = hud.get("_hand")
	var seen: Dictionary = {}
	while Time.get_ticks_msec() - began < 90000 and not (seen.has("reta") and (seen.has("aviso") or scene == "torta8") and seen.has("turno")):
		await get_tree().process_frame
		if not seen.has("caiu") and s.ball(target).pocketed:
			seen["caiu"] = true
			_note("%s: caiu a bola %d, inclinação %s" % [scene, target, (main.get("_params") as Object).get("tilt")])
		if not seen.has("volta") and table.get("_level_tween") != null:
			seen["volta"] = true
			await _photo(scene + "_2_voltando")
		if seen.has("volta") and not seen.has("reta") and not arrows.visible:
			seen["reta"] = true
			await _photo(scene + "_3_reta")
		var banner: Variant = hand.get("_banner")
		if not seen.has("aviso") and is_instance_valid(banner) and banner is Control:
			seen["aviso"] = true
			await _pause(0.5)
			await _photo(scene + "_4_aviso")
		if not seen.has("turno") and s.shot_count > 0 and int(main.get("phase")) in [1, 2, 6] and seen.has("caiu"):
			seen["turno"] = true
	await _photo(scene + "_5_fim")
	_note("%s: viu %s | giz %d, cartas %d, mesa torta ativa %s, 8 na mesa %s, fase %d" % [scene, seen.keys(), CardSystem.chalk(s, 0),
		CardSystem.hand(s, 0).size(), s.modifiers.any(func(m: Dictionary) -> bool: return m["card"] == "tilted_table"), not s.ball(8).pocketed, main.get("phase")])
	_note("pronta " + scene)
	_staging = false
	_show = false


## Só falta a 8 para o seu time, na boca da caçapa, e a tacada que a derruba. `lose`: a branca cai junto.
func _stage_last_ball(main: Node, s: MatchState, lose: bool = false) -> void:
	if main.get("_placing"):
		main.call("_finish_placing")
		await _pause(0.5)
	s.is_break = false
	s.cue_free = false
	var side: int = s.current_side()
	s.side_groups[side] = 1
	s.side_groups[1 - side] = 2
	s.modifiers.clear()
	for b: SimBall in s.balls:
		b.pocketed = b.id not in [0, 8, 9]
		b.stop()
	s.ball(0).pos = Vector2(0.3, 0.05)
	s.ball(8).pos = SimTable.pocket_aim_point(0)
	s.ball(9).pos = Vector2(-0.3, -0.3)
	(main.get("_table") as Object).call("sync_balls", s.balls)
	main.call("_refresh_cards")
	var aim: Object = main.get("_aim")
	# De raspão, a branca não vai atrás da 8
	var toward: Vector2 = (s.ball(8).pos - s.ball(0).pos).normalized()
	aim.call("_set_angle", (s.ball(8).pos + toward.orthogonal() * (0.0 if lose else 0.03) - s.ball(0).pos).angle())
	if lose:
		main.set("_spin", Vector2(0, 1))
	aim.call("set_external_power", 0.6 if lose else 0.4)
	await _pause(0.4)
	aim.call("release_power")


## As conversas com cena dos atos abertos, com um print de cada cena na tela do celular.
func _stage_talks(hud: Object, profile: PlayerProfile) -> void:
	var box: Object = hud.get("dialogue")
	var view: GDScript = load("res://ui/cutscene_view.gd")
	for a: int in Story.OPEN_ACTS:
		var talks: Array = [[Story.ACTS[a]["intro"], ""]]
		for f: Dictionary in Story.ACTS[a]["fights"]:
			talks.append([f["before"], f["rivals"][0]])
			talks.append([f["after"], f["rivals"][0]])
		talks.append([Story.ACTS[a].get("outro", []), ""])
		for talk: Array in talks:
			var lines: Array = talk[0]
			if not lines.any(func(l: Array) -> bool: return l.size() > 2):
				continue
			box.call("open", lines, talk[1], profile)
			for l: Array in lines:
				if l.size() > 2 and l[2] != "":
					await _pause(2.5)
					box.get("_text").visible_characters = -1
					await _photo("cut_%s" % l[2])
					_note("cena %s: desenho %s, na tela %s" % [l[2], view.call("has_art", l[2]), _child(box, "cutscene").get("scene")])
				box.get("_text").visible_characters = String(l[1]).length()
				box.call("_advance")
				await _pause(0.3)


## Mede quanto o jogo fica parado no caminho de verdade: abrir o mapa da história, tocar em Jogar e
## começar a partida. Duas vezes seguidas; a primeira carrega tudo.
func _stage_entry(main: Node, hud: Object, fight: int) -> void:
	var profile: Object = main.get("profile")
	profile.set("story_step", fight)
	profile.set("story_intros", 9)
	profile.set("story_acts_done", fight / 4)
	profile.set("story_outros", 9)
	for turn: int in 2:
		await _pause(3.0)
		var began: int = Time.get_ticks_usec()
		var before: PackedFloat32Array = await _frames(4.0, began)
		began = Time.get_ticks_usec()
		(main.get("profile") as Object).set("cards_told", 99) # sem o aviso de cartas novas por cima
		main.call("_open_story")
		var map: PackedFloat32Array = await _frames(8.0, began)
		await _photo("entrada_%d_%d_mapa" % [fight, turn + 1])
		began = Time.get_ticks_usec()
		main.call("_talk_story", fight)
		var talk: PackedFloat32Array = await _frames(8.0, began)
		await _photo("entrada_%d_%d_conversa" % [fight, turn + 1])
		began = Time.get_ticks_usec()
		(hud.get("dialogue") as Object).call("skip_all")
		var enter: PackedFloat32Array = await _frames(10.0, began)
		await _photo("entrada_%d_%d_mesa" % [fight, turn + 1])
		_note("entrada %d, vez %d, %s | menu: %s | abrir o mapa: %s | tocar em Jogar: %s | partida: %s" % [fight, turn + 1,
			main.get("_map_id"), _worst(before), _worst(map), _worst(talk), _worst(enter)])
		main.call("_back_to_menu")


## Quanto durou cada quadro, em ms, por `seconds`; o primeiro conta desde `began`, antes da chamada.
func _frames(seconds: float, began: int) -> PackedFloat32Array:
	var out: PackedFloat32Array = []
	var last: int = began
	while last - began < seconds * 1000000.0:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		out.append((now - last) / 1000.0)
		last = now
	return out


func _worst(list: PackedFloat32Array) -> String:
	list.sort()
	var n: int = list.size()
	return "comum %d ms, piores %s" % [list[n / 2], ", ".join(Array(list.slice(maxi(0, n - 3))).map(func(v: float) -> String: return str(roundi(v))))]


## No Campeonato: você desiste da sua mesa, e aparece o que lê quem perdeu.
func _stage_loss(main: Node) -> void:
	var cup: Object = ((main.get("_online") as Object).get("server") as Object).get("cup")
	for t: Object in cup.get("_tables"):
		if t != null and (t.get("slots") as Array).has(1):
			t.call("_forfeit", 1 - (t.get("slots") as Array).find(1), "Teste")
	var view: Object = (main.get("_hud") as Object).get("cup_view")
	for i: int in 120:
		await _pause(0.25)
		if view.get("visible"):
			break
	await _photo("perdeu")
	_note("quem perdeu lê: %s" % view.call("_my_match"))


## Dicas de mouse que podem aparecer agora: no celular não deve haver nenhuma.
func _tips(n: Node, out: PackedStringArray) -> void:
	if n is Window and n != get_tree().root and (n as Window).visible:
		out.append("janela:" + n.get_class())
	if n is Control and (n as Control).is_visible_in_tree():
		var file: String = String((n.get_script() as Script).resource_path).get_file() if n.get_script() != null else n.get_class()
		if (n as Control).tooltip_text != "" or file == "power_balloon.gd":
			out.append(file)
	for c: Node in n.get_children():
		_tips(c, out)


## Versão que está rodando, a do pacote baixado e a sala aberta.
func _build(main: Node) -> String:
	var pack: String = "-"
	if ResourceLoader.exists("res://boot/app_pack.gd"):
		var script: Object = load("res://boot/app_pack.gd")
		pack = "%s/%s" % [script.get("running"), script.get("confirmed")]
	var room: Variant = (main.get("_online") as Object).call("ticket") if main.get("_online") != null else {}
	return " versao=%s pacote=%s sala=%s" % [ProjectSettings.get_setting("application/config/version"), pack, room.get("code", "") if room is Dictionary else ""]


## Cartas no deck, efeito com o balão aberto, ângulo da mira e se o mapa da história ainda está ocupado.
func _extras(main: Node) -> String:
	var hud: Object = main.get("_hud")
	var deck: Variant = (main.get("profile") as Object).get("deck")
	var balloon: Object = _child(hud, "_effects", "_balloon") if hud != null and hud.get("_effects") != null else null
	var open: String = ""
	if balloon != null and (balloon.get("modulate") as Color).a > 0.9:
		open = String((balloon.get("_title") as Label).text).replace(" ", "_")
	return " deck=%s balao=%s angulo=%.3f ocupado=%s" % [(deck as Array).size() if deck is Array else -1, open,
		float((main.get("_aim") as Object).get("angle")) if main.get("_aim") != null else 0.0, _child(hud, "story_map").get("_busy")]


## Os efeitos ativos não são botões: entram na lista como "[efeito ativo 1]".
func _effects(main: Node, lines: PackedStringArray) -> void:
	var panel: Variant = (main.get("_hud") as Object).get("_effects")
	if not (panel is Control) or not panel.has_method("rects") or not (panel as Control).is_visible_in_tree():
		return
	var scale: float = float(DisplayServer.screen_get_size().x) / (panel as Control).get_viewport_rect().size.x
	var rects: Array = panel.call("rects")
	for i: int in rects.size():
		var at: Vector2 = (rects[i] as Rect2).get_center() * scale
		lines.append("B %d %d - [efeito ativo %d]" % [at.x, at.y, i + 1])


## Anota cada vez que a música abaixa para um som grande, quanto, por quanto tempo e se o som saiu.
func _hear(main: Node) -> void:
	var profile: Variant = main.get("profile") if main != null else null
	var bus: int = AudioServer.get_bus_index("Music")
	if not (profile is Object) or bus < 0:
		return
	var gap: float = linear_to_db(maxf(float(profile.get("music_volume")), 0.001)) - AudioServer.get_bus_volume_db(bus)
	if gap > 3.0:
		if _low <= 3.0:
			_low_since = Time.get_ticks_msec()
			_low_peak = -80.0
		_low_peak = maxf(_low_peak, AudioServer.get_bus_peak_volume_left_db(AudioServer.get_bus_index("SFX"), 0))
		_low = maxf(_low, gap)
	elif _low > 3.0:
		_note("som: música abaixou %.0f dB por %.1f s, efeito a %.0f dB, fase %s" % [_low, (Time.get_ticks_msec() - _low_since) / 1000.0, _low_peak, main.get("phase")])
		_low = 0.0
