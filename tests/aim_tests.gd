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


## Arrastar na tela só mira: não dá força nem taca. A barra continua tacando.
static func power_only_from_bar() -> String:
	var aim := AimController.new()
	aim.enabled = true
	var seen: Dictionary = {"power": 0.0, "shots": 0}
	aim.power_changed.connect(func(p: float) -> void: seen["power"] = maxf(seen["power"], p))
	aim.shot_requested.connect(func(_a: float, _p: float) -> void: seen["shots"] += 1)
	var problem: String = ""
	for move: Vector2 in [Vector2(0, 300), Vector2(0, -300), Vector2(200, 250), Vector2(300, 20)]:
		_drag(aim, move)
	if seen["power"] > 0.0 or seen["shots"] > 0:
		problem = "arrastar na tela mexeu na força"
	elif aim.angle == 0.0:
		problem = "arrastar para os lados não mirou"
	var before: float = aim.angle
	_drag(aim, Vector2(0, 200))
	if aim.angle != before:
		problem = "arrastar para baixo mexeu na mira"
	aim.set_external_power(0.6)
	aim.release_power()
	if seen["shots"] != 1:
		problem = "a barra de força não tacou"
	aim.free()
	return problem


static func _slide(bar: AimSlider, x: float, press: int = 0) -> void:
	var e: InputEventMouse = InputEventMouseMotion.new() if press == 0 else InputEventMouseButton.new()
	if press != 0:
		(e as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(e as InputEventMouseButton).pressed = press > 0
	e.position = Vector2(x, 20)
	bar._gui_input(e)


## A barra de mira: fina perto do centro, segue girando na ponta e, ao soltar, a mira fica.
static func slider_turns() -> String:
	var aim := AimController.new()
	var bar := AimSlider.new()
	bar.turned.connect(aim.turn)
	var problem: String = ""
	_slide(bar, 200, 1)
	_slide(bar, 260)
	_slide(bar, 260, -1)
	if aim.angle != 0.0:
		problem = "mirou fora da vez"
	aim.enabled = true
	_slide(bar, 230, 1)
	if aim.angle != 0.0:
		problem = "a mira pulou só de encostar"
	_slide(bar, 231)
	if aim.angle <= 0.0 or aim.angle > deg_to_rad(0.1):
		problem = "1 pixel girou %.3f graus" % rad_to_deg(aim.angle)
	_slide(bar, 600)
	var edge: float = aim.angle
	if edge < deg_to_rad(40.0):
		problem = "a barra inteira girou só %.1f graus" % rad_to_deg(edge)
	bar._process(0.5)
	if aim.angle < edge + 0.3:
		problem = "parou de girar na ponta"
	var last: float = aim.angle
	_slide(bar, 600, -1)
	for i: int in 60:
		bar._process(0.05)
	if aim.angle != last or float(bar.get("_x")) != 0.0:
		problem = "soltar mexeu na mira ou o puxador não voltou"
	_slide(bar, 10, 1)
	_slide(bar, 10, -1)
	if absf(last - aim.angle - AimSlider.TAP) > 0.00001 or aim.power != 0.0:
		problem = "a seta não deu um toquinho"
	bar.free()
	aim.free()
	return problem
