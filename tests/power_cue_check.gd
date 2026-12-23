extends SceneTree
## Prints do efeito de cada poder no taco, com a barra cheia (user://power_<id>.png). Sem --headless.
var _main: Node

func _initialize() -> void:
	_go()

func _wait(t: float) -> void:
	await create_timer(t).timeout

func _save(n: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://power_%s.png" % n)
	print("salvo ", n)

func _look_at_char(ch: Node3D) -> void:
	var cue: Node3D = ch.get("_carried")
	var c: Vector3 = cue.global_position
	var out := Vector3(c.x, 0, c.z).normalized()
	var side := Vector3(out.z, 0, -out.x)
	var tr := Transform3D(Basis.IDENTITY, c + out * 0.9 + side * 1.3 + Vector3(0, 0.15, 0)).looking_at(c + Vector3(0, 0.05, 0), Vector3.UP)
	var hud: Variant = _main.get("_hud")
	if hud != null:
		hud.set("visible", false)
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
	for i: int in 60:
		await _wait(0.2)
		if _main.call("_is_my_turn"):
			break
	await _wait(2.5)
	var s: MatchState = _main.get("state")
	print("poder ligado: ", CardSystem.has_power(s))
	# Barra quase cheia: nada no taco
	s.card_slots[1]["charge"] = 90
	var chars: Array = _main.get("_characters")
	_look_at_char(chars[1])
	await _wait(1.5)
	await _save("quase")
	s.card_slots[1]["charge"] = 100
	for id: String in CardLibrary.power_ids():
		s.card_slots[1]["power"] = id
		_look_at_char(chars[1])
		await _wait(1.6)
		await _save(id)
	# Distância da mesa: os dois com a barra cheia
	s.card_slots[0]["charge"] = 100
	s.card_slots[0]["power"] = "whirlpool"
	s.card_slots[1]["power"] = "hellfire"
	var p0: Vector3 = (chars[0] as Node3D).global_position
	var p1: Vector3 = (chars[1] as Node3D).global_position
	var mid: Vector3 = (p0 + p1) * 0.5
	var far: Transform3D = _main.call("_look_transform", Vector3(0.0, 1.5, 2.6), Vector3(0.0, 0.3, 0.0))
	_main.set("_cam_target", far)
	_main.set("_cam_smoothed", far)
	await _wait(1.6)
	await _save("longe")
	await _wait(0.5)
	far = _main.call("_look_transform", Vector3(0.0, 1.5, -2.6), Vector3(0.0, 0.3, 0.0))
	_main.set("_cam_target", far)
	_main.set("_cam_smoothed", far)
	await _wait(1.6)
	await _save("longe2")
	quit()
