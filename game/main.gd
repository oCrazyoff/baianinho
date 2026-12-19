extends Node3D
## Cena principal: liga simulação, regras, bot, salão 3D, personagens, input, som e HUD.
## A partida roda localmente (sem rede ainda). O fluxo é o mesmo que o servidor
## vai usar: intenção de tacada -> simulação -> regras -> próximo turno.
##
## Câmeras:
##  - Sua vez: câmera da tacada, atrás do taco e centralizada (só mãos, taco e branca).
##  - Vez dos outros / bolas rolando: "de cima" ou "andar em volta" (botão de câmera ou V).

const C = preload("res://simulation/constants.gd")

enum Phase { MENU, AIMING, BOT_THINKING, STRIKING, ROLLING, GAME_OVER }

const TABLE_EDGE_X: float = C.HALF_L + 0.19
const TABLE_EDGE_Z: float = C.HALF_W + 0.19
const STAND_GAP: float = 0.3 # distância do personagem até a borda da mesa

var phase: int = Phase.MENU
var state: MatchState
var profile: PlayerProfile
## Como você assiste quando não é sua vez: "top" (de cima) ou "free" (andar em volta).
var watch_mode: String = "top"
var _events: Array[Dictionary] = []
var _sounded_events: int = 0
var _rng := RandomNumberGenerator.new()
var _mode: String = ""
var _match_time: float = 0.0
var _player_looks: Array[Dictionary] = []

var _room: RoomView
var _table: TableView
var _aim: AimController
var _hud: Hud
var _audio: GameAudio
var _camera: Camera3D
var _cam_target: Transform3D
var _cam_speed: float = 5.0
var _cam_smoothed: Transform3D
var _shake: float = 0.0
var _spin: Vector2 = Vector2.ZERO
var _human_striking: bool = false
var _characters: Array[ChibiCharacter] = []
var _lobby_characters: Array[ChibiCharacter] = []

# Câmera livre (andar em volta da mesa)
var _orbit_yaw: float = 0.6
var _orbit_pitch: float = 0.45
var _orbit_dist: float = 2.8
var _orbit_dragging: bool = false


func _ready() -> void:
	profile = PlayerProfile.load_or_create()
	_build_world()
	_room = RoomView.new()
	add_child(_room)
	_table = TableView.new()
	add_child(_table)
	_audio = GameAudio.new()
	add_child(_audio)
	_audio.set_volume("Music", profile.music_volume)
	_audio.set_volume("SFX", profile.sfx_volume)
	_aim = AimController.new()
	add_child(_aim)
	_aim.aim_changed.connect(_on_aim_changed)
	_aim.power_changed.connect(_on_power_changed)
	_aim.shot_requested.connect(_on_shot_requested)
	_hud = Hud.new()
	_hud.profile = profile
	_hud.audio = _audio
	add_child(_hud)
	_hud.start_requested.connect(_start_match)
	_hud.menu_requested.connect(_back_to_menu)
	_hud.view_toggle_requested.connect(_toggle_view)
	_hud.power_drag.connect(func(p: float) -> void: _aim.set_external_power(p))
	_hud.power_release.connect(func(_p: float) -> void: _aim.release_power())
	_hud.profile_changed.connect(_build_lobby_characters)
	_hud.spin_changed.connect(_on_spin_changed)
	state = MatchState.create([{"name": "", "side": 0, "is_bot": false, "difficulty": 0}])
	_table.sync_balls(state.balls)
	_back_to_menu()
	_cam_smoothed = _cam_target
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
	_camera.near = 0.02
	add_child(_camera)


func _process(delta: float) -> void:
	if _is_watching() and watch_mode == "free":
		_update_orbit_keys(delta)
		_set_camera_free()
	var t: float = 1.0 - exp(-delta * _cam_speed)
	_cam_smoothed = _cam_smoothed.interpolate_with(_cam_target, t)
	var tr: Transform3D = _cam_smoothed
	# Tremidinha da câmera nas batidas fortes (só visual)
	if _shake > 0.0003:
		tr.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake *= exp(-delta * 14.0)
	_camera.transform = tr
	if phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.STRIKING, Phase.ROLLING]:
		_match_time += delta
		_hud.set_timer(_match_time)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_V:
		_toggle_view()
	if not (_is_watching() and watch_mode == "free"):
		_orbit_dragging = false
		return
	# Câmera livre: arrastar gira em volta da mesa, roda do mouse aproxima
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_orbit_dragging = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_orbit_dist = clampf(_orbit_dist - 0.15, 1.4, 4.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_orbit_dist = clampf(_orbit_dist + 0.15, 1.4, 4.0)
	elif event is InputEventMouseMotion and _orbit_dragging:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		_orbit_yaw -= rel.x * 0.006
		_orbit_pitch = clampf(_orbit_pitch + rel.y * 0.004, 0.12, 1.2)
	elif event is InputEventMagnifyGesture:
		_orbit_dist = clampf(_orbit_dist / (event as InputEventMagnifyGesture).factor, 1.4, 4.0)


func _update_orbit_keys(delta: float) -> void:
	var yaw: float = Input.get_axis("ui_left", "ui_right")
	if Input.is_key_pressed(KEY_A):
		yaw -= 1.0
	if Input.is_key_pressed(KEY_D):
		yaw += 1.0
	_orbit_yaw -= yaw * 1.4 * delta
	var zoom: float = Input.get_axis("ui_up", "ui_down")
	if Input.is_key_pressed(KEY_W):
		zoom -= 1.0
	if Input.is_key_pressed(KEY_S):
		zoom += 1.0
	_orbit_dist = clampf(_orbit_dist + zoom * 1.5 * delta, 1.4, 4.0)


# --- câmera ---------------------------------------------------------------------

func _is_my_turn() -> bool:
	return phase == Phase.AIMING


## Você está assistindo (não é sua tacada)?
func _is_watching() -> bool:
	return phase in [Phase.BOT_THINKING, Phase.ROLLING, Phase.GAME_OVER] or (phase == Phase.STRIKING and not _human_striking)


func _look_transform(pos: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos).looking_at(target, Vector3.UP)


func _set_camera_top() -> void:
	_cam_target = _look_transform(Vector3(0, 2.05, 1.05), Vector3(0, 0, 0.1))
	_room.set_lamps_visible(false)


func _set_camera_free() -> void:
	var horiz: float = cos(_orbit_pitch) * _orbit_dist
	var pos := Vector3(sin(_orbit_yaw) * horiz, sin(_orbit_pitch) * _orbit_dist, cos(_orbit_yaw) * horiz)
	pos.y = maxf(pos.y, 0.15)
	_cam_target = _look_transform(pos, Vector3(0, -0.05, 0))
	_room.set_lamps_visible(true)


func _set_camera_lobby() -> void:
	_cam_target = _look_transform(Vector3(-0.75, 0.55, 4.0), Vector3(0.35, -0.05, 1.3))
	_room.set_lamps_visible(true)


## Câmera da sua tacada: atrás do taco, alinhada com ele, olhando a branca.
## O taco fica no meio da tela, então dá para ver para onde a bola vai.
func _set_camera_shot(cue_pos: Vector2, angle: float) -> void:
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var ball: Vector3 = TableView.to_world(cue_pos)
	var pos: Vector3 = ball - dir * 0.78 + Vector3(0, 0.3, 0)
	_cam_target = _look_transform(pos, ball + dir * 0.75 + Vector3(0, -0.08, 0))
	_room.set_lamps_visible(true)


func _apply_watch_camera() -> void:
	if watch_mode == "free":
		_set_camera_free()
	else:
		_set_camera_top()


func _toggle_view() -> void:
	if not _is_watching():
		return
	watch_mode = "free" if watch_mode == "top" else "top"
	_audio.play("click", 0.6)
	_apply_watch_camera()
	_update_help()


func _update_help() -> void:
	if phase == Phase.AIMING:
		_hud.set_help("Arraste para os lados para mirar (Shift = fino) • Arraste para baixo ou puxe a barra e solte para tacar")
	elif watch_mode == "free":
		_hud.set_help("Arraste para andar em volta da mesa • Roda do mouse aproxima • V ou o botão de câmera vê de cima")
	else:
		_hud.set_help("Vendo de cima • V ou o botão de câmera para andar em volta da mesa")
	_hud.set_view_button_visible(_is_watching())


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
	_place_characters()


## Todo mundo em pé fora da mesa. Quem está na vez fica atrás da branca
## (só aparece se for bot ou outra pessoa; na sua vez aparecem só as mãos).
func _place_characters(angle: float = 0.0) -> void:
	var spots: Array[Vector3] = [
		Vector3(-0.6, RoomView.FLOOR_Y, -1.35), Vector3(0.6, RoomView.FLOOR_Y, -1.35),
		Vector3(-2.0, RoomView.FLOOR_Y, -1.0), Vector3(2.0, RoomView.FLOOR_Y, -1.0),
	]
	for i: int in _characters.size():
		var ch := _characters[i]
		ch.visible = true
		if i == state.turn_index and phase in [Phase.AIMING, Phase.BOT_THINKING]:
			ch.position = _stand_position(state.ball(0).pos, angle)
			ch.face(Vector3(cos(angle), 0, sin(angle)))
			ch.pose = "aim"
			ch.visible = phase != Phase.AIMING
			continue
		ch.pose = "idle"
		ch.position = spots[i % spots.size()]
		ch.face(-ch.position)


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
	_begin_turn()


func _back_to_menu() -> void:
	phase = Phase.MENU
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_clear_characters(_characters)
	_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_hud.show_menu()
	_build_lobby_characters()
	_cam_speed = 5.0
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
	_spin = Vector2.ZERO
	_table.cue_spin = Vector2.ZERO
	if bool(p["is_bot"]):
		phase = Phase.BOT_THINKING
		_aim.enabled = false
		_hud.set_power_interactive(false)
		_hud.set_spin_visible(false, true)
		_place_characters(angle)
		_table.update_cue(cue_pos, angle, 0.0, true, false)
		_cam_speed = 4.0
		_apply_watch_camera()
		_update_help()
		_run_bot_turn()
	else:
		phase = Phase.AIMING
		_place_characters(angle)
		var look: Dictionary = _player_looks[state.turn_index]
		_table.set_hands_look(look.get("skin", Color(0.96, 0.78, 0.64)), look.get("top", Color(0.1, 0.1, 0.12)))
		_table.update_cue(cue_pos, angle, 0.0, true, true)
		_cam_speed = 6.0
		_set_camera_shot(cue_pos, angle)
		_aim.enabled = true
		_hud.set_power_interactive(true)
		_hud.set_spin_visible(true, true)
		_update_help()
		_audio.play("turn", 0.5, 0.0)


func _run_bot_turn() -> void:
	var cue_pos: Vector2 = state.ball(0).pos
	await get_tree().create_timer(0.45).timeout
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
		_table.update_cue(cue_pos, a, 0.0, true, false)
		_place_characters(a)
		await get_tree().process_frame
		if phase != Phase.BOT_THINKING:
			return
	t = 0.0
	while t < 1.0:
		t += get_process_delta_time() / 0.5
		var pw: float = float(shot["power"]) * ease(minf(t, 1.0), 0.6)
		_table.update_cue(cue_pos, to_angle, pw, true, false)
		_hud.set_power(pw)
		await get_tree().process_frame
		if phase != Phase.BOT_THINKING:
			return
	_aim.angle = to_angle
	_shoot(to_angle, float(shot["power"]))


func _on_aim_changed(angle: float) -> void:
	if phase == Phase.AIMING:
		var cue_pos: Vector2 = state.ball(0).pos
		_table.update_cue(cue_pos, angle, _aim.power, true, true)
		_cam_speed = 18.0 # mirando: a câmera acompanha o taco sem atraso
		_set_camera_shot(cue_pos, angle)


func _on_power_changed(power: float) -> void:
	_hud.set_power(power)
	if phase == Phase.AIMING:
		_table.update_cue(state.ball(0).pos, _aim.angle, power, true, true)


func _on_spin_changed(spin: Vector2) -> void:
	if phase != Phase.AIMING:
		return
	_spin = spin
	_table.cue_spin = spin
	_table.update_cue(state.ball(0).pos, _aim.angle, _aim.power, true, true)


func _on_shot_requested(angle: float, power: float) -> void:
	if phase == Phase.AIMING:
		_shoot(angle, power)


## Tacada: o taco vai para frente acelerando, bate na branca (aí a física
## começa) e acompanha um pouquinho antes de sumir.
func _shoot(angle: float, power: float) -> void:
	_human_striking = phase == Phase.AIMING
	var hands: bool = _human_striking
	phase = Phase.STRIKING
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_hud.set_message("")
	var cue_pos: Vector2 = state.ball(0).pos
	var duration: float = lerpf(0.22, 0.1, power)
	var t: float = 0.0
	while t < 1.0:
		t = minf(t + get_process_delta_time() / duration, 1.0)
		var pw: float = power * (1.0 - t * t)
		_table.update_cue(cue_pos, angle, pw, true, hands)
		_hud.set_power(pw)
		await get_tree().process_frame
		if phase != Phase.STRIKING:
			return
	_events.clear()
	_sounded_events = 0
	PhysicsStep.strike(state.balls, angle, power, _spin)
	_audio.play("cue", 0.35 + power * 0.65)
	_shake = maxf(_shake, 0.001 + power * power * 0.006)
	phase = Phase.ROLLING
	_update_help()
	_follow_through(cue_pos, angle, power, hands)
	if _human_striking:
		# Fica um instante atrás do taco vendo a branca sair, depois sobe
		get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if phase == Phase.ROLLING:
				_cam_speed = 2.6
				_apply_watch_camera()
				_update_help())


## O taco continua um pouco depois da batida (sem atravessar a branca).
func _follow_through(cue_pos: Vector2, angle: float, power: float, hands: bool) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var reach: float = -(0.03 + power * 0.12) / 0.25
	var t: float = 0.0
	while t < 1.0:
		t = minf(t + get_process_delta_time() / 0.14, 1.0)
		var ball_ahead: float = (state.ball(0).pos - cue_pos).dot(dir)
		var limit: float = (-ball_ahead + 0.004 - 0.012) / 0.25
		_table.update_cue(cue_pos, angle, maxf(reach * ease(t, 0.5), limit), true, hands)
		await get_tree().process_frame
		if phase != Phase.ROLLING:
			return
	await get_tree().create_timer(0.3).timeout
	if phase == Phase.ROLLING:
		_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
		_place_characters()


func _physics_process(_delta: float) -> void:
	if phase != Phase.ROLLING:
		return
	var moving: bool = PhysicsStep.tick(state.balls, _events)
	_table.sync_balls(state.balls, C.TICK_DT)
	_play_event_sounds()
	if not moving:
		_finish_shot()


## Toca os sons das colisões novas deste tick (no máximo alguns por vez).
func _play_event_sounds() -> void:
	var played: int = 0
	while _sounded_events < _events.size():
		var e: Dictionary = _events[_sounded_events]
		_sounded_events += 1
		if played >= 3:
			continue
		match String(e["type"]):
			"collision":
				var s: float = float(e.get("speed", 1.0))
				if s > 0.05:
					_audio.play("ball", s / 2.5)
					played += 1
					if s > 1.5:
						_shake = maxf(_shake, minf(s * 0.0008, 0.003))
			"cushion":
				var s: float = float(e.get("speed", 1.0))
				if s > 0.08:
					_audio.play("cushion", s / 3.0)
					played += 1
			"pocket":
				_audio.play("pocket", 0.9)
				_shake = maxf(_shake, 0.0025)
				played += 1


func _finish_shot() -> void:
	var result: Dictionary = Rules.resolve_shot(state, _events)
	_table.sync_balls(state.balls)
	_hud.set_scores(_score(0), _score(1))
	if result["game_over"]:
		phase = Phase.GAME_OVER
		_table.update_cue(Vector2.ZERO, 0.0, 0.0, false)
		var winner_side: int = int(result["winner_side"])
		var winner: String = _side_label(winner_side)
		var won: bool = winner_side == 0 and _mode != "local_2p"
		_audio.play("win" if (won or _mode == "local_2p") else "foul", 1.0, 0.0)
		var reward: String = _give_rewards(won)
		_hud.set_message(result["message"])
		_hud.show_game_over("%s\n%s venceu!\n%s" % [result["message"], winner, reward])
		_update_help()
		return
	if result["foul"]:
		_audio.play("foul", 0.7, 0.0)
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
