extends SceneTree
## Ferramenta de desenvolvimento: confere se a seta do nome aponta para a cabeça de quem está
## na vez, com o personagem em toda a volta da mesa e nas duas câmeras de assistir.
## Rodar (sem --headless): Godot --path . --script res://tests/tag_check.gd
## Prints em user://tag_<caso>.png

const C = preload("res://simulation/constants.gd")

var _main: Node
var _bad: int = 0


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _check(shot: String) -> void:
	await _wait(0.7)
	var tags: NameTags = (_main.get("_hud") as Hud).get("_tags")
	var turn: int = (_main.get("state") as MatchState).turn_index
	for t: Dictionary in tags.get("_tags"):
		var box: Rect2 = tags.get("_placed")[t["id"]]["box"]
		var tri: PackedVector2Array = NameTags.arrow(box, t["head"], NameTags.ARROW)
		var gap: float = box.get_center().distance_to(t["head"]) - float(t["radius"])
		if t["active"]:
			print("%s: cabeça em %s (raio %d), etiqueta em %s, %d px da cabeça%s" % [shot, (t["head"] as Vector2).round(), t["radius"], box.get_center().round(), gap, "" if not tri.is_empty() else ", sem seta"])
		if not Rect2(Vector2.ZERO, tags.size).encloses(box):
			_bad += 1
			print("   ERRADO: fora da tela ", t["text"])
	if not tags.get("_tags").any(func(t: Dictionary) -> bool: return t["id"] == turn):
		_bad += 1
		print("%s ERRADO: quem está na vez ficou sem etiqueta" % shot)
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://tag_%s.png" % shot)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_main.call("_start_match", "2v2_bots", 1)
	await _wait(0.5)
	var s: MatchState = _main.get("state")
	s.is_break = false
	s.turn_index = 1
	_main.set("_bot_plan", 9999) # o bot não taca durante a conferência
	_main.set("phase", 2)
	_main.call("_refresh_hud")
	for view: String in ["top", "free"]:
		_main.set("watch_mode", view)
		for i: int in 8:
			var angle: float = i * PI / 4.0
			s.ball(0).pos = Vector2(0.7, 0.3) if i % 2 == 0 else Vector2(-0.7, -0.3)
			(_main.get("_table") as TableView).sync_balls(s.balls)
			_main.get("_aim").set("angle", angle)
			_main.call("_place_characters", angle, false)
			_main.call("_update_cue", s.ball(0).pos, angle, 0.0, true)
			_main.call("_apply_watch_camera")
			_main.set("_cam_smoothed", _main.get("_cam_target"))
			await _check("%s_%d" % [view, i])
	print("%d problemas" % _bad)
	quit(1 if _bad > 0 else 0)
