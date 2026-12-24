extends SceneTree
## Ferramenta de desenvolvimento: avisos e animações de carta (devolver, bloquear, roubar, giz,
## poder, carta ganha, Baralho Maluco). Salva uma tira de quadros de cada um em user://play_*.png.
##   Godot --path . --fixed-fps 20 --script res://tests/play_check.gd [-- --2v2] [-- --only=roubo]
## Com `--fixed-fps 20`, a tira sai com o tempo certo mesmo num computador lento.

const EVERY: int = 4 # quadros do jogo entre as fotos da tira
const FRAMES: int = 6

var _main: Node
var _state: MatchState


func _initialize() -> void:
	_go()


## Espera sem desenhar a mesa: sem placa de vídeo, é ela que pesa.
func _wait(seconds: float) -> void:
	root.disable_3d = true
	await create_timer(seconds).timeout
	root.disable_3d = false


func _strip(shot: String) -> void:
	var out := Image.create(640 * 3, 360 * 2, false, Image.FORMAT_RGB8)
	for i: int in FRAMES:
		root.disable_3d = true
		for f: int in EVERY - 1:
			await process_frame
		root.disable_3d = false
		await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(640, 360, Image.INTERPOLATE_BILINEAR)
		out.blit_rect(img, Rect2i(0, 0, 640, 360), Vector2i(i % 3 * 640, i / 3 * 360))
	out.save_png("user://play_%s.png" % shot)
	await _wait(0.6)
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://play_%s_fim.png" % shot)
	await _wait(2.5)


## Mãos cheias de giz, nada na mesa e a carta `id` com `who`.
func _deal(who: int, id: String, guard: String = "", owner: int = 0) -> void:
	_state.modifiers.clear()
	for slot: Dictionary in _state.card_slots:
		slot["hand"] = ["turbo", "magnet", "long_aim"] as Array[String]
		slot["chalk"] = 4
		slot.erase("stealing")
	if id != "":
		_state.card_slots[who]["hand"].insert(0, id)
	if guard != "":
		CardSystem.add_modifier(_state, guard, owner, -1)
	_main.call("_refresh_cards")
	await _wait(0.6)


## `who` joga a primeira carta da mão em `enemy` e a tela conta.
func _play(who: int, enemy: int) -> void:
	if CardSystem.play(_state, who, 0, -1, enemy) == "":
		print("ERRO  não jogou: ", CardSystem.why_not(_state, who, 0, enemy))
	_main.call("_after_play")


## Começa a vez do bot, e ele joga a primeira carta da mão em você.
func _bot_turn() -> void:
	_state.turn_index = 1
	if CardSystem.play(_state, 1, 0, -1, 0) == "":
		print("ERRO  o bot não jogou: ", CardSystem.why_not(_state, 1, 0, 0))
	_main.call("_show_turn", [_state.last_play] as Array[Dictionary])


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var duo: bool = "--2v2" in OS.get_cmdline_user_args()
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	root.scaling_3d_scale = 0.5
	await _wait(0.5)
	_main.call("_start_match", "2v2_bots" if duo else "vs_bot", 1)
	_state = _main.get("state")
	_state.is_break = false
	_state.one_screen = true # qualquer um joga a qualquer hora, só para as fotos
	await _wait(4.0)
	var shots: Dictionary = {
		"inverteram": func() -> void:
			await _deal(0, "inverted_cue", "mirror", 1)
			_play(0, 1),
		"inverti": func() -> void:
			await _deal(1, "inverted_cue", "mirror", 0)
			_play(1, 0),
		"bloqueei": func() -> void:
			await _deal(1, "one_eye", "chalk_shield", 0)
			_play(1, 0),
		"bloquearam": func() -> void:
			await _deal(0, "one_eye", "chalk_shield", 1)
			_play(0, 1),
		"levei": func() -> void:
			await _deal(1, "inverted_cue")
			_play(1, 0),
		"joguei": func() -> void:
			await _deal(0, "inverted_cue")
			_play(0, 1),
		"roubo_espelho": func() -> void:
			await _deal(1, "light_fingers", "mirror", 0)
			_state.card_slots[0]["hand"][0] = "chalk_shield"
			_bot_turn(),
		"roubo_escudo": func() -> void:
			await _deal(1, "light_fingers", "chalk_shield", 0)
			_bot_turn(),
		"roubo": func() -> void:
			await _deal(1, "light_fingers")
			_bot_turn(),
		"roubei": func() -> void:
			await _deal(0, "light_fingers")
			_play(0, 1)
			_main.call("_on_steal_chosen", "magnet"),
		"imposto": func() -> void:
			await _deal(1, "chalk_tax")
			_bot_turn(),
		"poder": func() -> void:
			await _deal(0, "")
			_state.card_slots[0]["power"] = "hellfire"
			_state.card_slots[0]["charge"] = 100
			_main.call("_refresh_cards")
			await _wait(0.8)
			_main.call("_use_power"),
		"ganhei": func() -> void:
			await _deal(0, "")
			var camera := _main.get("_camera") as Camera3D
			var hole: Vector2 = camera.unproject_position(TableView.to_world(Vector2(1.135, 0.575)))
			_main.get("_hud").flights.gain(2, hole, _main.call("_player_spot", 0))
			_main.get("_hud").announce_cards("Você ganhou", ["turbo", "magnet"] as Array[String])
			_state.card_slots[0]["hand"].append_array(["turbo", "magnet"])
			_main.call("_refresh_cards"),
		"maluco": func() -> void:
			await _deal(0, "crazy_deck")
			_play(0, -1),
	}
	for shot: String in shots:
		if only != "" and not shot in only.split(","):
			continue
		await (shots[shot] as Callable).call()
		await _strip(shot)
	quit()
