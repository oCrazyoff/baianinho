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
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_name() != "Android": # no PC, não mexe no progresso de ninguém
		_dir = OS.get_environment("SPY_DIR") + "/"
		(load("res://profile/player_profile.gd") as GDScript).set("persist", false)
		(load("res://run/run_state.gd") as GDScript).set("persist", false)


func _process(delta: float) -> void:
	_next -= delta
	var main: Node = get_tree().current_scene
	if _next > 0.0 or main == null:
		return
	_next = 0.3
	# "rapido": o 3D, que pesa demais no simulador, só aparece com "show3d" (na hora do print)
	var flat: bool = FileAccess.file_exists(_dir + "rapido") and not FileAccess.file_exists(_dir + "show3d") and not _staging
	if flat or _was_flat:
		get_viewport().disable_3d = flat
	_was_flat = flat
	var scene: String = FileAccess.get_file_as_string(_dir + "cena").strip_edges() if FileAccess.file_exists(_dir + "cena") else ""
	if scene != "" and not _staging:
		_stage(main, scene)
	if FileAccess.file_exists(_dir + "autoplay") and not _playing:
		_play(main)
	var lines: PackedStringArray = [_state(main)]
	_buttons(get_tree().root, lines)
	var f := FileAccess.open(_dir + "spy.tmp", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	DirAccess.rename_absolute(_dir + "spy.tmp", _dir + "spy.txt")


func _state(main: Node) -> String:
	var s: Object = main.get("state")
	var p: Object = main.get("profile")
	var cup: Variant = main.get("_cup_info")
	var info: Dictionary = cup if cup is Dictionary else {}
	return "S tela=%s segura=%s fps=%d fase=%s modo=%s mapa=%s tacadas=%s historia=%s moedas=%s eu=%s torneio=%s jogo=%s" % [
		str(DisplayServer.screen_get_size()).replace(" ", ""), str(DisplayServer.get_display_safe_area()).replace(" ", ""),
		Engine.get_frames_per_second(), main.get("phase"), main.get("_mode"), main.get("_map_id"),
		s.get("shot_count") if s != null else -1, p.get("story_step") if p != null else -1, p.get("coins") if p != null else -1,
		main.get("_me"), info.get("phase", "nao"), main.get("_net_game")]


func _buttons(n: Node, lines: PackedStringArray) -> void:
	for c: Node in n.get_children(true):
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if c is CanvasLayer and not (c as CanvasLayer).visible:
			continue
		if c is Button:
			_describe(c as Button, lines)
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
## uma bola sua (ou a 8, antes da hora) na boca da caçapa, e a tacada que a derruba.
func _stage(main: Node, scene: String) -> void:
	_staging = true
	DirAccess.remove_absolute(_dir + "cena")
	var hud: Object = main.get("_hud")
	if int(main.get("phase")) in [0, 6]:
		main.call("_start_match", "vs_bot", 0)
	while int(main.get("phase")) != 1:
		await get_tree().process_frame
	await _pause(2.0)
	var s: MatchState = main.get("state")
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
