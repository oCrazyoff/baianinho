extends Node3D
## Cena principal do protótipo: liga simulação, regras, bot, visual 3D, input e HUD.
## A partida roda localmente (sem rede ainda). O fluxo é o mesmo que o servidor
## vai usar: intenção de tacada -> simulação -> regras -> próximo turno.

const C = preload("res://simulation/constants.gd")

enum Phase { MENU, AIMING, BOT_THINKING, ROLLING, GAME_OVER }

var phase: int = Phase.MENU
var state: MatchState
var _events: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _mode: String = ""

var _table: TableView
var _aim: AimController
var _hud: Hud
var _camera: Camera3D


func _ready() -> void:
	_build_world()
	_table = TableView.new()
	add_child(_table)
	_aim = AimController.new()
	_aim.camera = _camera
	add_child(_aim)
	_aim.aim_changed.connect(_on_aim_changed)
	_aim.power_changed.connect(_on_power_changed)
	_aim.shot_requested.connect(_on_shot_requested)
	_hud = Hud.new()
	add_child(_hud)
	_hud.start_requested.connect(_start_match)
	_hud.menu_requested.connect(_back_to_menu)
	_back_to_menu()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.09, 0.1, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.8)
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-70, 20, 0)
	light.light_energy = 1.1
	light.shadow_enabled = true
	add_child(light)

	_camera = Camera3D.new()
	_camera.fov = 50
	add_child(_camera)
	_camera.position = Vector3(0, 2.0, 1.0)
	_camera.look_at(Vector3(0, 0, 0.1))


func _start_match(mode: String, difficulty: int) -> void:
	_mode = mode
	var players: Array[Dictionary] = []
	match mode:
		"vs_bot":
			players = [
				{"name": "Você", "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": "Bot (%s)" % BotPlayer.difficulty_name(difficulty), "side": 1, "is_bot": true, "difficulty": difficulty},
			]
		"2v2_bots":
			players = [
				{"name": "Você", "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": "Bot B1", "side": 1, "is_bot": true, "difficulty": difficulty},
				{"name": "Bot aliado", "side": 0, "is_bot": true, "difficulty": difficulty},
				{"name": "Bot B2", "side": 1, "is_bot": true, "difficulty": difficulty},
			]
		_:
			players = [
				{"name": "Jogador 1", "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": "Jogador 2", "side": 1, "is_bot": false, "difficulty": difficulty},
			]
	state = MatchState.create(players)
	_rng.seed = Time.get_ticks_usec()
	_table.reset_balls()
	_table.sync_balls(state.balls)
	_hud.show_game()
	_begin_turn()


func _back_to_menu() -> void:
	phase = Phase.MENU
	_aim.enabled = false
	if state == null:
		state = MatchState.create([{"name": "", "side": 0, "is_bot": false, "difficulty": 0}])
		_table.sync_balls(state.balls)
	_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_hud.show_menu()


func _side_label(side: int) -> String:
	if state.players.size() > 2:
		return "Time %s" % ["A", "B"][side]
	for p: Dictionary in state.players:
		if int(p["side"]) == side:
			return p["name"]
	return ""


func _refresh_hud() -> void:
	var p: Dictionary = state.current_player()
	var group: String = MatchState.group_name(state.side_groups[state.current_side()])
	var suffix: String = " (%s)" % _side_label(state.current_side()) if state.players.size() > 2 else ""
	_hud.set_turn("Vez de: %s%s — %s" % [p["name"], suffix, group])
	if state.side_groups[0] == MatchState.Group.NONE:
		_hud.set_groups("Mesa aberta: a primeira bola encaçapada define o grupo")
	else:
		var parts: PackedStringArray = []
		for side: int in 2:
			var g: int = state.side_groups[side]
			parts.append("%s: %s (faltam %d)" % [_side_label(side), MatchState.group_name(g), state.remaining_in_group(g)])
		_hud.set_groups("   •   ".join(parts))


func _begin_turn() -> void:
	_refresh_hud()
	var p: Dictionary = state.current_player()
	var cue_pos: Vector2 = state.ball(0).pos
	_aim.cue_pos = cue_pos
	if bool(p["is_bot"]):
		phase = Phase.BOT_THINKING
		_aim.enabled = false
		_run_bot_turn()
	else:
		phase = Phase.AIMING
		# Mira inicial: na direção da bola legal mais próxima
		var targets := state.legal_targets()
		if not targets.is_empty():
			_aim.angle = 0.0 if state.is_break else (state.ball(targets[0]).pos - cue_pos).angle()
		_aim.enabled = true
		_table.update_cue(cue_pos, _aim.angle, 0.0, true)


func _run_bot_turn() -> void:
	var cue_pos: Vector2 = state.ball(0).pos
	_table.update_cue(cue_pos, _aim.angle, 0.0, true)
	await get_tree().create_timer(0.6).timeout
	if phase != Phase.BOT_THINKING:
		return
	var difficulty: int = int(state.current_player()["difficulty"])
	var shot: Dictionary = BotPlayer.choose_shot(state.clone(), difficulty, _rng)
	# Anima o taco girando até o ângulo e puxando para trás
	var from_angle: float = _aim.angle
	var to_angle: float = float(shot["angle"])
	var t: float = 0.0
	while t < 1.0:
		t += get_process_delta_time() / 0.7
		var a: float = lerp_angle(from_angle, to_angle, ease(minf(t, 1.0), -2.0))
		_table.update_cue(cue_pos, a, 0.0, true)
		await get_tree().process_frame
		if phase != Phase.BOT_THINKING:
			return
	t = 0.0
	while t < 1.0:
		t += get_process_delta_time() / 0.5
		var pw: float = float(shot["power"]) * minf(t, 1.0)
		_table.update_cue(cue_pos, to_angle, pw, true)
		_hud.set_power(pw)
		await get_tree().process_frame
		if phase != Phase.BOT_THINKING:
			return
	_aim.angle = to_angle
	_shoot(to_angle, float(shot["power"]))


func _on_aim_changed(angle: float) -> void:
	if phase == Phase.AIMING:
		_table.update_cue(state.ball(0).pos, angle, _aim.power, true)


func _on_power_changed(power: float) -> void:
	_hud.set_power(power)
	if phase == Phase.AIMING:
		_table.update_cue(state.ball(0).pos, _aim.angle, power, true)


func _on_shot_requested(angle: float, power: float) -> void:
	if phase == Phase.AIMING:
		_shoot(angle, power)


func _shoot(angle: float, power: float) -> void:
	_aim.enabled = false
	_hud.set_power(0.0)
	_hud.set_message("")
	_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_events.clear()
	PhysicsStep.strike(state.balls, angle, power)
	phase = Phase.ROLLING


func _physics_process(_delta: float) -> void:
	if phase != Phase.ROLLING:
		return
	var moving: bool = PhysicsStep.tick(state.balls, _events)
	_table.sync_balls(state.balls)
	if not moving:
		_finish_shot()


func _finish_shot() -> void:
	var result: Dictionary = Rules.resolve_shot(state, _events)
	_table.sync_balls(state.balls)
	if result["game_over"]:
		phase = Phase.GAME_OVER
		var winner: String = _side_label(int(result["winner_side"]))
		_hud.set_message(result["message"])
		_hud.show_game_over("%s\n%s venceu!" % [result["message"], winner])
		return
	_hud.set_message(result["message"])
	_begin_turn()
