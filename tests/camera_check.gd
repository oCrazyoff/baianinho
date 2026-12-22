extends SceneTree
## Ferramenta de desenvolvimento: confere a câmera da tacada, o ângulo do taco e o pulo.
## Rodar (sem --headless): Godot --path . --script res://tests/camera_check.gd
## Prints em user://cam_<caso>.png

const C = preload("res://simulation/constants.gd")

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://cam_%s.png" % shot)
	print("salvo ", shot)


## Põe a branca num lugar e mira, como se fosse a sua vez.
func _aim_at(pos: Vector2, angle: float) -> void:
	var s: MatchState = _main.get("state")
	s.ball(0).pos = pos
	(_main.get("_table") as TableView).sync_balls(s.balls)
	_main.get("_aim").set("angle", angle)
	_main.call("_place_characters", angle, false)
	_main.call("_update_cue", pos, angle, 0.0, true, true)
	_main.call("_set_camera_shot", pos, angle)
	_main.set("_cam_smoothed", _main.get("_cam_target"))
	await _wait(0.5)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_main.call("_start_match", "vs_bot", 1)
	for i: int in 60:
		await _wait(0.2)
		if _main.call("_is_my_turn"):
			break
	var s: MatchState = _main.get("state")
	s.is_break = false
	# 1) Branca colada na tabela de perto: o cabo não pode tapar a tela
	await _aim_at(Vector2(0.1, C.HALF_W - C.BALL_RADIUS - 0.005), -PI * 0.5)
	await _save("tabela_perto")
	await _aim_at(Vector2(-C.HALF_L + C.BALL_RADIUS + 0.005, 0.1), 0.0)
	await _save("tabela_curta")
	# 2) Olhando para cima e para baixo
	await _aim_at(Vector2(-0.5, 0.0), 0.0)
	_main.call("_on_look_moved", 0.35)
	_main.set("_cam_smoothed", _main.get("_cam_target"))
	await _wait(0.3)
	await _save("olha_cima")
	_main.call("_on_look_moved", -0.8)
	_main.set("_cam_smoothed", _main.get("_cam_target"))
	await _wait(0.3)
	await _save("olha_baixo")
	_main.call("_on_look_moved", 0.45)
	# 3) Taco inclinado no máximo, com o traçado da Mira Longa (bola na frente)
	var blocker: SimBall = null
	for b: SimBall in s.balls:
		if b.id != 0 and not b.pocketed:
			blocker = b
			break
	blocker.pos = Vector2(-0.25, 0.0)
	(_main.get("_table") as TableView).sync_balls(s.balls)
	var flags: Dictionary = _main.get("_flags")
	flags["guide"] = 2
	_main.call("_on_elevation_changed", C.MAX_ELEVATION)
	(_main.get("_elev_slider") as ElevationSlider).value = 1.0
	_main.get("_aim").set("power", 0.9)
	_main.set("_guide_dirty", true)
	_main.set("_cam_smoothed", _main.get("_cam_target"))
	await _wait(1.0)
	await _save("pulo_mira")
	# 4) Vista de cima na sua vez (com o traçado)
	_main.call("_toggle_view")
	_main.set("_cam_smoothed", _main.get("_cam_target"))
	await _wait(1.0)
	await _save("de_cima")
	_main.call("_toggle_view")
	await _wait(0.5)
	# 5) A tacada com pulo: um print no meio do voo, de lado
	_main.call("_shoot", 0.0, 0.9)
	await _wait(0.42)
	var tr := Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.25, 0.9)).looking_at(Vector3(-0.15, 0.05, 0.0), Vector3.UP)
	_main.set("_cam_target", tr)
	_main.set("_cam_smoothed", tr)
	_main.set("_first_person", false)
	await process_frame
	await _save("pulo_voo")
	await _wait(2.0)
	quit()
