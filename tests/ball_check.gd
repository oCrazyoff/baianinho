extends SceneTree
## Ferramenta de desenvolvimento: o balão de cada bola, com o mouse e com o toque. Salva em
## user://ball_*.png e escreve o que apareceu.
##   Godot --path . --script res://tests/ball_check.gd

var _main: Node
var _state: MatchState


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _mouse(at: Vector2, touch: bool, button: int = 0, pressed: bool = false) -> void:
	var e: InputEventMouse
	if button == 0:
		e = InputEventMouseMotion.new()
		(e as InputEventMouseMotion).relative = Vector2.ONE
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	else:
		e = InputEventMouseButton.new()
		(e as InputEventMouseButton).button_index = button
		(e as InputEventMouseButton).pressed = pressed
	e.position = at
	e.global_position = at
	if touch:
		e.device = InputEvent.DEVICE_ID_EMULATION
	Input.parse_input_event(e)
	if not touch and button == 0:
		root.warp_mouse(at)


func _where(id: int) -> Vector2:
	for b: Dictionary in _main.call("_ball_points"):
		if b["id"] == id:
			return b["at"]
	return Vector2.INF


## O que o balão mostra agora ("" = escondido).
func _shown() -> String:
	var balloon: BallBalloon = _main.get("_hud").ball_balloon
	return "%s | %s | %s" % [balloon._title.text, balloon._group.text, balloon._text.text] if balloon._on else ""


func _expect(what: String, title: String) -> void:
	var got: String = _shown()
	var ok: bool = got == "" if title == "" else got.begins_with(title)
	print("%s  %s: %s" % ["ok  " if ok else "ERRO", what, got])


func _save(shot: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://ball_%s.png" % shot)


func _hover(id: int, title: String, shot: String) -> void:
	_mouse(_where(id), false)
	await _wait(0.4)
	_expect("mouse na %d" % id, title)
	await _save(shot)


func _tap(at: Vector2, slide: float = 0.0) -> void:
	_mouse(at, true, MOUSE_BUTTON_LEFT, true)
	await _wait(0.05)
	if slide != 0.0:
		_mouse(at + Vector2(slide, 0), true, 0, true)
	_mouse(at + Vector2(slide, 0), true, MOUSE_BUTTON_LEFT, false)
	await _wait(0.4)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.5)
	_main.call("_start_match", "vs_bot", 1)
	_state = _main.get("state")
	_state.is_break = false
	_state.side_groups = [1, 2] as Array[int]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for b: SimBall in _state.balls:
		if b.id > 0:
			b.pos = Vector2(rng.randf_range(-0.2, 0.95), rng.randf_range(-0.45, 0.45))
	_state.ball(8).pos = Vector2(0.3, 0.0)
	_state.specials = {1: "gold", 10: "bomb", 5: "ice"}
	_main.get("_table").sync_balls(_state.balls)
	_main.get("_table").set_specials(_state.specials)
	await _wait(4.0)
	await _hover(8, "Bola 8", "aim_8")
	_mouse(Vector2(640, 700), false)
	await _wait(0.3)
	_expect("mouse nas cartas", "")
	_main.call("_toggle_view")
	await _wait(1.8)
	await _hover(10, "Bola Bomba", "top_bomb")
	await _hover(1, "Bola Dourada", "top_gold")
	await _hover(5, "Bola de Gelo", "top_ice")
	await _hover(3, "Bola 3", "top_3")
	await _hover(0, "Branca", "top_cue")
	var angle: float = _main.get("_aim").angle
	_main.call("_toggle_view")
	await _wait(1.8)
	await _tap(_where(8))
	_expect("toque na 8", "Bola 8")
	await _save("touch_8")
	await _tap(Vector2(640, 200))
	_expect("toque fora", "")
	if _main.get("_aim").angle != angle:
		print("ERRO  o toque mexeu na mira")
	await _tap(_where(8), 90.0)
	_expect("arrastar a partir da 8", "")
	print("ok    arrastar gira a mira" if _main.get("_aim").angle != angle else "ERRO  arrastar não girou a mira")
	quit()
