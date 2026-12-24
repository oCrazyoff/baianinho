extends SceneTree
## Ferramenta de desenvolvimento: a barra de mira não pode tapar a branca em nenhum lugar da
## mesa, para nenhum lado, com qualquer ângulo do taco. Rodar em vários tamanhos de janela:
##   Godot --resolution 1280x720 --path . --script res://tests/slider_check.gd

const C = preload("res://simulation/constants.gd")


func _initialize() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	main.call("_start_match", "vs_bot", 1)
	for i: int in 60:
		await create_timer(0.2).timeout
		if main.call("_is_my_turn") and main.get("_first_person"):
			break
	var s: MatchState = main.get("state")
	var table: TableView = main.get("_table")
	var camera: Camera3D = main.get("_camera")
	var slider: Control = main.get("_aim_slider")
	var bar: Rect2 = slider.get_global_rect()
	bar.position.y = root.get_visible_rect().size.y - float(main.get("AIM_SLIDER_UP")) # o mais alto que ela fica
	var worst: float = INF
	var worst_case: String = ""
	var bad: int = 0
	var total: int = 0
	var lx: float = C.HALF_L - C.BALL_RADIUS - 0.002
	var ly: float = C.HALF_W - C.BALL_RADIUS - 0.002
	for lift: float in [0.0, C.MAX_ELEVATION]:
		table.cue_elevation = lift
		for ix: int in 9:
			for iy: int in 5:
				for ia: int in 24:
					var pos := Vector2(lerpf(-lx, lx, ix / 8.0), lerpf(-ly, ly, iy / 4.0))
					var angle: float = TAU * ia / 24.0
					main.call("_set_camera_shot", pos, angle)
					camera.transform = main.get("_cam_target")
					var ball: Vector3 = TableView.to_world(pos)
					var at: Vector2 = camera.unproject_position(ball)
					var r: float = at.distance_to(camera.unproject_position(ball + camera.global_basis.x * C.BALL_RADIUS))
					var gap: float = bar.position.y - at.y - r
					total += 1
					bad += int(gap < 0.0)
					if gap < worst:
						worst = gap
						worst_case = "%s %.0f graus, taco %.2f" % [pos, rad_to_deg(angle), lift]
	print("%s  tela %s: %d de %d tapadas, menor folga %.0f px em %s" % ["ok  " if bad == 0 else "ERRO", root.get_visible_rect().size, bad, total, worst, worst_case])
	# Um print no pior caso de antes: branca colada na quina, mirando para dentro
	table.cue_elevation = 0.0
	s.is_break = false
	s.ball(0).pos = Vector2(-lx, ly)
	table.sync_balls(s.balls)
	main.get("_aim").set("angle", -0.9)
	main.call("_place_characters", -0.9, false)
	main.call("_update_cue", s.ball(0).pos, -0.9, 0.0, true, true)
	main.call("_set_camera_shot", s.ball(0).pos, -0.9)
	main.set("_cam_smoothed", main.get("_cam_target"))
	await create_timer(0.6).timeout
	print("barra visível: ", slider.visible)
	root.get_viewport().get_texture().get_image().save_png("user://slider_%d.png" % int(root.get_visible_rect().size.x))
	quit()
