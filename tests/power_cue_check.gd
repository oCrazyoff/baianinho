extends SceneTree
## Prints do brilho da Barra de Poder no taco (user://power_*.png). Sem --headless.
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
	var p: Vector3 = ch.global_position
	var out := Vector3(p.x, 0, p.z).normalized()
	var tr := Transform3D(Basis.IDENTITY, p + out * 1.6 + Vector3(0, 0.9, 0) + Vector3(out.z, 0, -out.x) * 0.5).looking_at(p + Vector3(0, 0.45, 0), Vector3.UP)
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
	s.card_slots[0]["charge"] = 100
	s.card_slots[1]["charge"] = 45
	await _wait(2.5)
	await _save("mira_cheia")
	var chars: Array = _main.get("_characters")
	_look_at_char(chars[1])
	await _wait(1.5)
	await _save("rival_45")
	s.card_slots[1]["charge"] = 80
	await _wait(1.5)
	await _save("rival_80")
	s.card_slots[1]["charge"] = 100
	await _wait(1.5)
	await _save("rival_cheio")
	quit()
