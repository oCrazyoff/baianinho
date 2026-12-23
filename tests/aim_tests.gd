class_name AimTests
extends RefCounted
## Testes dos controles da mira.


static func _drag(aim: AimController, move: Vector2) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	aim._unhandled_input(press)
	for i: int in 10:
		var motion := InputEventMouseMotion.new()
		motion.relative = move * 0.1
		aim._unhandled_input(motion)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	aim._unhandled_input(release)


## Arrastar na tela mira ou olha, mas não dá força nem taca. A barra continua tacando.
static func power_only_from_bar() -> String:
	var aim := AimController.new()
	aim.enabled = true
	var seen: Dictionary = {"power": 0.0, "shots": 0, "look": 0.0}
	aim.power_changed.connect(func(p: float) -> void: seen["power"] = maxf(seen["power"], p))
	aim.shot_requested.connect(func(_a: float, _p: float) -> void: seen["shots"] += 1)
	aim.look_moved.connect(func(x: float) -> void: seen["look"] += x)
	var problem: String = ""
	for move: Vector2 in [Vector2(0, 300), Vector2(0, -300), Vector2(200, 250), Vector2(300, 20)]:
		_drag(aim, move)
	if seen["power"] > 0.0 or seen["shots"] > 0:
		problem = "arrastar na tela mexeu na força"
	elif aim.angle == 0.0:
		problem = "arrastar para os lados não mirou"
	seen["look"] = 0.0
	_drag(aim, Vector2(0, 200))
	if seen["look"] >= 0.0:
		problem = "arrastar para baixo não olhou para baixo"
	aim.set_external_power(0.6)
	aim.release_power()
	if seen["shots"] != 1:
		problem = "a barra de força não tacou"
	aim.free()
	return problem
