extends SceneTree
## Ferramenta de desenvolvimento: confere a pose de tacada em várias posições da branca.
## Para cada caso salva a visão da tacada (1ª pessoa) e uma vista de lado do personagem.
## Rodar (sem --headless): Godot --path . --script res://tests/pose_check.gd
## Prints em user://pose_<caso>_fp.png e user://pose_<caso>_side.png

const CASES: Array = [
	["centro", Vector2(0.0, 0.0), 0.0],
	["tabela_curta", Vector2(-0.9, 0.05), 0.0],
	["tabela_longa", Vector2(0.3, 0.42), -PI * 0.5],
	["canto", Vector2(0.85, -0.38), PI * 0.8],
	["diagonal", Vector2(-0.5, -0.3), PI * 0.2],
	["longe", Vector2(0.25, -0.05), PI],
]

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://pose_%s.png" % shot)
	print("salvo ", shot)


func _snap(pos: Vector3, look: Vector3) -> void:
	var tr := Transform3D(Basis.IDENTITY, pos).looking_at(look, Vector3.UP)
	_main.set("_first_person", false)
	_main.set("_cam_target", tr)
	_main.set("_cam_smoothed", tr)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_main.call("_start_match", "vs_bot", 1)
	await _wait(3.0)
	var s: MatchState = _main.get("state")
	s.is_break = false
	var hud: Node = _main.get("_hud")
	hud.set("visible", false)
	for c: Array in CASES:
		var name: String = c[0]
		var pos: Vector2 = c[1]
		var angle: float = c[2]
		s.ball(0).pos = pos
		(_main.get("_table") as TableView).sync_balls(s.balls)
		_main.get("_aim").set("angle", angle)
		_main.call("_place_characters", angle, false)
		_main.call("_update_cue", pos, angle, 0.0, true, true)
		_main.call("_set_camera_shot", pos, angle)
		_main.set("_cam_smoothed", _main.get("_cam_target"))
		await _wait(0.6)
		await _save(name + "_fp")
		var ch: Node3D = _main.call("_shooter")
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		var right := Vector3(-dir.z, 0.0, dir.x)
		var ball: Vector3 = TableView.to_world(pos)
		var mid: Vector3 = (ch.global_position + ball) * 0.5 + Vector3(0, 0.05, 0)
		_snap(ch.global_position + right * 1.6 + Vector3(0, 0.55, 0), ch.global_position + Vector3(0, 0.35, 0) + dir * 0.25)
		await _wait(0.3)
		await _save(name + "_side")
		_snap(ch.global_position - right * 1.6 + Vector3(0, 0.55, 0), ch.global_position + Vector3(0, 0.35, 0) + dir * 0.25)
		await _wait(0.3)
		await _save(name + "_side2")
	# Close das caçapas (canto e meio) e da mesa inteira
	var pk: Array[Vector2] = SimTable.pockets()
	for i: int in [2, 4]:
		var c3 := Vector3(pk[i].x, 0.0, pk[i].y)
		var out := Vector3(signf(pk[i].x), 0.0, signf(pk[i].y)).normalized()
		_snap(c3 - out * 0.45 + Vector3(0, 0.3, 0), c3)
		await _wait(0.3)
		await _save("cacapa_%d" % i)
	_snap(Vector3(0.0, 1.6, 2.2), Vector3(0, -0.1, 0))
	await _wait(0.3)
	await _save("mesa")
	quit()
