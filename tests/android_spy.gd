extends Node
## Só no app de teste (tools/android_test_build.sh): conta ao computador o que está na tela do
## celular simulado, em spy.txt, e joga sozinho enquanto existir o arquivo "autoplay".
## Linhas: "S chave=valor ..." com o estado e "B x y sinais texto" por botão, no centro dele, em
## pixels da tela. Sinais: d = desligado, f = passa da borda da tela, c = embaixo do furo da
## câmera, r = rolado para fora da lista, - = nada.

var _dir: String = "user://"
var _next: float = 0.0
var _playing: bool = false
var _was_flat: bool = false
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
	var flat: bool = FileAccess.file_exists(_dir + "rapido") and not FileAccess.file_exists(_dir + "show3d")
	if flat or _was_flat:
		get_viewport().disable_3d = flat
	_was_flat = flat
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
