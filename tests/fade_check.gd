extends SceneTree
## Ferramenta de desenvolvimento: confere o boneco ficando transparente aos poucos quando
## tapa a mesa (vista de cima, câmera livre, dupla e primeira pessoa), com chapéus grandes.
## Rodar (sem --headless): Godot --path . --script res://tests/fade_check.gd
## Prints em user://fade_<caso>.png

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://fade_%s.png" % shot)
	print("salvo ", shot)


func _open(mode: String, hat: String) -> MatchState:
	if _main != null:
		_main.queue_free()
		await _wait(0.3)
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	Input.warp_mouse(Vector2(4, 4))
	(_main.get("profile") as PlayerProfile).outfit = {"hat": hat}
	(_main.get("profile") as PlayerProfile).cards_on = false
	_main.call("_start_match", mode, 1)
	await _wait(0.5)
	var s: MatchState = _main.get("state")
	s.is_break = false
	_main.set("_bot_plan", 9999) # o bot não taca durante a conferência
	return s


## Branca perto da borda da câmera e taco apontando para o fundo: quem joga fica entre a
## câmera de cima e a mesa.
func _pose(s: MatchState, turn: int, pos: Vector2, angle: float) -> void:
	s.turn_index = turn
	s.ball(0).pos = pos
	(_main.get("_table") as TableView).sync_balls(s.balls)
	_main.set("phase", 1 if turn == 0 else 2)
	_main.call("_refresh_hud")
	_main.get("_aim").set("angle", angle)
	_main.call("_place_characters", angle, false)
	_main.call("_update_cue", pos, angle, 0.0, true, true)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	for hat: String in ["straw_hat", "cowboy", "top_hat"]:
		var s := await _open("vs_bot", hat)
		await _pose(s, 0, Vector2(0.25, 0.42), -PI * 0.5)
		await _wait(2.5) # a faixa da vez sai
		_main.call("_toggle_view")
		print("de cima: ", _main.get("_aim_top"))
		await process_frame
		_main.set("_cam_smoothed", _main.get("_cam_target"))
		await _wait(0.06)
		await _save("cima_%s_inicio" % hat)
		await _wait(0.9)
		await _save("cima_%s" % hat)
	# Primeira pessoa: o próprio boneco sai aos poucos
	var s1: MatchState = _main.get("state")
	_main.call("_toggle_view")
	await _wait(0.12)
	await _save("primeira_meio")
	await _wait(1.2)
	await _save("primeira")
	# Dupla: o adversário entre a câmera e a mesa, vista de cima e livre
	var s2 := await _open("2v2_bots", "cowboy")
	await _pose(s2, 1, Vector2(-0.4, 0.42), -PI * 0.5)
	await _wait(2.5)
	for view: String in ["top", "free"]:
		_main.set("watch_mode", view)
		_main.call("_apply_watch_camera")
		_main.set("_cam_smoothed", _main.get("_cam_target"))
		await _wait(1.0)
		await _save("dupla_%s" % view)
	quit(0)
