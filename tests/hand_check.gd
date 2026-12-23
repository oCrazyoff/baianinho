extends SceneTree
## Ferramenta de desenvolvimento: prints da barra de mira, da mão na sua vez e na do inimigo, da escolha da Mão
## Leve e da branca sendo arrastada depois da falta. Salva em user://hand_*.png e mede o arraste.
##   Godot --path . --script res://tests/hand_check.gd

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://hand_%s.png" % shot)


func _give(ids: Array[String]) -> void:
	var s: MatchState = _main.get("state")
	s.card_slots[0]["hand"] = ids.duplicate()
	s.card_slots[0]["chalk"] = 5
	_main.call("_refresh_hand")


func _mouse(at: Vector2, pressed: bool, moving: bool) -> void:
	var e: InputEventMouse
	if moving:
		e = InputEventMouseMotion.new()
	else:
		e = InputEventMouseButton.new()
		(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(e as InputEventMouseButton).pressed = pressed
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	Input.parse_input_event(e)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.0)
	_main.call("_start_match", "2v2_bots" if OS.get_cmdline_user_args().has("--2v2") else "vs_bot", 0)
	await _wait(3.0)
	var hand: Array[String] = ["long_aim", "one_eye", "light_fingers", "blocked_pocket"]
	_give(hand)
	await _wait(0.8)
	await _save("mine")
	# Barra de mira, com o mouse de verdade
	var bar: AimSlider = _main.get("_aim_slider")
	var aim: AimController = _main.get("_aim")
	var mid: Vector2 = bar.global_position + bar.size * 0.5
	_mouse(mid, true, false)
	await process_frame
	for px: int in [10, 60, 110]:
		_mouse(mid + Vector2(px, 0), true, true)
		await process_frame
		await process_frame
		print("barra em %d px: %.2f graus" % [px, rad_to_deg(aim.angle)])
	await _wait(0.6)
	await _save("slider")
	_mouse(mid + Vector2(110, 0), false, false)
	await process_frame
	var kept: float = aim.angle
	await _wait(0.6)
	print("soltou e ficou: ", kept == aim.angle, ", força: ", aim.power)
	_mouse(mid + Vector2(-175, 0), true, false)
	await process_frame
	_mouse(mid + Vector2(-175, 0), false, false)
	await process_frame
	print("toque na seta: %.2f graus" % rad_to_deg(aim.angle - kept))
	var few: Array[String] = ["long_aim", "one_eye"]
	_give(few)
	await _wait(0.8)
	await _save("slider_few")
	_give(hand)
	aim.angle = 0.0
	var s: MatchState = _main.get("state")
	# Falta do outro: arrastar a branca em linha reta por cima do triângulo
	s.cue_free = true
	_main.call("_show_turn")
	await _wait(3.5)
	var placer: CuePlacer = (_main.get("_hud") as Hud).placer
	var cam: Camera3D = _main.get("_camera")
	var from: Vector2 = placer.get("_at")
	var to: Vector2 = cam.unproject_position(TableView.to_world(s.ball(8).pos)) + Vector2(60, 14)
	_mouse(from + Vector2(20, 0), true, false)
	await process_frame
	await process_frame
	print("pegou a 20 px do centro: a bola andou %.1f px" % from.distance_to(placer.get("_at")))
	var worst: float = 0.0
	for i: int in 121:
		var before: Vector2 = s.ball(0).pos
		_mouse(from.lerp(to, i / 120.0) + Vector2(20, 0), true, true)
		await process_frame
		worst = maxf(worst, before.distance_to(s.ball(0).pos))
		if i == 100:
			await _save("place")
	print("maior passo da bola: %.1f cm (o mouse anda %.1f cm por quadro)" % [worst * 100.0, 100.0 * (_main.call("_table_point", from) as Vector2).distance_to(_main.call("_table_point", to)) / 120.0])
	_mouse(to, false, false)
	s.turn_index = 1
	s.cue_free = false
	s.turn_started = false
	s.modifiers.clear()
	_main.call("_begin_turn")
	_give(hand)
	await _wait(2.6)
	await _save("enemy")
	_main.call("_on_card_play", 2)
	await _wait(1.0)
	await _save("steal")
	var picker: StealPicker = (_main.get("_hud") as Hud).steal_picker
	print("escolha aberta: ", picker.visible, " mão: ", picker.get("_ids"))
	await _wait(4.0)
	print("bot esperou: ", int(_main.get("phase")) == 2)
	picker.call("_choose", (picker.get("_ids") as Array)[0])
	await _wait(0.8)
	print("minha mão: ", CardSystem.hand(s, 0), " fechou: ", not picker.visible)
	await _save("stolen")
	quit()
