extends SceneTree
## Ferramenta de desenvolvimento: o efeito da bola no celular. Toca com o dedo no efeito pequeno,
## arrasta na bola grande, fecha tocando fora e confere que a mira não mexeu. Print em user://spin_big.png.
##   Godot --path . --resolution 1600x720 --script res://tests/spin_check.gd

var _main: Node
var _bad: int = 0


func _initialize() -> void:
	_go()


func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "ERRO  ", what)
	_bad += int(not ok)


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)
	await create_timer(0.15).timeout


func _slide(from: Vector2, to: Vector2) -> void:
	for i: int in 6:
		var e := InputEventScreenDrag.new()
		e.position = root.get_final_transform() * from.lerp(to, (i + 1) / 6.0)
		e.relative = (to - from) / 6.0
		Input.parse_input_event(e)
		await create_timer(0.03).timeout


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.0).timeout
	_main.call("_start_match", "vs_bot", 1)
	while not (_main.call("_is_my_turn") and int(_main.get("phase")) == 1):
		await create_timer(0.2).timeout
	await create_timer(2.5).timeout
	var hud: Hud = _main.get("_hud")
	var small: SpinPicker = hud.get("_spin_picker")
	var window: SpinWindow = hud.get("_spin_window")
	var big: SpinPicker = window.get("_ball")
	var aim: AimController = _main.get("_aim")
	var angle: float = aim.angle
	var at: Vector2 = small.get_global_rect().get_center()
	await _finger(at + Vector2(30, 10), true)
	await _finger(at + Vector2(30, 10), false)
	_expect(window.is_open(), "tocar no pequeno abre o grande")
	_expect(small.spin == Vector2.ZERO, "o toque que abre não muda o efeito")
	var c: Vector2 = big.get_global_rect().get_center()
	await _finger(c, true)
	await _slide(c, c + Vector2(80, 110))
	await _finger(c + Vector2(80, 110), false)
	var spin: Vector2 = _main.get("_spin")
	_expect(spin.x > 0.3 and spin.y < -0.5 and small.spin == spin, "arrastar escolhe o ponto: %s" % spin)
	print("bola na tela: %d px de %d" % [big.size.x, root.get_visible_rect().size.y])
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("user://spin_big.png")
	await _finger(c, true)
	await _slide(c, c + Vector2(0, -900))
	await _finger(c + Vector2(0, -900), false)
	_expect((_main.get("_spin") as Vector2).is_equal_approx(Vector2(0, 1)) and window.is_open(), "passar da borda para na borda")
	await _finger(Vector2(12, c.y), true)
	await _finger(Vector2(12, c.y), false)
	_expect(not window.is_open(), "tocar fora fecha")
	_expect(is_equal_approx(aim.angle, angle) and aim.power == 0.0, "a mira e a força não mexeram")
	await _finger(at, true)
	await _finger(at, false)
	hud.set_spin_visible(false)
	_expect(not window.is_open(), "acabou a vez: fecha sozinho")
	hud.set_spin_visible(true)
	# Mouse: direto na bola pequena
	for down: bool in [true, false]:
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.pressed = down
		m.position = root.get_final_transform() * (at + Vector2(30, 0))
		Input.parse_input_event(m)
		await create_timer(0.1).timeout
	_expect(not window.is_open() and small.spin.x > 0.4, "com o mouse continua direto no pequeno")
	print("EFEITO OK" if _bad == 0 else "EFEITO com %d erros" % _bad)
	quit(_bad)
