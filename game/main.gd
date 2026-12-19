extends Node3D
## Cena principal: liga simulação, regras, bot, salão 3D, personagens, input e HUD.
## A partida roda localmente (sem rede ainda). O fluxo é o mesmo que o servidor
## vai usar: intenção de tacada -> simulação -> regras -> próximo turno.

const C = preload("res://simulation/constants.gd")

enum Phase { MENU, AIMING, BOT_THINKING, ROLLING, GAME_OVER }

const TABLE_EDGE_X: float = C.HALF_L + 0.19
const TABLE_EDGE_Z: float = C.HALF_W + 0.19
const STAND_GAP: float = 0.22 # distância do personagem até a borda da mesa

var phase: int = Phase.MENU
var state: MatchState
var profile: PlayerProfile
var view_mode: String = "aim"
var _events: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _mode: String = ""
var _match_time: float = 0.0
var _player_looks: Array[Dictionary] = []

var _room: RoomView
var _table: TableView
var _aim: AimController
var _hud: Hud
var _camera: Camera3D
var _cam_target: Transform3D
var _characters: Array[ChibiCharacter] = []
var _lobby_characters: Array[ChibiCharacter] = []


func _ready() -> void:
	profile = PlayerProfile.load_or_create()
	_build_world()
	_room = RoomView.new()
	add_child(_room)
	_table = TableView.new()
	add_child(_table)
	_aim = AimController.new()
	_aim.camera = _camera
	add_child(_aim)
	_aim.aim_changed.connect(_on_aim_changed)
	_aim.power_changed.connect(_on_power_changed)
	_aim.shot_requested.connect(_on_shot_requested)
	_hud = Hud.new()
	_hud.profile = profile
	add_child(_hud)
	_hud.start_requested.connect(_start_match)
	_hud.menu_requested.connect(_back_to_menu)
	_hud.view_toggle_requested.connect(_toggle_view)
	_hud.power_drag.connect(func(p: float) -> void: _aim.set_external_power(p))
	_hud.power_release.connect(func(_p: float) -> void: _aim.release_power())
	_hud.profile_changed.connect(_build_lobby_characters)
	state = MatchState.create([{"name": "", "side": 0, "is_bot": false, "difficulty": 0}])
	_table.sync_balls(state.balls)
	_back_to_menu()
	_camera.transform = _cam_target


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.05, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.55, 0.9)
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-65, 30, 0)
	light.light_energy = 0.45
	light.light_color = Color(0.9, 0.85, 1.0)
	add_child(light)

	_camera = Camera3D.new()
	_camera.fov = 55
	add_child(_camera)


func _process(delta: float) -> void:
	# Câmera suave
	var t: float = 1.0 - exp(-delta * 5.0)
	_camera.transform = _camera.transform.interpolate_with(_cam_target, t)
	if phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.ROLLING]:
		_match_time += delta
		_hud.set_timer(_match_time)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_V:
		_toggle_view()


# --- câmera ---------------------------------------------------------------------

func _look_transform(pos: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos).looking_at(target, Vector3.UP)


func _set_camera_top() -> void:
	_cam_target = _look_transform(Vector3(0, 2.05, 1.05), Vector3(0, 0, 0.1))
	_room.set_lamps_visible(false)


func _set_camera_lobby() -> void:
	_cam_target = _look_transform(Vector3(-0.75, 0.3, 4.0), Vector3(0.35, -0.3, 1.3))
	_room.set_lamps_visible(true)


## Câmera por cima do ombro do personagem, olhando na direção da tacada.
func _set_camera_aim(cue_pos: Vector2, angle: float) -> void:
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var right := Vector3(-dir.z, 0.0, dir.x)
	var stand: Vector3 = _stand_position(cue_pos, angle)
	var pos: Vector3 = stand - dir * 0.55 + right * 0.75 + Vector3(0, 1.4, 0)
	pos.y = maxf(pos.y, 0.5)
	var target: Vector3 = TableView.to_world(cue_pos, 0.0) + dir * 0.55
	_cam_target = _look_transform(pos, target)
	_room.set_lamps_visible(true)


func _toggle_view() -> void:
	if phase == Phase.MENU:
		return
	view_mode = "top" if view_mode == "aim" else "aim"
	_aim.view_mode = view_mode
	_update_help()
	if phase == Phase.AIMING or phase == Phase.BOT_THINKING:
		_update_shooter(_aim.angle)


func _update_help() -> void:
	if view_mode == "aim":
		_hud.set_help("Arraste para os lados para mirar • Puxe a barra da direita para baixo e solte para tacar • V troca a câmera")
	else:
		_hud.set_help("Aponte com o mouse/dedo • Clique e arraste para trás para dar força • Solte para tacar • V troca a câmera")


# --- personagens -----------------------------------------------------------------

## Ponto no chão, fora da mesa, atrás da branca na linha da tacada.
func _stand_position(cue_pos: Vector2, angle: float) -> Vector3:
	var back := Vector2.from_angle(angle + PI)
	var tx: float = INF if is_zero_approx(back.x) else ((TABLE_EDGE_X + STAND_GAP) * signf(back.x) - cue_pos.x) / back.x
	var tz: float = INF if is_zero_approx(back.y) else ((TABLE_EDGE_Z + STAND_GAP) * signf(back.y) - cue_pos.y) / back.y
	var p: Vector2 = cue_pos + back * minf(tx, tz)
	return Vector3(p.x, RoomView.FLOOR_Y, p.y)


func _clear_characters(list: Array[ChibiCharacter]) -> void:
	for c: ChibiCharacter in list:
		c.queue_free()
	list.clear()


func _build_lobby_characters() -> void:
	_clear_characters(_lobby_characters)
	if phase != Phase.MENU:
		return
	var others: Array[int] = []
	for i: int in CharacterPresets.PRESETS.size():
		if i != profile.character:
			others.append(i)
	var spots: Array[Vector3] = [Vector3(0.45, RoomView.FLOOR_Y, 2.15), Vector3(-0.2, RoomView.FLOOR_Y, 1.55), Vector3(-0.8, RoomView.FLOOR_Y, 1.05), Vector3(1.85, RoomView.FLOOR_Y, 1.75)]
	var looks: Array[Dictionary] = [profile.look()]
	for i: int in others:
		looks.append(CharacterPresets.get_look(i))
	for i: int in looks.size():
		var ch := ChibiCharacter.new(looks[i])
		add_child(ch)
		ch.position = spots[i]
		ch.face(Vector3(-0.75, 0, 4.0) - spots[i])
		_lobby_characters.append(ch)


func _build_match_characters() -> void:
	_clear_characters(_characters)
	for i: int in state.players.size():
		var ch := ChibiCharacter.new(_player_looks[i])
		add_child(ch)
		_characters.append(ch)
	_place_waiting_characters()


## Quem não está jogando fica em pé ao lado da mesa.
func _place_waiting_characters() -> void:
	var spots: Array[Vector3] = [
		Vector3(-0.6, RoomView.FLOOR_Y, -1.25), Vector3(0.6, RoomView.FLOOR_Y, -1.25),
		Vector3(-1.9, RoomView.FLOOR_Y, -0.9), Vector3(1.9, RoomView.FLOOR_Y, -0.9),
	]
	for i: int in _characters.size():
		var ch := _characters[i]
		if i == state.turn_index and phase != Phase.ROLLING:
			continue
		ch.pose = "idle"
		ch.visible = true
		ch.position = spots[i % spots.size()]
		ch.face(-ch.position)


func _update_shooter(angle: float) -> void:
	if _characters.is_empty():
		return
	var cue_pos: Vector2 = state.ball(0).pos
	var ch := _characters[state.turn_index]
	ch.position = _stand_position(cue_pos, angle)
	ch.face(Vector3(cos(angle), 0, sin(angle)))
	ch.pose = "aim"
	ch.visible = view_mode == "aim"
	if view_mode == "aim":
		_set_camera_aim(cue_pos, angle)
	else:
		_set_camera_top()


# --- fluxo da partida ------------------------------------------------------------

func _start_match(mode: String, difficulty: int) -> void:
	_mode = mode
	_rng.seed = Time.get_ticks_usec()
	var me: String = profile.name
	var others: Array[int] = []
	for i: int in CharacterPresets.PRESETS.size():
		if i != profile.character:
			others.append(i)
	var bot_name := func(i: int) -> String: return "%s (Bot)" % CharacterPresets.PRESETS[others[i]]["name"]
	var players: Array[Dictionary] = []
	_player_looks.clear()
	match mode:
		"vs_bot":
			players = [
				{"name": me, "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": bot_name.call(0), "side": 1, "is_bot": true, "difficulty": difficulty},
			]
			_player_looks = [profile.look(), CharacterPresets.get_look(others[0])]
		"2v2_bots":
			players = [
				{"name": me, "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": bot_name.call(0), "side": 1, "is_bot": true, "difficulty": difficulty},
				{"name": bot_name.call(1), "side": 0, "is_bot": true, "difficulty": difficulty},
				{"name": bot_name.call(2), "side": 1, "is_bot": true, "difficulty": difficulty},
			]
			_player_looks = [profile.look(), CharacterPresets.get_look(others[0]), CharacterPresets.get_look(others[1]), CharacterPresets.get_look(others[2])]
		_:
			players = [
				{"name": "Jogador 1", "side": 0, "is_bot": false, "difficulty": difficulty},
				{"name": "Jogador 2", "side": 1, "is_bot": false, "difficulty": difficulty},
			]
			_player_looks = [profile.look(), CharacterPresets.get_look(others[0])]
	state = MatchState.create(players)
	_match_time = 0.0
	phase = Phase.AIMING
	_clear_characters(_lobby_characters)
	_build_match_characters()
	_table.reset_balls()
	_table.sync_balls(state.balls)
	_hud.show_game()
	_hud.set_sides([_player_looks[0], _player_looks[1]], [_side_label(0), _side_label(1)])
	_hud.set_scores(0, 0)
	_update_help()
	_begin_turn()


func _back_to_menu() -> void:
	phase = Phase.MENU
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_clear_characters(_characters)
	_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_hud.show_menu()
	_build_lobby_characters()
	_set_camera_lobby()


func _side_label(side: int) -> String:
	if state.players.size() > 2:
		return "Time %s" % ["A", "B"][side]
	for p: Dictionary in state.players:
		if int(p["side"]) == side:
			return p["name"]
	return ""


func _score(side: int) -> int:
	var g: int = state.side_groups[side]
	if g == MatchState.Group.NONE:
		return 0
	return 7 - state.remaining_in_group(g)


func _refresh_hud() -> void:
	var p: Dictionary = state.current_player()
	var group: String = MatchState.group_name(state.side_groups[state.current_side()])
	_hud.set_turn("Vez de %s • %s" % [p["name"], group])
	_hud.set_active_side(state.current_side())
	_hud.set_scores(_score(0), _score(1))
	if state.side_groups[0] == MatchState.Group.NONE:
		_hud.set_groups("Mesa aberta: a primeira bola encaçapada define o grupo")
	else:
		var parts: PackedStringArray = []
		for side: int in 2:
			parts.append("%s: %s" % [_side_label(side), MatchState.group_name(state.side_groups[side])])
		_hud.set_groups("   •   ".join(parts))


func _begin_turn() -> void:
	_refresh_hud()
	var p: Dictionary = state.current_player()
	var cue_pos: Vector2 = state.ball(0).pos
	_aim.cue_pos = cue_pos
	# Mira inicial: na saída, reto no triângulo; depois, na bola legal mais próxima
	var targets := state.legal_targets()
	var angle: float = 0.0
	if not state.is_break and not targets.is_empty():
		var best: int = targets[0]
		for id: int in targets:
			if state.ball(id).pos.distance_to(cue_pos) < state.ball(best).pos.distance_to(cue_pos):
				best = id
		angle = (state.ball(best).pos - cue_pos).angle()
	_aim.angle = angle
	_place_waiting_characters()
	_update_shooter(angle)
	_table.update_cue(cue_pos, angle, 0.0, true)
	if bool(p["is_bot"]):
		phase = Phase.BOT_THINKING
		_aim.enabled = false
		_hud.set_power_interactive(false)
		_run_bot_turn()
	else:
		phase = Phase.AIMING
		_aim.view_mode = view_mode
		_aim.enabled = true
		_hud.set_power_interactive(true)


func _run_bot_turn() -> void:
	var cue_pos: Vector2 = state.ball(0).pos
	await get_tree().create_timer(0.7).timeout
	if phase != Phase.BOT_THINKING:
		return
	var difficulty: int = int(state.current_player()["difficulty"])
	var shot: Dictionary = BotPlayer.choose_shot(state.clone(), difficulty, _rng)
	# Anima o taco girando até o ângulo e puxando para trás
	var from_angle: float = _aim.angle
	var to_angle: float = float(shot["angle"])
	var t: float = 0.0
	while t < 1.0:
		t += get_process_delta_time() / 0.9
		var a: float = lerp_angle(from_angle, to_angle, ease(minf(t, 1.0), -2.0))
		_table.update_cue(cue_pos, a, 0.0, true)
		_update_shooter(a)
		await get_tree().process_frame
		if phase != Phase.BOT_THINKING:
			return
	t = 0.0
	while t < 1.0:
		t += get_process_delta_time() / 0.6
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
		_update_shooter(angle)


func _on_power_changed(power: float) -> void:
	_hud.set_power(power)
	if phase == Phase.AIMING:
		_table.update_cue(state.ball(0).pos, _aim.angle, power, true)


func _on_shot_requested(angle: float, power: float) -> void:
	if phase == Phase.AIMING:
		_shoot(angle, power)


func _shoot(angle: float, power: float) -> void:
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_power(0.0)
	_hud.set_message("")
	_events.clear()
	PhysicsStep.strike(state.balls, angle, power)
	phase = Phase.ROLLING
	# Mostra o taco avançando rapidinho e depois some; a câmera sobe para ver a mesa
	_table.update_cue(state.ball(0).pos, angle, 0.0, true)
	get_tree().create_timer(0.25).timeout.connect(func() -> void:
		if phase == Phase.ROLLING:
			_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
			_set_camera_top())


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
	_hud.set_scores(_score(0), _score(1))
	if result["game_over"]:
		phase = Phase.GAME_OVER
		_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
		var winner_side: int = int(result["winner_side"])
		var winner: String = _side_label(winner_side)
		var reward: String = _give_rewards(winner_side == 0 and _mode != "local_2p")
		_hud.set_message(result["message"])
		_hud.show_game_over("%s\n%s venceu!\n%s" % [result["message"], winner, reward])
		return
	_hud.set_message(result["message"])
	_begin_turn()


## Recompensa simples de progressão (moedas e XP) no fim da partida.
func _give_rewards(won: bool) -> String:
	if _mode == "local_2p":
		return ""
	var coins: int = 50 if won else 10
	var xp: int = 60 if won else 25
	profile.coins += coins
	profile.xp += xp
	var level_up := false
	while profile.xp >= profile.xp_to_next():
		profile.xp -= profile.xp_to_next()
		profile.level += 1
		level_up = true
	profile.save()
	var text := "+%d moedas  •  +%d XP" % [coins, xp]
	if level_up:
		text += "\nSubiu para o nível %d!" % profile.level
	return text
