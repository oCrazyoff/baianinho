extends Node3D
## Cena principal: liga simulação, regras, bot, salão 3D, personagens, input, som e HUD.
## No aparelho a partida segue: intenção de tacada -> simulação -> regras -> próximo turno.
## No online quem decide é o MatchServer: aqui só se manda a intenção e se mostra o que
## ele respondeu (veja a parte "online" no fim do arquivo).
##
## Câmeras:
##  - Sua vez: câmera da tacada, atrás do taco e centralizada (só mãos, taco e branca).
##  - Vez dos outros / bolas rolando: "de cima" ou "andar em volta" (botão de câmera ou V).

const STEAL_SCENE: float = 8.0 ## o máximo que a escolha do roubo espera os avisos (no online são 15 s para escolher)
const C = preload("res://simulation/constants.gd")

enum Phase { MENU, AIMING, BOT_THINKING, STRIKING, ROLLING, REACTING, GAME_OVER, VOTING }

const REACT_TIME: float = 6.0 # tempo para atrapalhar o bot antes da tacada dele, se você tiver carta e giz
const GUIDE_BUDGET_USEC: int = 4000 # tempo por quadro para calcular o tracejado
const TABLE_EDGE_X: float = C.HALF_L + 0.19
const TABLE_EDGE_Z: float = C.HALF_W + 0.19
const STAND_GAP: float = 0.3 # distância do corpo do personagem até a borda da mesa
const SHOT_SIDE: float = 0.23 # o taco passa do lado direito do corpo, abaixo da bochecha (nunca na boca)
const SHOT_GAP: float = 0.2 # na tacada o corpo chega mais perto da borda (a mão de apoio fica na madeira)
const AIM_SLIDER_UP: float = 238.0 # o mais alto que a barra de mira fica, contado de baixo da tela
const TOP_CAM := Vector3(0, 2.05, 1.05) # vista de cima da mesa
const SHOT_CAM_BACK: float = 0.95 # câmera da tacada (1ª pessoa): distância atrás da bola, em cima do taco
const MOUSE_REACH: float = 5.0 # folga em volta da bola para o mouse, em pixels
const TOUCH_REACH: float = 30.0 # e para o dedo
const TAP_SLOP: float = 12.0 # andou mais que isso, é arraste
const TAP_MSEC: int = 350
const SHOT_CAM_UP: float = 0.3 # câmera da tacada: altura dos olhos acima da bola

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
var _fx: TableFX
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
var _first_person: bool = false # câmera da tacada em 1ª pessoa
## Na sua vez: vendo a mesa de cima (só olha, não mira nem taca).
var _aim_top: bool = false
var _touch: bool = false # o último clique veio de um dedo
var _tapped_ball: int = -1 # bola tocada, com o balão aberto
var _tap_from: Vector2 = Vector2.ZERO
var _tap_time: int = 0
## Inclinação do taco (radianos). Alta e com força, a branca pula.
var _elevation: float = 0.0
var _elev_slider: ElevationSlider
var _aim_slider: AimSlider
var _characters: Array[ChibiCharacter] = []
var _lobby_characters: Array[ChibiCharacter] = []
var _lobby_timer: float = 2.5
var _bot_shot: Dictionary = {}
var _env: Environment
var _sun: DirectionalLight3D
var _map_id: String = ""
## Jornada em andamento (null nas partidas rápidas).
var _run: RunState
var _story_fight: int = 0 # confronto da história em jogo
var _story_won: bool = false
var _story_table: String = "" # mesa do adversário, da conversa até voltar para o mapa
## Física da tacada atual, com as cartas ativas.
var _params: ShotParams
const SLICE_SLOW: int = 4 # com uma bola no ar, a física anda uma vez a cada tantos quadros
var _sliced: Array[int] = [] # bolas do Corte do Samurai que ainda estão no ar
var _slow: int = 0
var _rising: bool = false # Volta dos Mortos: as bolas que voltam sobem do pano
var _whirling: bool = false # as bolas que mudaram de lugar rolam até lá (Redemoinho)
var _dead_cam: Transform3D # a câmera perto das bolas que estão saindo do pano
var _dead_cam_left: float = 0.0
## Carta de outra pessoa: o desenho na mesa (relógio, cartas voando, bolas que voltam ou trocam
## de lugar, a boca da caçapa...) espera o aviso da carta sair, para não ficar escondido atrás dele.
var _held_fx: Array[String] = [] # cartas cujo efeito na mesa ainda não apareceu
var _hold_table: bool = false # a mesa da tela espera o aviso para mudar
var _table_pending: bool = false # mudou algo na mesa enquanto esperava
var _fx_left: float = 0.0 # tempo que falta do efeito na tela (o bot espera)
## Quanto dura o desenho de cada carta sem física na mesa (o bot só taca depois).
const CARD_FX_TIME: Dictionary = {"stop_time": 2.1, "crazy_deck": 1.4, "living_dead": 2.5, "swap_fate": 1.0, "whirlpool": 1.8}
const HELD_FX_TIME: float = 0.8 # o resto (boca da caçapa, buraco, meteoro): só o tempo de aparecer
const FX_WAIT_MAX: float = 9.0 # o bot nunca espera mais que isso pelos avisos
## O que as cartas mudam na mira de quem está jogando (veja CardEffect.aim_flags).
var _flags: Dictionary = {}
var _sway: float = 0.0
var _sway_time: float = 0.0
var _guide_dirty: bool = false
var _preview: ShotPreview = null # traçado sendo calculado
var _guard_seen: String = "" # a defesa que você tinha da última vez que a tela mudou
var _mirror_steal: bool = false # a escolha de roubo que vem é do seu Espelho
var _steal_wait: float = -1.0 # há quanto tempo ela espera a cena (-1 = não espera)
var _picking: int = -1 # carta esperando você escolher a caçapa ou o inimigo (índice na mão)
var _pick_card: String = ""
var _pick_enemy: int = -1
var _placing: bool = false # quem está na vez está colocando a branca (depois de uma falta)
var _announced_turn: int = -1 # de quem foi a última faixa de "vez de..."
var _place_dirty: bool = false
var _place_to := Vector2.INF # para onde a branca desliza, na tela de quem assiste
var _place_speed: float = 0.0
var _bot_plan: int = 0 # muda quando o bot precisa repensar a tacada

# Online
const AIM_SEND_EVERY: float = 0.25 # de quanto em quanto tempo os outros veem a sua mira
const AIM_MIN_CHANGE: float = 0.004 # mexeu menos que isso: nem manda (economiza o servidor)
const SHOT_ECHO_LIMIT: float = 6.0
const SHOT_WAIT_NOTICE: float = 1.5 # a tacada foi e nada: mostra o carregando
const TABLE_WAIT_NOTICE: float = 4.0 # entre uma vez e outra o normal são até 2,5 s
const CATCH_UP_AFTER: float = 1.0 # resultado esperando há tanto tempo: a bola rola mais rápido
const CATCH_UP_SPEED: int = 3
var _updates: UpdateCheck
var _update_ready: bool = false # baixou tudo: recarrega assim que puder
var _online: OnlineSession
var _me: int = 0 # sua posição na partida (-1 = só assistindo, no torneio)
var _cup: Cup # a chave do torneio (null = partida comum)
var _cup_info: Dictionary = {} # a última mensagem "cup"
var _cup_paid: bool = false
var _inbox: Array[Dictionary] = [] # mensagens esperando a tela alcançar
var _inbox_wait: float = 0.0
var _table_wait: float = 0.0 # parado esperando o resultado ou a próxima vez
var _shown_shot: int = -1 # número da última tacada que esta tela mostrou
var _replaying: bool = false # voltei no meio de uma tacada e ela vem em seguida
var _remote_aim: Dictionary = {}
var _remote_power: float = 0.0
var _aim_wait: float = 0.0
var _aim_sent: Dictionary = {}
var _shot_wait: float = -1.0 # tacada mandada, esperando a resposta (-1 = nenhuma)
var _net_shot: Dictionary = {} # a tacada de verdade, já com as cartas
var _net_params: ShotParams
var _net_game: int = -1
var _online_table: String = "" # mesa da loja que vale nesta partida online
var _rewarded_game: int = -1

# Câmera livre (andar em volta da mesa)
var _orbit_yaw: float = 0.6
var _orbit_pitch: float = 0.45
var _orbit_dist: float = 2.8
var _orbit_dragging: bool = false


func _ready() -> void:
	profile = PlayerProfile.load_or_create()
	_build_world()
	_table = TableView.new()
	add_child(_table)
	_set_map(profile.map)
	_fx = TableFX.new()
	add_child(_fx)
	_audio = GameAudio.new()
	_audio.process_mode = Node.PROCESS_MODE_ALWAYS # a música segue na pausa
	add_child(_audio)
	_audio.set_volume("Music", profile.music_volume)
	_audio.set_volume("SFX", profile.sfx_volume)
	_audio.set_volume("UI", profile.ui_volume)
	_aim = AimController.new()
	add_child(_aim)
	_aim.aim_changed.connect(_on_aim_changed)
	_aim.power_changed.connect(_on_power_changed)
	_aim.shot_requested.connect(_on_shot_requested)
	# Ângulo do taco: camada própria, à esquerda da barra de força (por baixo da HUD)
	var elev_layer := CanvasLayer.new()
	add_child(elev_layer)
	_elev_slider = ElevationSlider.new()
	_elev_slider.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_elev_slider.offset_left = -172
	_elev_slider.offset_right = -112
	_elev_slider.offset_top = -200
	_elev_slider.offset_bottom = 160
	_elev_slider.visible = false
	_elev_slider.elevation_changed.connect(_on_elevation_changed)
	elev_layer.add_child(_elev_slider)
	# Girar o taco para os lados: logo em cima das cartas
	_aim_slider = AimSlider.new()
	_aim_slider.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aim_slider.offset_left = -AimSlider.SIZE.x * 0.5
	_aim_slider.offset_right = AimSlider.SIZE.x * 0.5
	_place_aim_slider(AIM_SLIDER_UP)
	_aim_slider.visible = false
	_aim_slider.turned.connect(_aim.turn)
	elev_layer.add_child(_aim_slider)
	_hud = Hud.new()
	_hud.side_margin_changed.connect(func(margin: float) -> void:
		_elev_slider.offset_left = -172 - margin
		_elev_slider.offset_right = -112 - margin)
	_hud.profile = profile
	_hud.audio = _audio
	add_child(_hud)
	_hud.start_requested.connect(_start_match)
	_hud.menu_requested.connect(_on_pause)
	_aim.sensitivity = profile.aim_sensitivity
	_hud.settings_changed.connect(func() -> void: _aim.sensitivity = profile.aim_sensitivity)
	_hud.pause_changed.connect(func(paused: bool) -> void: get_tree().paused = paused and (_mode != "online" or _online.solo))
	_hud.view_toggle_requested.connect(_toggle_view)
	_hud.power_drag.connect(func(p: float) -> void: _aim.set_external_power(p))
	_hud.power_release.connect(func(_p: float) -> void: _aim.release_power())
	_hud.profile_changed.connect(_build_lobby_characters)
	_hud.profile_changed.connect(_dress_table)
	_hud.spin_changed.connect(_on_spin_changed)
	_hud.map_changed.connect(func() -> void: _set_map(profile.map))
	_hud.run_requested.connect(_on_run_requested)
	_hud.story_requested.connect(_open_story)
	_hud.story_map.play_requested.connect(_talk_story)
	_hud.story_map.lobby_requested.connect(_back_to_menu)
	_hud.card_play_requested.connect(_on_card_play)
	_hud.pocket_picked.connect(_on_pocket_picked)
	_hud.enemy_picked.connect(_on_enemy_picked)
	_hud.balls_picked.connect(_on_balls_picked)
	_hud.power_use_requested.connect(_use_power)
	_hud.loadout_changed.connect(func() -> void:
		_hud.online_screen.refresh_loadout()
		_online.update_profile(profile))
	_hud.steal_picker.chosen.connect(_on_steal_chosen)
	_hud.card_sell_requested.connect(_on_card_sell)
	_hud.golden_vote.voted.connect(_on_golden_voted)
	_hud.play_shown.connect(_animate_play)
	_hud.power_scene.started.connect(func(used: bool) -> void: _audio.play("power_use" if used else "power_ready", 1.0, 0.0))
	_hud.placer.moved.connect(func(at: Vector2) -> void: _move_cue_ball(_table_point(at)))
	_hud.placer.nudged.connect(func(by: Vector2) -> void: _move_cue_ball(state.ball(0).pos + by))
	_hud.placer.confirmed.connect(_finish_placing)
	_hud.game_over_closed.connect(_on_game_over_closed)
	_hud.run_screen.play_requested.connect(_start_run_match)
	_hud.run_screen.lobby_requested.connect(_leave_run)
	_hud.run_screen.new_run_requested.connect(_on_run_requested.bind(true))
	_hud.run_screen.changed.connect(func() -> void: _run.save())
	state = MatchState.create([{"name": "", "side": 0, "is_bot": false, "difficulty": 0}])
	_table.sync_balls(state.balls)
	_back_to_menu()
	_cam_smoothed = _cam_target
	_camera.transform = _cam_target
	_setup_online()
	if OS.has_feature("web") or NetConfig.is_app():
		get_tree().create_timer(0.5).timeout.connect(func() -> void: ShaderWarmup.run(_camera, RoomView.FLOOR_Y))
	get_tree().create_timer(1.5).timeout.connect(_check_awards) # o que já foi cumprido antes de a conquista existir
	if MapTour.wanted():
		MapTour.run(self)
	get_tree().create_timer(2.0).timeout.connect(AppPack.confirm) # chegou ao menu: a versão baixada funciona


func _build_world() -> void:
	var env := Environment.new()
	_env = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.05, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.55, 0.9)
	env.ambient_light_energy = 0.45
	# Pós-processamento leve (funciona no Compatibility): tonemap filmico, brilho do neon e névoa roxa
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_light_color = Color(0.32, 0.18, 0.42)
	env.fog_density = 0.035
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Vinheta: escurece as bordas da tela e leva o olhar para a mesa
	var vignette_layer := CanvasLayer.new()
	vignette_layer.layer = -1
	var vignette := ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://game/shaders/vignette.gdshader")
	vignette.material = vm
	vignette_layer.add_child(vignette)
	add_child(vignette_layer)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-65, 30, 0)
	light.light_energy = 0.3
	light.light_color = Color(0.9, 0.85, 1.0)
	add_child(light)
	_sun = light

	_camera = Camera3D.new()
	_camera.fov = 55
	_camera.near = 0.02
	add_child(_camera)


## Troca o lugar da partida: salão, luzes, névoa e cor do pano.
func _set_map(id: String) -> void:
	if id == _map_id:
		return
	_map_id = id
	var m: Dictionary = MapCatalog.get_map(id)
	if _room != null:
		_room.queue_free()
	_room = MapCatalog.create_room(id)
	add_child(_room)
	_env.background_color = m["bg"]
	_env.ambient_light_color = m["ambient"]
	_env.ambient_light_energy = m["ambient_energy"]
	_env.fog_light_color = m["fog"]
	_env.fog_density = m["fog_density"]
	_sun.light_color = m["sun"]
	_sun.light_energy = m["sun_energy"]
	_sun.rotation_degrees = m["sun_rotation"]
	_dress_table()


## A mesa da loja. Sozinho vale a sua; na história, a do adversário; no online, a de quem
## criou a sala. Sem nenhuma, fica o pano do lugar.
func _dress_table() -> void:
	var skin: String = str(profile.outfit.get("table", ""))
	if _mode == "online":
		skin = _online_table
	elif _story_table != "":
		skin = _story_table
	_table.dress(MapCatalog.get_map(_map_id)["felt"], skin)


## A mesa desta partida: a de quem criou a sala ou, se não está jogando, a do primeiro lugar.
static func _shared_table(players: Array) -> String:
	for p: Dictionary in players:
		if int(p["seat"]) == 1:
			return str(CharacterKit.sanitize(p.get("outfit", {})).get("table", ""))
	return "" if players.is_empty() else str(CharacterKit.sanitize(players[0].get("outfit", {})).get("table", ""))


## Altura da barra de mira, contada de baixo da tela: AIM_SLIDER_UP com a mão cheia.
func _place_aim_slider(up: float) -> void:
	_aim_slider.offset_top = -up
	_aim_slider.offset_bottom = -up + AimSlider.SIZE.y


## A barra desce até perto das cartas, para tapar menos a mesa. Parada enquanto alguém mexe nela.
func _settle_aim_slider(delta: float) -> void:
	if _aim_slider.is_busy():
		return
	var up: float = minf(_hud.hand_height(AimSlider.SIZE.x) + 8.0 + AimSlider.SIZE.y, AIM_SLIDER_UP)
	var now: float = -_aim_slider.offset_top
	_place_aim_slider(up if not _aim_slider.visible or absf(up - now) < 0.5 else lerpf(now, up, 1.0 - exp(-delta * 12.0)))


## A barra de mira nunca tapa a branca. Parada, a câmera já garante isso; enquanto ela ainda
## está chegando à bola, a barra espera.
func _slider_hides_cue_ball() -> bool:
	var ball: Vector3 = TableView.to_world(state.ball(0).pos)
	if _camera.is_position_behind(ball):
		return false
	var at: Vector2 = _camera.unproject_position(ball)
	var r: float = at.distance_to(_camera.unproject_position(ball + _camera.global_basis.x * C.BALL_RADIUS))
	return _aim_slider.get_global_rect().grow(r + 2.0).has_point(at)


func _process(delta: float) -> void:
	_wait_to_steal(delta)
	_hud.set_clear_view(_first_person and _picking < 0)
	_settle_aim_slider(delta)
	_update_held_fx(delta)
	_hud.set_power_compact(_cam_target.origin.is_equal_approx(TOP_CAM))
	_elev_slider.visible = phase == Phase.AIMING and not _aim_top and _first_person and _picking < 0
	_hud.set_hand_roof(-_aim_slider.offset_bottom if _aim_slider.visible else INF)
	_aim_slider.visible = _elev_slider.visible and _aim.enabled and (_aim_slider.is_busy() or not _slider_hides_cue_ball())
	if _mode == "online":
		_update_online(delta)
	_update_cue_power()
	if phase == Phase.AIMING:
		_update_aim_effects(delta)
	if _is_watching() and watch_mode == "free" and _picking < 0:
		_update_orbit_keys(delta)
		_set_camera_free()
	var t: float = 1.0 - exp(-delta * _cam_speed)
	_dead_cam_left = maxf(_dead_cam_left - delta, 0.0)
	var show_dead: bool = _dead_cam_left > 0.0 and _picking < 0 and phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.REACTING]
	_cam_smoothed = _cam_smoothed.interpolate_with(_dead_cam if show_dead else _cam_target, t)
	var tr: Transform3D = _cam_smoothed
	# Tremidinha da câmera nas batidas fortes (só visual)
	if _shake > 0.0003:
		tr.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake *= exp(-delta * 14.0)
	_camera.transform = tr
	_hide_blocking_characters(tr, delta)
	_update_tags()
	_update_ball_balloon()
	_hud.set_ball_spot(_camera.unproject_position(TableView.to_world(state.ball(0).pos)))
	if _picking >= 0:
		_update_pocket_points()
	if _placing:
		_hud.placer.set_ball(_camera.unproject_position(TableView.to_world(state.ball(0).pos)))
	_watch_update(delta)
	if phase == Phase.MENU:
		_update_lobby_life(delta)
	if phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.STRIKING, Phase.ROLLING, Phase.REACTING, Phase.VOTING]:
		_match_time += delta
		if _counts_for_me():
			profile.stats.add_time(minf(delta, 1.0))
		_hud.set_timer(_match_time)


func _unhandled_input(event: InputEvent) -> void:
	_track_ball_tap(event)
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
	return phase in [Phase.BOT_THINKING, Phase.ROLLING, Phase.REACTING, Phase.GAME_OVER, Phase.VOTING] or (phase == Phase.STRIKING and not _human_striking)


func _look_transform(pos: Vector3, target: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pos).looking_at(target, Vector3.UP)


func _set_camera_top() -> void:
	_first_person = false
	_cam_target = _look_transform(TOP_CAM, Vector3(0, 0, 0.1))
	_room.set_lamps_visible(false)


func _set_camera_free() -> void:
	var horiz: float = cos(_orbit_pitch) * _orbit_dist
	var pos := Vector3(sin(_orbit_yaw) * horiz, sin(_orbit_pitch) * _orbit_dist, cos(_orbit_yaw) * horiz)
	pos.y = maxf(pos.y, 0.15)
	_first_person = false
	_cam_target = _look_transform(pos, Vector3(0, -0.05, 0))
	_room.set_lamps_visible(true)


func _set_camera_lobby() -> void:
	_first_person = false
	_cam_target = _look_transform(Vector3(-0.75, 0.55, 4.0), Vector3(0.35, -0.05, 1.3))
	_room.set_lamps_visible(true)


## Câmera da sua tacada: em primeira pessoa, centralizada no taco e olhando a
## branca por cima dele. O seu personagem fica escondido enquanto a câmera está
## no lugar, para a cabeça não tapar a mira.
func _set_camera_shot(cue_pos: Vector2, angle: float) -> void:
	if _picking >= 0:
		return # escolhendo a caçapa: a vista de cima fica
	if _aim_top and phase == Phase.AIMING:
		_set_camera_top()
		return
	# Primeira pessoa: os olhos ficam em cima da linha do taco, olhando a bola por cima dele
	var dir := Vector3(cos(angle), 0.0, sin(angle))
	var ball: Vector3 = TableView.to_world(cue_pos)
	var ch: ChibiCharacter = _shooter()
	if ch != null and ch.is_walking():
		# Ainda andando até a bola: câmera alta atrás da branca, acompanhando a mira.
		# A primeira pessoa só entra quando ele chega e pega o taco.
		_cam_target = _look_transform(ball - dir * 1.5 + Vector3(0, 1.05, 0), ball + dir * 0.35)
		_first_person = false
		_room.set_lamps_visible(true)
		return
	# Taco inclinado (bola na tabela ou pulo): os olhos sobem para ficar acima do
	# taco, senão o cabo passa no meio da tela
	var slope: float = _table.cue_slope(cue_pos, angle)
	var up: float = maxf(SHOT_CAM_UP, C.BALL_RADIUS + slope * SHOT_CAM_BACK + 0.16)
	var pos: Vector3 = ball - dir * SHOT_CAM_BACK + Vector3(0, up, 0)
	# A branca fica sempre na mesma altura da tela: quando os olhos sobem, a câmera olha mais
	# para baixo. Senão a bola desce até a barra de mira.
	var ball_down: float = atan(SHOT_CAM_UP / SHOT_CAM_BACK) - atan(SHOT_CAM_UP / (SHOT_CAM_BACK + 0.7))
	var tilt: float = maxf(atan(up / (SHOT_CAM_BACK + 0.7)), atan(up / SHOT_CAM_BACK) - ball_down)
	_cam_target = _look_transform(pos, pos + dir * cos(tilt) + Vector3.DOWN * sin(tilt))
	_first_person = true
	_room.set_lamps_visible(true)


## Em primeira pessoa o seu corpo some aos poucos (senão a cabeça tapa a mira) e também quem
## estiver perto da câmera ou na frente da linha da tacada. O taco continua. Em qualquer
## câmera, a parte de alguém que fica entre a câmera e a mesa fica meio transparente.
func _hide_blocking_characters(cam: Transform3D, delta: float) -> void:
	var fp: bool = _first_person and cam.origin.distance_to(_cam_target.origin) < 0.6
	var eye := Vector2(cam.origin.x, cam.origin.z)
	var look: Vector3 = -cam.basis.z
	var ahead := Vector2(look.x, look.z).normalized()
	# A mesa na tela, com as tabelas e a madeira
	var area := PackedVector2Array()
	var edge := Vector2(C.HALF_L + TableView.RAIL_W + TableView.FRAME_W, C.HALF_W + TableView.RAIL_W + TableView.FRAME_W)
	var surface_y: float = TableView.to_world(Vector2.ZERO, 0.0).y
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector3 = TableView.to_world(c * edge, 0.0)
		if _camera.is_position_behind(p):
			area = PackedVector2Array()
			break
		area.append(_camera.unproject_position(p))
	for i: int in _characters.size():
		var ch := _characters[i]
		var hide: bool = false
		if fp:
			var p := Vector2(ch.position.x, ch.position.z)
			var rel: Vector2 = p - eye
			var along: float = rel.dot(ahead)
			var side: float = absf(rel.cross(ahead))
			# A própria pessoa, quem está colado na câmera e quem está no cone da visão perto dela
			hide = i == state.turn_index or rel.length() < 1.1 or (along > -0.2 and along < 2.0 and side < 0.7 + maxf(along, 0.0) * 0.6)
		ch.update_fade(_camera, area, surface_y, hide, delta)


func _apply_watch_camera() -> void:
	if watch_mode == "free":
		_set_camera_free()
	else:
		_set_camera_top()


func _toggle_view() -> void:
	if _picking >= 0 or _shot_wait >= 0.0:
		return
	if phase == Phase.AIMING and state.cue_free:
		_audio.play("click", 0.6)
		if _placing:
			_finish_placing()
		else:
			_start_placing()
		return
	if phase == Phase.AIMING:
		# Na sua vez: de cima só se olha a mesa (e o traçado); mirar e tacar é em 1ª pessoa
		_aim_top = not _aim_top
		_aim.enabled = not _aim_top
		_hud.set_power_interactive(not _aim_top)
		_audio.play("click", 0.6)
		_cam_speed = 5.0
		_set_camera_shot(state.ball(0).pos, _aim.angle)
		_update_help()
		return
	if not _is_watching():
		return
	watch_mode = "free" if watch_mode == "top" else "top"
	_audio.play("click", 0.6)
	_apply_watch_camera()
	_update_help()


func _update_help() -> void:
	if phase == Phase.AIMING and _placing:
		_hud.set_help("Arraste a branca ou toque onde ela deve ficar • Setas ajustam fino • Pronto ou Enter: mirar")
	elif phase == Phase.AIMING and _aim_top:
		_hud.set_help("Vendo a mesa de cima • V ou o botão de câmera volta para a mira")
	elif phase == Phase.AIMING:
		_hud.set_help("Barra de baixo ou arrastar para os lados: mirar • Barra Força: puxe e solte para tacar • Barra Ângulo: inclinar o taco")
	elif watch_mode == "free":
		_hud.set_help("Arraste para andar em volta da mesa • Roda do mouse aproxima • V ou o botão de câmera vê de cima")
	else:
		_hud.set_help("Vendo de cima • V ou o botão de câmera para andar em volta da mesa")
	_hud.set_view_button_visible(_is_watching() or phase == Phase.AIMING)


# --- personagens -----------------------------------------------------------------

## Onde o jogador fica para a tacada: atrás da branca, com o taco passando do
## lado direito do corpo (como na sinuca de verdade) e o corpo todo fora da mesa.
## Devolve {pos: Vector3 no chão, dist: distância da branca até o corpo na linha}.
func _shot_stand(cue_pos: Vector2, angle: float) -> Dictionary:
	var ball: Vector3 = TableView.to_world(cue_pos)
	var d: float = 0.12
	var st: Dictionary = {}
	while d < 2.5:
		st = ChibiCharacter.shot_stance(ball, angle, d)
		var p: Vector3 = st["pos"]
		if absf(p.x) > TABLE_EDGE_X + SHOT_GAP or absf(p.z) > TABLE_EDGE_Z + SHOT_GAP:
			break
		d += 0.02
	var pos: Vector3 = st["pos"]
	return {"pos": Vector3(pos.x, RoomView.FLOOR_Y, pos.z), "dist": d, "yaw": st["yaw"]}


## Depois da tacada o personagem dá um passinho para trás, para os braços soltos
## não ficarem encostados (ou entrando) na madeira da mesa.
func _step_back(ch: ChibiCharacter) -> void:
	var p: Vector3 = ch.position
	var out_x: float = absf(p.x) - TABLE_EDGE_X
	var out_z: float = absf(p.z) - TABLE_EDGE_Z
	var goal: Vector3 = p
	if out_x >= out_z:
		goal.x = signf(p.x) * maxf(absf(p.x), TABLE_EDGE_X + STAND_GAP + 0.05)
	else:
		goal.z = signf(p.z) * maxf(absf(p.z), TABLE_EDGE_Z + STAND_GAP + 0.05)
	if goal.distance_to(p) < 0.01:
		return
	var tw := ch.create_tween()
	tw.tween_property(ch, "position", goal, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)


## Caminho andando em volta da mesa (sem atravessar), de `from` até `to`.
func _walk_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var path := PackedVector3Array()
	var rx: float = TABLE_EDGE_X + STAND_GAP
	var rz: float = TABLE_EDGE_Z + STAND_GAP
	var blocked := false
	for i: int in range(1, 20):
		var p: Vector3 = from.lerp(to, i / 20.0)
		# Margem do corpo inteiro (com os braços soltos) longe da madeira; perto do
		# destino vale, porque o lugar da tacada fica mais perto da mesa
		if p.distance_to(to) > 0.45 and absf(p.x) < TABLE_EDGE_X + STAND_GAP - 0.02 and absf(p.z) < TABLE_EDGE_Z + STAND_GAP - 0.02:
			blocked = true
			break
	if blocked:
		# Vai pela volta da mesa, pelo lado mais curto
		var corners: Array[Vector3] = [Vector3(rx, from.y, rz), Vector3(-rx, from.y, rz), Vector3(-rx, from.y, -rz), Vector3(rx, from.y, -rz)]
		var a0: float = atan2(from.z, from.x)
		var rel_to: float = wrapf(atan2(to.z, to.x) - a0, 0.0, TAU)
		var ccw: Array[Vector3] = []
		var cw: Array[Vector3] = []
		for c: Vector3 in corners:
			if wrapf(atan2(c.z, c.x) - a0, 0.0, TAU) < rel_to:
				ccw.append(c)
			else:
				cw.append(c)
		var rel := func(c: Vector3) -> float: return wrapf(atan2(c.z, c.x) - a0, 0.0, TAU)
		ccw.sort_custom(func(p: Vector3, q: Vector3) -> bool: return rel.call(p) < rel.call(q))
		cw.sort_custom(func(p: Vector3, q: Vector3) -> bool: return rel.call(p) > rel.call(q))
		var list: Array[Vector3] = ccw if _path_len(from, ccw, to) <= _path_len(from, cw, to) else cw
		for c: Vector3 in list:
			path.append(c)
	path.append(to)
	return path


func _path_len(from: Vector3, pts: Array[Vector3], to: Vector3) -> float:
	var total: float = 0.0
	var prev: Vector3 = from
	for p: Vector3 in pts:
		total += prev.distance_to(p)
		prev = p
	return total + prev.distance_to(to)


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
		if i != profile.worn_character():
			others.append(i)
	var spots: Array[Vector3] = [Vector3(-0.3, RoomView.FLOOR_Y, 2.15), Vector3(-0.95, RoomView.FLOOR_Y, 1.05), Vector3(0.95, RoomView.FLOOR_Y, 1.25), Vector3(0.42, RoomView.FLOOR_Y, 0.8)]
	var looks: Array[Dictionary] = [profile.look()]
	for i: int in others:
		looks.append(CharacterPresets.get_look(i))
	var idles: Array[String] = ["Idle", "Idle_Talking", "Idle_TalkingPhone", "Idle_FoldArms"]
	for i: int in mini(looks.size(), spots.size()):
		var ch := ChibiCharacter.new(looks[i])
		ch.idle_anim = idles[i % idles.size()]
		ch.carry_cue = i % 2 == 1 or (i == 0 and profile.outfit.has("cue")) # mostra o taco novo
		add_child(ch)
		ch.position = spots[i]
		ch.face(Vector3(-0.75, 0, 4.0) - spots[i])
		_lobby_characters.append(ch)
	_lobby_timer = 2.5


## No lobby, de vez em quando alguém comemora ou dança (só para dar vida).
func _update_lobby_life(delta: float) -> void:
	if _lobby_characters.size() < 2:
		return
	_lobby_timer -= delta
	if _lobby_timer > 0.0:
		return
	_lobby_timer = randf_range(3.5, 7.0)
	var ch: ChibiCharacter = _lobby_characters[randi_range(1, _lobby_characters.size() - 1)]
	ch.react(["Yes", "Dance", "Jump"].pick_random())


func _build_match_characters() -> void:
	_clear_characters(_characters)
	var idles: Array[String] = ["Idle_FoldArms", "Idle", "Idle_Talking", "Idle_FoldArms"]
	for i: int in state.players.size():
		var ch := ChibiCharacter.new(_player_looks[i])
		ch.idle_anim = idles[i % idles.size()]
		ch.carry_cue = true
		ch.table_rect = Rect2(-TABLE_EDGE_X - 0.02, -TABLE_EDGE_Z - 0.02, (TABLE_EDGE_X + 0.02) * 2.0, (TABLE_EDGE_Z + 0.02) * 2.0)
		ch.table_hand_y = TableView.FRAME_H + 0.045
		add_child(ch)
		ch.arrived.connect(_on_character_arrived.bind(ch))
		_characters.append(ch)
	_place_characters()


func _spectator_spot(i: int) -> Vector3:
	var spots: Array[Vector3] = [
		Vector3(-1.35, RoomView.FLOOR_Y, -1.55), Vector3(1.35, RoomView.FLOOR_Y, -1.55),
		Vector3(-2.0, RoomView.FLOOR_Y, -1.05), Vector3(2.0, RoomView.FLOOR_Y, -1.05),
	]
	return spots[i % spots.size()]


## O lugar de assistir fica perto demais de quem vai tacar (ou atrás dele, onde fica a câmera)?
func _too_close_to_shot(spot: Vector3, shooter_pos: Vector3, angle: float) -> bool:
	var back := Vector3(-cos(angle), 0.0, -sin(angle))
	var flat := Vector3(spot.x, shooter_pos.y, spot.z)
	return flat.distance_to(shooter_pos) < 1.6 or flat.distance_to(shooter_pos + back * 0.8) < 1.5


func _is_shooter(i: int) -> bool:
	return i == state.turn_index and not _placing and phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.STRIKING, Phase.ROLLING]


## Com a Barra de Poder cheia, o taco de cada um ganha o efeito do poder dele (todos veem, também no online).
func _update_cue_power() -> void:
	if state == null:
		return
	var on: bool = CardSystem.has_power(state)
	for i: int in mini(_characters.size(), state.card_slots.size()):
		_characters[i].set_power_level(CardSystem.charge(state, i) / float(CardSystem.FULL_CHARGE) if on else 0.0, CardSystem.power(state, i))
	var who: int = state.turn_index
	_table.cue_power_fx.subtle = _first_person and phase == Phase.AIMING and not _aim_top and _is_local(who)
	_table.cue_power_fx.set_level(CardSystem.charge(state, who) / float(CardSystem.FULL_CHARGE) if on and who < state.card_slots.size() else 0.0, CardSystem.power(state, who) if on and who < state.card_slots.size() else "")


func _shooter() -> ChibiCharacter:
	if state == null or state.turn_index >= _characters.size():
		return null
	return _characters[state.turn_index]


## Todo mundo em pé fora da mesa. Quem está na vez vai até atrás da branca e
## segura o taco; os outros vão para o seu lugar e assistem.
## Com `walk` eles andam em volta da mesa até lá; sem, aparecem direto.
func _place_characters(angle: float = 0.0, walk: bool = false) -> void:
	var shooter_pos := Vector3.INF
	if state.turn_index < _characters.size() and _is_shooter(state.turn_index):
		shooter_pos = _shot_stand(state.ball(0).pos, angle)["pos"]
	for i: int in _characters.size():
		var ch := _characters[i]
		var target: Vector3 = _spectator_spot(i)
		if _is_shooter(i):
			target = shooter_pos
		elif shooter_pos != Vector3.INF and _too_close_to_shot(target, shooter_pos, angle):
			# Ninguém assiste colado em quem vai tacar: vai para o lado oposto da sala
			target = Vector3(target.x, target.y, -target.z)
			if _too_close_to_shot(target, shooter_pos, angle):
				target = Vector3(-target.x, target.y, target.z)
		if walk and ch.position.distance_to(target) > 0.08:
			ch.pose = "idle"
			ch.walk_to(_walk_path(ch.position, target))
		else:
			ch.position = target
			_on_character_arrived(ch)


## Chegou no lugar: quem está na vez pega o taco, os outros olham para a mesa.
func _on_character_arrived(ch: ChibiCharacter) -> void:
	var i: int = _characters.find(ch)
	if i < 0:
		return
	if _is_shooter(i):
		var angle: float = _aim.angle
		ch.rotation.y = float(_shot_stand(state.ball(0).pos, angle)["yaw"])
		ch.pose = "aim"
		_update_cue(state.ball(0).pos, angle, _aim.power if phase == Phase.AIMING else 0.0, true)
		if phase == Phase.AIMING:
			# Chegou com o taco pronto: agora sim a câmera vai para a primeira pessoa
			_cam_speed = 4.0
			_set_camera_shot(state.ball(0).pos, angle)
	else:
		ch.pose = "idle"
		ch.face(-ch.position)


## Mostra o taco e, se tem alguém na vez, põe o personagem no lugar com as
## duas mãos no taco (a mão de apoio fica parada e a do taco anda com ele).
func _update_cue(cue_pos: Vector2, angle: float, power: float, show: bool, _hands: bool = false) -> void:
	if not show:
		_table.update_cue(cue_pos, angle, power, false)
		return
	var st: Dictionary = _shot_stand(cue_pos, angle)
	var dist: float = st["dist"]
	var ch: ChibiCharacter = _shooter()
	if ch != null and _is_shooter(state.turn_index) and ch.is_walking():
		# Ainda chegando: o taco continua na mão dele (nada de taco voando na mesa)
		_table.update_cue(cue_pos, angle, power, false)
		ch.set_destination(st["pos"])
		return
	if state.turn_index < _player_looks.size():
		_table.set_cue_skin(str((_player_looks[state.turn_index].get("outfit", {}) as Dictionary).get("cue", "")))
	# O taco vai até a mão de trás (que fica ~0,4 m atrás do ombro)
	_table.update_cue(cue_pos, angle, power, true, dist + 0.5)
	if ch == null or not _is_shooter(state.turn_index):
		return
	ch.position = st["pos"]
	ch.rotation.y = float(st["yaw"])
	ch.pose = "aim"
	ch.hold_cue(TableView.to_world(cue_pos), _table.cue_stick, _table.cue_length, C.BALL_RADIUS,
		maxf(dist - 0.22, 0.15), maxf(dist - 0.02, 0.3))


# --- fluxo da partida ------------------------------------------------------------

## `balls`: de cada lado, além da 8. `places`: vagas do campeonato.
func _start_match(mode: String, difficulty: int, balls: int = 7, places: int = 4) -> void:
	if mode == "online":
		_ask_rematch()
		return
	if mode == "cup":
		_rewarded_game = -1
		_hud.cup_view.solo = true
		_online.open_solo(profile, places, difficulty, balls)
		return
	_mode = mode
	_run = null
	var me: String = profile.name
	var others: Array[int] = []
	for i: int in CharacterPresets.PRESETS.size():
		if i != profile.worn_character():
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
	state = MatchState.create(players, balls)
	state.one_screen = _mode == "local_2p"
	if profile.cards_on:
		# Partida rápida: você com o seu deck, e os bots com um deck e um poder sorteados do que você já tem
		var decks: Array = []
		var perks: Array = []
		for i: int in players.size():
			decks.append(Deck.random(profile.cards(), _rng) if players[i]["is_bot"] else profile.deck_in(false))
			perks.append({"power": profile.power_in(false) if i == 0 else profile.powers().pick_random(), "plan": i % 2 == 1 and _mode != "local_2p"})
		CardSystem.setup(state, decks, perks, Time.get_ticks_usec())
	_set_map(profile.map)
	_launch_match()


## Começa a partida que está em `state`, com os visuais de `_player_looks`.
func _launch_match() -> void:
	profile.stats.begin_match()
	_set_up_table(Phase.AIMING)
	_begin_turn()


func _set_up_table(first_phase: int) -> void:
	_audio.set_music("match")
	_rng.seed = Time.get_ticks_usec()
	_match_time = 0.0
	_placing = false
	_announced_turn = -1
	phase = first_phase
	_clear_characters(_lobby_characters)
	_build_match_characters()
	_dress_table()
	_table.reset_balls()
	_table.sync_balls(state.balls)
	_table.set_specials(state.specials, state.ownerless)
	_hud.show_game()
	_hud.set_cards_enabled(CardSystem.enabled(state))
	var names: Array = [[], []]
	var looks: Array = [[], []]
	for i: int in state.players.size():
		names[int(state.players[i]["side"])].append(state.players[i]["name"])
		looks[int(state.players[i]["side"])].append(_player_looks[i])
	_hud.set_sides(looks, names)
	_hud.set_scores(_score(0), _score(1))


# --- jornada ---------------------------------------------------------------------

func _on_run_requested(restart: bool) -> void:
	_run = null if restart else RunState.load_saved()
	if _run == null or _run.is_over():
		_run = RunState.create(Time.get_ticks_usec(), profile.level)
		_run.save()
	_mode = "run"
	_open_run()


## Tela entre as partidas, com o lugar do ato no fundo.
func _open_run(summary: String = "") -> void:
	_enter_menu_scene(_run.map_id())
	_hud.show_run(_run, summary)


func _start_run_match(route: int) -> void:
	if not _run.choose_route(route):
		return
	var opp: Dictionary = Opponents.get_opponent(_run.current_opponent)
	var players: Array[Dictionary] = [
		{"name": profile.name, "side": 0, "is_bot": false, "difficulty": 0},
		{"name": opp["name"], "side": 1, "is_bot": true, "difficulty": int(opp["difficulty"])},
	]
	_player_looks = [profile.look(), CharacterPresets.rival_look(int(opp["look"]), profile.character)]
	state = MatchState.create(players, _run.balls_per_group())
	_run.setup_match(state, Time.get_ticks_usec(), profile.power_in(false))
	_launch_match()


# --- história ----------------------------------------------------------------------

func _open_story() -> void:
	_mode = "story"
	_story_table = ""
	_run = null
	var act: int = Story.locate(mini(profile.story_step, Story.playable() - 1))["act"]
	_enter_menu_scene(Story.ACTS[act]["map"])
	_clear_characters(_lobby_characters)
	_hud.show_story()
	await _hud.story_map.wait_settled()
	# O fecho do ato, depois da festa e do poder novo, e a chegada ao seguinte: uma vez cada
	var done: int = profile.story_acts_done
	if done > profile.story_outros and _hud.story_map.is_visible_in_tree():
		profile.story_outros = done
		profile.save()
		await _tell_on_map(Story.ACTS[done - 1].get("outro", []))
	if profile.story_intros <= act and _hud.story_map.is_visible_in_tree():
		profile.story_intros = act + 1
		profile.save()
		await _tell_on_map(Story.ACTS[act]["intro"])


## Conta `lines` por cima do mapa da história.
func _tell_on_map(lines: Array) -> void:
	if lines.is_empty():
		return
	_hud.story_map.set_quiet(true)
	_hud.dialogue.open(lines, "", profile)
	await _hud.dialogue.finished
	_hud.story_map.set_quiet(false)


## A conversa antes do confronto; quando acaba, a partida começa.
func _talk_story(index: int) -> void:
	if not _hud.deck_ready():
		return
	_story_fight = index
	_story_won = false
	_story_table = Story.table_of(index)
	_set_map(Story.act_of(index)["map"])
	_dress_table() # no mesmo ato o lugar não muda, mas a mesa sim
	_hud.hide_for_talk()
	_hud.dialogue.open(Story.fight(index)["before"], Story.fight(index)["rivals"][0], profile)
	await _hud.dialogue.finished
	_start_story_match()


func _start_story_match() -> void:
	var f: Dictionary = Story.fight(_story_fight)
	var players: Array[Dictionary] = Story.players(_story_fight, profile, _player_looks)
	state = MatchState.create(players, int(f["balls"]))
	var decks: Array = []
	var perks: Array = []
	for i: int in players.size():
		decks.append(profile.deck_in(false) if i == 0 else Story.deck_for(_story_fight, i))
		perks.append({"power": profile.power_in(false) if i == 0 else Story.power_of(_story_fight) if i % 2 == 1 else CardLibrary.FIRST_POWER})
		if i > 0:
			perks[i]["hand"] = Story.rival_extra(_story_fight)
			perks[i]["plan"] = i % 2 == 1
	CardSystem.setup(state, decks, perks, Time.get_ticks_usec())
	_launch_match()


## Fim do confronto: o adversário fala, ganhando ou perdendo, e você volta para o mapa.
func _end_story_match() -> void:
	var lines: Array = Story.fight(_story_fight).get("after" if _story_won else "lose", [])
	if not lines.is_empty():
		_enter_menu_scene(_map_id) # a mesa vazia no fundo, como na conversa de antes
		_clear_characters(_lobby_characters)
		_hud.hide_for_talk()
		_hud.dialogue.open(lines, Story.fight(_story_fight)["rivals"][0], profile)
		await _hud.dialogue.finished
	_open_story()


func _leave_run() -> void:
	_run.save()
	_run = null
	_back_to_menu()


func _on_game_over_closed() -> void:
	if _mode == "online":
		_leave_online()
	elif _mode == "run":
		var summary: String = ""
		if _run.is_over():
			RunState.delete_saved()
			if _run.step == RunState.Step.WON:
				profile.runs_won += 1
				summary = _reward_text(200, 150)
		_open_run(summary)
	elif _mode == "story":
		_end_story_match()
	else:
		_back_to_menu()


## "Sair da partida" no menu de pausa: sair no meio de uma partida da jornada conta como derrota.
func _on_pause() -> void:
	if phase == Phase.GAME_OVER:
		_on_game_over_closed()
		return
	var asked: MatchState = state
	if _mode == "online":
		_hud.confirm(("Quer sair do %s?" % _hud.cup_view.word() if _is_spectator() else "Sair agora é desistir %s. Quer sair mesmo?" % ("da partida" if _cup == null else "do " + _hud.cup_view.word())), "Sair", _give_up_online)
		return
	if _mode != "run":
		_hud.confirm("Sair agora perde esta partida. Quer sair mesmo?", "Sair", func() -> void:
			if state == asked:
				_count_giving_up()
				if _mode == "story":
					_open_story()
				else:
					_back_to_menu())
		return
	_hud.confirm("Sair agora conta como derrota e custa 1 vida. Quer sair mesmo?", "Sair", func() -> void:
		if state != asked or phase in [Phase.GAME_OVER, Phase.MENU]:
			return
		_count_giving_up()
		_run.report_result(false)
		_run.save()
		_on_game_over_closed())


func _back_to_menu() -> void:
	_story_table = ""
	_enter_menu_scene(profile.map)
	_hud.show_menu()


## Sai da mesa e põe os personagens do lobby no mapa `map_id`.
func _enter_menu_scene(map_id: String) -> void:
	_picking = -1
	_placing = false
	_set_map(map_id)
	_dress_table()
	_audio.set_music("lobby")
	phase = Phase.MENU
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_clear_characters(_characters)
	_update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_hud.set_one_eye(false)
	_held_fx.clear()
	_hold_table = false
	_table_pending = false
	_fx_left = 0.0
	_table.show_shot_params(ShotParams.new())
	_table.tip(Vector2.ZERO)
	_table.show_meteor(-1)
	_table.set_cue_fx([] as Array[String])
	_table.hide_guide()
	_table.set_cue_flipped(false)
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
	if GoldenShot.shooting(state):
		return GoldenShot.hits(state)[side]
	var g: int = state.side_groups[side]
	if g == MatchState.Group.NONE:
		return 0
	if not state.golden.is_empty(): # na disputa as outras bolas saem da mesa
		return state.own_count() - (state.golden["left"] as Array).filter(func(id: int) -> bool: return state.owner_group(id) == g).size()
	return state.own_count() - state.remaining_in_group(g)


func _refresh_hud() -> void:
	var p: Dictionary = state.current_player()
	var group: int = state.side_groups[state.current_side()]
	var mine: bool = state.turn_index == _viewer() and _mode != "local_2p"
	var note: String = MatchState.group_name(group)
	var short: String = note
	if _placing:
		note = "Falta! Coloque a branca onde quiser" if mine or _mode == "local_2p" else "Colocando a branca"
	elif GoldenShot.shooting(state):
		note = "Tacada de ouro: encaçape a 8"
		short = "Encaçape a 8"
	elif group == MatchState.Group.NONE:
		note = "Mesa aberta: a primeira bola define o grupo"
		short = "Mesa aberta"
	elif state.remaining_in_group(group) == 0:
		note = "Falta a bola 8"
		short = "" # o cartão já diz "Só falta a 8!"
	var who: String = "Sua vez" if mine else "Vez de %s" % p["name"]
	if state.players.size() > 2 and not mine:
		who += " (sua dupla)" if state.turn_index % 2 == _viewer() % 2 else " (adversário)"
	_hud.set_turn(who, note, mine, short)
	_hud.set_active_player(state.current_side(), state.turn_index >> 1, _player_looks[state.turn_index])
	_hud.set_scores(_score(0), _score(1))
	_refresh_cards()


# --- cartas na partida -------------------------------------------------------------

## Quem está olhando a tela: você ou, com dois no mesmo aparelho, quem está na vez.
func _viewer() -> int:
	if _mode == "online":
		return _me
	return state.turn_index if _mode == "local_2p" else 0


## Só assistindo à mesa de outros, no torneio?
func _is_spectator() -> bool:
	return _mode == "online" and _me < 0


## É gente jogando neste aparelho (e não um bot ou alguém pela internet)?
func _is_local(i: int) -> bool:
	return i == _me if _mode == "online" else not bool(state.players[i]["is_bot"])


func _player_name(i: int) -> String:
	if i < 0:
		return "todos"
	return "você" if i == _viewer() and _mode != "local_2p" else String(state.players[i]["name"])


## Bolas que faltam, cartas na mão e giz de cada lado do placar.
func _refresh_side_info() -> void:
	var show_cards: bool = state.players.size() == 2 and CardSystem.enabled(state)
	for side: int in 2:
		var ids: Array[int] = []
		var left: Array[int] = []
		var powers: Array[Dictionary] = []
		for i: int in range(side, state.players.size(), 2):
			powers.append({"id": CardSystem.power(state, i), "charge": CardSystem.charge(state, i)})
		var g: int = state.side_groups[side]
		if g != MatchState.Group.NONE and state.golden.is_empty():
			for i: int in state.per_group:
				var id: int = (1 if g == MatchState.Group.SOLIDS else 9) + i
				if id in state.ownerless:
					continue
				ids.append(id)
				if not state.ball(id).pocketed:
					left.append(id)
		_hud.set_side_info(side, ids, left, state.own_count(),
			CardSystem.seen_hand(state, _viewer(), side) if show_cards else -1, CardSystem.seen_chalk(state, _viewer(), side) if show_cards else 0,
			powers)


## Nome apontando para a cabeça de cada personagem. Some enquanto você mira, para não atrapalhar.
func _update_tags() -> void:
	var tags: Array[Dictionary] = []
	if phase not in [Phase.MENU, Phase.GAME_OVER] and state != null and not _first_person and _picking < 0:
		for i: int in mini(_characters.size(), state.players.size()):
			var head: Vector3 = _characters[i].head_center()
			if not _characters[i].visible or _camera.is_position_behind(head):
				continue
			var mine: bool = i == _viewer() and _mode != "local_2p"
			var at: Vector2 = _camera.unproject_position(head)
			var radius: float = at.distance_to(_camera.unproject_position(head + _camera.global_basis.y * ChibiCharacter.HEAD_RADIUS))
			var screen := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
			if i != state.turn_index and not screen.grow(radius * 0.5).has_point(at):
				continue # fora da tela: só quem está na vez continua marcado, na borda
			tags.append({"id": i, "head": at, "radius": radius, "text": "Você" if mine else String(state.players[i]["name"]),
				"side": i % 2, "active": i == state.turn_index, "alpha": 1.0 - _characters[i].fade * 0.8})
	_hud.set_tags(tags)


## A sua mão, o que dá para jogar agora e os efeitos ativos.
func _refresh_hand() -> void:
	_refresh_side_info()
	_refresh_steal()
	var none: Array[String] = []
	_refresh_power()
	if not CardSystem.enabled(state):
		_hud.set_effects([])
		_hud.set_partner("", none, 0)
		return
	var me: int = _viewer()
	if state.players.size() > 2:
		var partner: int = (me + 2) % 4
		_hud.set_partner(state.players[partner]["name"], CardSystem.hand(state, partner), CardSystem.chalk(state, partner))
	else:
		_hud.set_partner("", none, 0)
	var reasons: Array[String] = []
	for i: int in CardSystem.hand(state, me).size():
		reasons.append(CardSystem.why_not(state, me, i))
	_hud.set_hand(CardSystem.hand(state, me), CardSystem.chalk(state, me), CardSystem.MAX_CHALK, reasons)
	var no_sale: Array[String] = []
	var values: Array[int] = []
	if me == state.turn_index and not state.shot_running:
		for i: int in reasons.size():
			no_sale.append(CardSystem.why_not_sell(state, me, i))
			values.append(CardSystem.sell_value(state, me, i))
	_hud.set_sale(no_sale, values)
	var guard: String = CardSystem.guard_on(state, me)
	if guard == "" and _guard_seen != "" and state.shot_count > 0 and _mode != "local_2p":
		_hud.toast("%s: acabou, você não está mais protegido" % CardLibrary.get_card(_guard_seen).title)
	_guard_seen = guard
	_hud.set_guard(guard, CardSystem.guard_rounds(state, me))
	_hud.set_effects(EffectInfo.list(state, me))


func _refresh_power() -> void:
	var me: int = _viewer()
	var why: String = CardSystem.why_not_power(state, me)
	if why == "" and phase != Phase.AIMING:
		why = "Só na hora de tacar"
	_hud.set_power_meter(CardSystem.power(state, me), CardSystem.charge(state, me), why, me)


## O que as cartas de quem joga fazem na branca e nas caçapas, só para o desenho.
func _cue_card_fx(player: int) -> Array[String]:
	var out: Array[String] = []
	for m: Dictionary in CardSystem.active_for(state, player):
		var e: CardEffect = CardLibrary.get_card(String(m["card"])).effect
		if e is HellfireEffect:
			out.append("fire")
		elif e is StickyEffect:
			out.append("sticky")
		elif e is GhostEffect:
			out.append("ghost")
	return out

## A bola escolhida com a carta `id` (Meteoro, Ímã), enquanto ela espera a tacada; -1 = nenhuma. Só para o desenho.
func _chosen_ball(card_id: String) -> int:
	for m: Dictionary in state.modifiers:
		if String(m["card"]) == card_id:
			var id: int = int((m["data"] as Dictionary).get("ball0", -1))
			var b: SimBall = state.ball(id)
			if b != null and not b.pocketed:
				return id
	return -1

## Atualiza a mão e o que os efeitos mudam na mesa, na mira e na tela da tacada atual.
func _refresh_cards() -> void:
	_refresh_hand()
	var me: int = state.turn_index
	_flags = CardSystem.aim_flags(state, me)
	_params = CardSystem.shot_params(state)
	_refresh_table_cards()
	_table.set_cue_flipped(_flags.has("inverted"))
	_aim.reversed = _flags.has("inverted")
	_hud.set_one_eye(_flags.has("one_eye") and _is_local(state.turn_index), 1.0 if state.shot_count % 2 == 0 else -1.0)
	_guide_dirty = true
	_preview = null # as cartas mudaram: o traçado antigo não vale mais


## O que as cartas desenham na mesa (boca da caçapa, buraco, meteoro, efeitos na branca).
## Esperando o aviso de uma carta de outra pessoa, fica para depois (`_release_held_fx`).
func _refresh_table_cards() -> void:
	if phase != Phase.ROLLING:
		_table.tip(Vector2.ZERO)
	if _hold_table:
		_table_pending = true
		return
	_table.show_shot_params(_params)
	_table.show_meteor(_chosen_ball("meteor"))
	_table.show_magnet(_chosen_ball("magnet"))
	_table.set_cue_fx(_cue_card_fx(state.turn_index))


## Jogou uma carta da mão: de ajuda na sua vez, ou para atrapalhar a do inimigo.
func _on_card_play(index: int, pocket: int = -1, enemy: int = -1, balls: Array[int] = []) -> void:
	if phase in [Phase.MENU, Phase.GAME_OVER] or _is_choosing():
		return
	var me: int = _viewer()
	if CardSystem.why_not(state, me, index, enemy) != "":
		return
	var card: CardData = CardLibrary.get_card(CardSystem.hand(state, me)[index])
	if card.effect.needs_enemy() and not card.effect.random_enemy() and enemy < 0 and state.players.size() > 2:
		_open_enemy_picker(index, card)
		return
	enemy = CardSystem.victim(state, me, index, enemy)
	var target: int = CardSystem.target_player(state, me, card, enemy)
	if card.effect.needs_pocket() and pocket < 0:
		_pick_enemy = enemy
		_open_pocket_picker(index, card, target)
		return
	if card.effect.needs_balls() > 0 and balls.is_empty():
		_open_ball_picker(index, card)
		return
	if _mode == "online":
		_online.send({"type": "play_card", "index": index, "id": card.id, "pocket": pocket, "enemy": enemy, "balls": balls})
		return
	if CardSystem.play(state, me, index, pocket, enemy, balls) == "":
		return
	_after_play()


## Vende uma carta da mão pelo giz que ela custa.
func _on_card_sell(index: int) -> void:
	var me: int = _viewer()
	if phase != Phase.AIMING or _is_choosing() or _shot_wait >= 0.0 or CardSystem.why_not_sell(state, me, index) != "":
		return
	var id: String = CardSystem.hand(state, me)[index]
	if _mode == "online":
		_online.send({"type": "sell_card", "index": index, "id": id})
		return
	_tell_sold(id, CardSystem.sell(state, me, index))
	_refresh_hand()


## A carta vendida cai no giz.
func _tell_sold(id: String, gain: int) -> void:
	_audio.play("chips", 0.8)
	_hud.sell_card(id)
	_hud.set_message("%s vendida: +%d de giz" % [CardLibrary.get_card(id).title, gain])


## Usa o poder da barra cheia (na sua vez, antes de tacar).
func _use_power() -> void:
	if phase != Phase.AIMING or _is_choosing() or _shot_wait >= 0.0 or CardSystem.why_not_power(state, _viewer()) != "":
		return
	if _mode == "online":
		_online.send({"type": "power"})
		return
	CardSystem.use_power(state, _viewer())
	_after_play()


## Mostra na tela a carta ou o poder que acabou de ser usado neste aparelho.
func _after_play() -> void:
	_tell_play(state.last_play)
	_show_table_changes()
	if phase in [Phase.ROLLING, Phase.REACTING]:
		_refresh_hand() # a tacada que está rolando não muda mais
		return
	_refresh_table_info()
	if phase == Phase.BOT_THINKING:
		_plan_bot_shot() # mudou a mesa dele: ele repensa a tacada


## Conta o que aconteceu com a carta ou o poder (`p` como em MatchState.last_play).
func _tell_play(p: Dictionary) -> void:
	_note_guard(p)
	_count_play(p)
	var card: CardData = CardLibrary.get_card(String(p["id"]))
	var by: int = int(p["by"])
	var quiet: bool = by == _viewer() and p["how"] == "" and (p["extra"] as Array).is_empty() and (p["taken"] as Array).is_empty() and not CardLibrary.is_power(card.id)
	if quiet:
		_card_table_fx(card.id) # a sua: sem aviso grande, aparece já
	else:
		_hold_fx(card.id)
	if CardLibrary.is_power(card.id):
		_announce_play(p)
		return
	_audio.play("card", 0.9)
	# A sua carta que pegou onde você queria só precisa da mensagem; o resto ganha o aviso grande
	if by == _viewer() and p["how"] == "" and (p["extra"] as Array).is_empty() and (p["taken"] as Array).is_empty():
		if card.effect.guards() != "":
			_hud.set_message("Protegido com %s! O adversário não sabe" % card.title)
			return
		_hud.set_message("%s em %s!" % [card.title, _player_name(int(p["to"]))] if int(p["to"]) >= 0 else "%s!" % card.title)
		_animate_play(p)
		return
	_announce_play(p)


## O aviso grande de uma jogada: quem usou, em quem e no que deu.
func _announce_play(p: Dictionary) -> void:
	_mark_stolen(p)
	if int(p["by"]) == _viewer() and p.get("how", "") != "stolen":
		_hud.take_card(p["id"]) # o aviso já mostra a carta: ela não precisa voar também
	var players: Array[Dictionary] = []
	for i: int in state.players.size():
		players.append({"name": String(state.players[i]["name"]), "look": _player_looks[i], "side": int(state.players[i]["side"])})
	var me: int = -1 if _mode == "local_2p" else _viewer()
	if CardLibrary.is_power(p["id"]):
		_announce_power(p, players, me)
		return
	_hud.announce_play(p.duplicate(true), players, me)


## O poder ganha uma cena só dele, também na tela dos outros.
func _announce_power(p: Dictionary, players: Array[Dictionary], me: int) -> void:
	var by: int = int(p["by"])
	var to: int = int(p.get("to", -1))
	var names: Array[String] = []
	for player: Dictionary in players:
		names.append(player["name"])
	var top: String = "%s usou o poder" % ("Você" if by == me else names[by])
	if to >= 0:
		top += " em você" if to == me else " em %s" % names[to]
	var note: String = CardLibrary.get_card(p["id"]).description
	if not (p.get("taken", []) as Array).is_empty():
		note = PlayNotice.describe(p, names, me)["note"]
	_hud.announce_power(p.duplicate(true), top, note, int(players[by]["side"]), _is_local(by))


## Quem perdeu carta nesta jogada (-1 = ninguém).
func _loser(p: Dictionary) -> int:
	if p.get("how", "") == "stolen" or not (p.get("taken", []) as Array).is_empty():
		return int(p["by"]) if p.get("how", "") == "reflected" else int(p["to"])
	return -1


## As cartas roubadas de uma jogada.
func _loot(p: Dictionary) -> Array:
	return [p["id"]] if p.get("how", "") == "stolen" else p.get("taken", [])


## Roubaram de você: guarda onde as cartas estavam, antes de a mão na tela mudar.
func _mark_stolen(p: Dictionary) -> void:
	if p.has("spots") or _loser(p) < 0 or _loser(p) != _viewer():
		return
	p["spots"] = _loot(p).map(func(id: String) -> Vector2: return _hud.take_card(id))


## Onde o jogador está na tela: a sua mão, a cabeça do personagem ou o rosto no placar.
func _player_spot(i: int) -> Vector2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	if i == _viewer():
		return Vector2(screen.x * 0.5, screen.y - 70.0)
	if i < _characters.size() and _characters[i].visible:
		var head: Vector3 = _characters[i].head_center()
		var at: Vector2 = _camera.unproject_position(head)
		if not _camera.is_position_behind(head) and Rect2(Vector2.ZERO, screen).grow(-40.0).has_point(at):
			return at
	return _hud.face_spot(int(state.players[i]["side"]), i >> 1)


## A animação de uma jogada, junto com o aviso (que já mostra bloqueio e devolução).
func _animate_play(p: Dictionary) -> void:
	if p.get("flown", false) or _characters.is_empty():
		return
	p["flown"] = true
	var by: int = int(p["by"])
	var to: int = int(p.get("to", -1))
	var how: String = p.get("how", "")
	var loser: int = _loser(p)
	if CardLibrary.is_power(p["id"]):
		var from: Vector2 = _hud.power_spot() if by == _viewer() else _player_spot(by)
		_hud.flights.power(p["id"], from, _player_spot(to) if to >= 0 else _camera.unproject_position(TableView.to_world(state.ball(0).pos)))
	if loser >= 0:
		var thief: int = to if how == "reflected" else by
		var spots: Array = p.get("spots", [])
		var loot: Array = _loot(p)
		for i: int in loot.size():
			var spot: Vector2 = spots[i] if i < spots.size() else _player_spot(loser)
			_hud.flights.steal(loot[i], spot, _player_spot(thief), i * CardFlights.STAGGER)
	elif how == "" and to >= 0 and not CardLibrary.is_power(p["id"]):
		var wait: float = 0.3
		if by == _viewer():
			# A sua carta sai da mão, sobe até o meio e só então voa no inimigo
			_hud.flights.attack(p["id"], Vector2(get_viewport().get_visible_rect().size.x * 0.5, 310.0), _player_spot(to), wait)
		if CardLibrary.get_card(p["id"]).effect is TaxEffect:
			_hud.flights.chalk((CardLibrary.get_card(p["id"]).effect as TaxEffect).amount, _player_spot(to), _player_spot(by), wait + 0.45)


## Mão Leve: a carta escolhida trocou de mão.
func _tell_stolen(by: int, from: int, id: String) -> void:
	_audio.play("card", 0.9)
	if by == from: # Carta na Manga: do próprio baralho, e só quem jogou fica sabendo qual
		if by == _viewer():
			_hud.announce_cards("Você escolheu", [id] as Array[String], 0)
		return
	if by == _viewer() and _counts_for_me():
		profile.stats.add("cards_stolen")
	_announce_play({"id": id, "by": by, "to": from, "how": "stolen"})


## Desenho na mesa de cartas que não mexem na física da tacada (só o visual).
func _card_table_fx(id: String) -> void:
	match id:
		"living_dead":
			_rising = true # _show_table_changes faz as bolas subirem
		"whirlpool":
			_whirling = true # e aqui, rolarem
			_audio.play("card", 0.6)
		"stop_time":
			_fx.clock(TableView.to_world(Vector2.ZERO, 0.0))
		"crazy_deck":
			_fx.card_burst(TableView.to_world(Vector2.ZERO, 0.0))
		"swap_fate":
			_audio.play("card", 0.6)
			for b: SimBall in state.balls:
				if not b.pocketed and b.id != 0 and b.id != 8 and b.id < C.EXTRA_CUE:
					_fx.swirl(TableView.to_world(b.pos))


## Uma carta de outra pessoa: o desenho dela na mesa espera o aviso sair. Com a tacada rolando,
## as bolas seguem a física e só o desenho espera.
func _hold_fx(id: String) -> void:
	_held_fx.append(id)
	if phase not in [Phase.STRIKING, Phase.ROLLING, Phase.REACTING]:
		_hold_table = true


## Saiu o aviso (ou vai sair a tacada): o efeito aparece, e a mesa vai para o lugar novo.
func _release_held_fx() -> void:
	var ids: Array[String] = _held_fx.duplicate()
	_held_fx.clear()
	var was_held: bool = _hold_table
	_hold_table = false
	for id: String in ids:
		_card_table_fx(id)
		_fx_left = maxf(_fx_left, float(CARD_FX_TIME.get(id, HELD_FX_TIME)))
	if was_held:
		_show_table_changes()
		if _table_pending:
			_table.show_shot_params(_params)
			_table.show_meteor(_chosen_ball("meteor"))
			_table.show_magnet(_chosen_ball("magnet"))
			_table.set_cue_fx(_cue_card_fx(state.turn_index))
	_table_pending = false
	_rising = false
	_whirling = false


func _update_held_fx(delta: float) -> void:
	_fx_left = maxf(_fx_left - delta, 0.0)
	if (_hold_table or not _held_fx.is_empty()) and not _hud.is_telling():
		_release_held_fx()


## Ainda tem efeito de carta para aparecer ou acabando na mesa?
func _fx_pending() -> bool:
	return _hold_table or not _held_fx.is_empty() or _fx_left > 0.0

## Uma carta mexeu nas bolas: leva a tela para o lugar novo, com um brilho em cada uma.
func _show_table_changes() -> void:
	if _hold_table:
		_table_pending = true
		return
	var risen: Array[int] = []
	var rolling: Dictionary = {} # id -> de onde sai
	for b: SimBall in state.balls:
		if not b.pocketed and _table.ball_moved(b):
			if _rising:
				_fx.revive(TableView.to_world(b.pos))
				_fx.zombie_hands(TableView.to_world(b.pos))
				risen.append(b.id)
			elif _whirling:
				rolling[b.id] = _table.shown_pos(b.id)
			else:
				_fx.appear(TableView.to_world(b.pos))
	_rising = false
	_whirling = false
	_table.sync_balls(state.balls)
	for id: int in rolling:
		_fx.swirl(TableView.to_world(rolling[id]))
		_table.glide(id, rolling[id], 0.07 * (id % 8))
	for id: int in risen:
		_table.rise(id)
	_watch_the_dead(risen)
	_table.set_specials(state.specials, state.ownerless)


## A câmera chega perto das bolas que saem do pano como zumbis e depois volta sozinha.
func _watch_the_dead(ids: Array[int]) -> void:
	if ids.is_empty():
		return
	var low := Vector2.INF
	var high := -Vector2.INF
	for id: int in ids:
		low = low.min(state.ball(id).pos)
		high = high.max(state.ball(id).pos)
	var middle: Vector3 = TableView.to_world((low + high) / 2.0)
	var from: Vector3 = _cam_target.origin - middle
	from.y = 0.0
	from = from.normalized() if from.length() > 0.3 else Vector3.BACK
	var far: float = 0.65 + low.distance_to(high) * 0.75
	_dead_cam = _look_transform(middle + from * far + Vector3.UP * far * 0.6, middle)
	_dead_cam_left = TableView.RISE_WAIT + TableView.RISE_TIME + 0.3


## Depois de uma carta: grupos, placar, mão e o que muda na mira.
func _refresh_table_info() -> void:
	_refresh_hud()
	_hud.set_scores(_score(0), _score(1))
	if phase == Phase.AIMING:
		_show_my_cue()


# Escolher a caçapa: a câmera sobe e a partida espera (o bot e a próxima vez também).

func _open_pocket_picker(index: int, card: CardData, target: int) -> void:
	_picking = index
	_pick_card = card.id
	_audio.play("click", 0.6)
	_aim.enabled = false
	_cam_speed = 7.0
	_set_camera_top()
	_update_pocket_points()
	_hud.open_pocket_picker(card.id, card.is_attack(), _player_name(target))


func _open_ball_picker(index: int, card: CardData) -> void:
	_picking = index
	_pick_card = card.id
	_audio.play("click", 0.6)
	_aim.enabled = false
	_cam_speed = 7.0
	_set_camera_top()
	_hud.open_ball_picker(card.id, card.effect.needs_balls())
	_update_pocket_points()


func _on_balls_picked(balls: Array[int]) -> void:
	if _picking < 0:
		return
	_on_pocket_picked(-1)
	var index: int = CardSystem.hand(state, _viewer()).find(_pick_card)
	if not balls.is_empty() and index >= 0:
		_on_card_play(index, -1, -1, balls)


## No 2 contra 2: em qual dos dois inimigos a carta cai. A partida espera, como na caçapa.
func _open_enemy_picker(index: int, card: CardData) -> void:
	var options: Array[Dictionary] = []
	var order: Array[int] = CardSystem.enemies(state, _viewer())
	for i: int in order.size():
		var late: bool = state.shot_running or phase == Phase.REACTING
		var note: String = "Está jogando agora" if order[i] == state.turn_index and not late else "É o próximo a jogar" if i == 0 else "Joga depois"
		if state.shot_running and order[i] == state.turn_index:
			note = "Vale na próxima tacada"
		options.append({"player": order[i], "name": state.players[order[i]]["name"], "look": _player_looks[order[i]],
			"note": note, "why": CardSystem.why_not(state, _viewer(), index, order[i])})
	_picking = index
	_pick_card = card.id
	_audio.play("click", 0.6)
	_aim.enabled = false
	_hud.open_enemy_picker(card, options)


## Mão Leve: enquanto a escolha está aberta, a mão do inimigo aparece por cima da partida.
func _refresh_steal() -> void:
	var from: int = CardSystem.stealing_from(state, _viewer())
	if from < 0 or phase == Phase.GAME_OVER:
		_mirror_steal = false
		_steal_wait = -1.0
		_hud.steal_picker.close()
	elif _mirror_steal and not _hud.steal_picker.visible:
		if _steal_wait < 0.0:
			_steal_wait = 0.0 # primeiro a cena do Espelho; `_wait_to_steal` abre a escolha
	else:
		_open_steal()


func _open_steal() -> void:
	var from: int = CardSystem.stealing_from(state, _viewer())
	if from == _viewer():
		_hud.steal_picker.open_pile(CardSystem.steal_options(state, from))
		return
	_hud.steal_picker.open(state.players[from]["name"], CardSystem.hand(state, from), _mirror_steal)


## Tentaram roubar você e o seu Espelho devolveu: a escolha da carta só abre depois que a cena que conta
## isso termina. Antes, abria por cima dela, e ninguém entendia por quê (pedido do dono).
func _wait_to_steal(delta: float) -> void:
	if _steal_wait < 0.0:
		return
	_steal_wait += delta
	if (_steal_wait > 0.5 and not _hud.is_telling()) or _steal_wait > STEAL_SCENE:
		_steal_wait = -1.0
		if CardSystem.stealing_from(state, _viewer()) >= 0:
			_open_steal()


## A sua defesa segurou alguma coisa? E foi o Espelho, devolvendo um roubo?
func _note_guard(p: Dictionary) -> void:
	if String(p.get("how", "")) in ["blocked", "reflected"] and int(p.get("to", -1)) == _viewer():
		_guard_seen = "" # foi gasta, não venceu o prazo
	if String(p.get("how", "")) == "reflected" and int(p.get("to", -1)) == _viewer() and CardLibrary.get_card(p["id"]).effect is StealEffect:
		_mirror_steal = true


func _on_steal_chosen(id: String) -> void:
	if _mode == "online":
		_online.send({"type": "steal", "id": id})
		return
	var from: int = CardSystem.stealing_from(state, _viewer())
	if CardSystem.steal(state, _viewer(), id) != "":
		_tell_stolen(_viewer(), from, id)
	_refresh_hand()


## A partida espera: você está escolhendo caçapa, inimigo ou carta para roubar.
func _is_choosing() -> bool:
	return _picking >= 0 or _hud.steal_picker.visible or _steal_wait >= 0.0


func _on_enemy_picked(enemy: int) -> void:
	if _picking < 0:
		return
	_on_pocket_picked(-1)
	var index: int = CardSystem.hand(state, _viewer()).find(_pick_card)
	if enemy >= 0 and index >= 0:
		_on_card_play(index, -1, enemy)


func _update_pocket_points() -> void:
	var points := PackedVector2Array()
	var effect: CardEffect = CardLibrary.get_card(_pick_card).effect if _pick_card != "" else null
	for p: Vector2 in SimTable.pockets():
		points.append(_camera.unproject_position(TableView.to_world(p, TableView.FRAME_H)))
	_hud.set_pocket_points(points)
	_hud.set_ball_points(_ball_points().filter(func(b: Dictionary) -> bool: return not b["id"] in [0, 8] \
			and (effect == null or effect.ball_ok(state, _viewer(), int(b["id"])) and _hud.picked_balls().all(func(other: int) -> bool:
				return other == int(b["id"]) or effect.pair_ok(state, _viewer(), other, int(b["id"]))))))


## Onde cada bola da mesa aparece na tela: [{"id", "at", "radius"}].
func _ball_points() -> Array[Dictionary]:
	var balls: Array[Dictionary] = []
	for b: SimBall in state.balls:
		var center: Vector3 = TableView.to_world(b.pos)
		if b.pocketed or _camera.is_position_behind(center):
			continue
		var at: Vector2 = _camera.unproject_position(center)
		balls.append({"id": b.id, "at": at, "radius": at.distance_to(_camera.unproject_position(center + _camera.global_basis.x * C.BALL_RADIUS))})
	return balls


# Qual é essa bola? O mouse em cima mostra o balão. No toque, um toque rápido na bola mostra e
# outro fora dela esconde; arrastar continua só mirando.

func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_touch = event.device == InputEvent.DEVICE_ID_EMULATION
		if not _touch:
			_tapped_ball = -1


func _track_ball_tap(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT or not _touch:
		return
	if mb.pressed:
		_tap_from = mb.position
		_tap_time = Time.get_ticks_msec()
	elif mb.position.distance_to(_tap_from) < TAP_SLOP and Time.get_ticks_msec() - _tap_time < TAP_MSEC:
		var id: int = _ball_at(_ball_points(), mb.position, TOUCH_REACH).get("id", -1)
		_tapped_ball = -1 if id == _tapped_ball else id


## A bola nesse ponto da tela, ou a mais perto até `reach` pixels da borda. {} = nenhuma.
static func _ball_at(balls: Array[Dictionary], at: Vector2, reach: float) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = reach
	for b: Dictionary in balls:
		# Dentro da bola conta como 0; empatou, vale a da frente (maior na tela)
		var d: float = maxf(at.distance_to(b["at"]) - float(b["radius"]), 0.0)
		if d < best_d or (d == best_d and not best.is_empty() and float(b["radius"]) > float(best["radius"])):
			best_d = d
			best = b
	return best


func _update_ball_balloon() -> void:
	var ball: Dictionary = {}
	if phase in [Phase.AIMING, Phase.BOT_THINKING, Phase.REACTING] and _shot_wait < 0.0:
		if _touch:
			for b: Dictionary in _ball_points():
				if b["id"] == _tapped_ball:
					ball = b
		elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _hud.is_over_table():
			ball = _ball_at(_ball_points(), get_viewport().get_mouse_position(), MOUSE_REACH)
	else:
		_tapped_ball = -1
	if ball.is_empty():
		_hud.ball_balloon.hide_ball()
	else:
		_hud.ball_balloon.show_ball(ball, BallBalloon.info(state, ball["id"], -1 if _is_spectator() else _viewer() % 2))


func _on_pocket_picked(pocket: int) -> void:
	if _picking < 0:
		return
	_picking = -1
	_hud.close_pickers()
	if phase == Phase.AIMING:
		_aim.enabled = not _aim_top and _shot_wait < 0.0
		_cam_speed = 6.0
		_set_camera_shot(state.ball(0).pos, _aim.angle)
	elif _is_watching():
		_cam_speed = 4.0
		_apply_watch_camera()
	# A mão pode ter mudado enquanto você escolhia (alguém roubou uma carta)
	var index: int = CardSystem.hand(state, _viewer()).find(_pick_card)
	if pocket >= 0 and index >= 0:
		_on_card_play(index, pocket, _pick_enemy)


# Falta do outro lado: a branca vai para onde você quiser. A mesa fica vista de cima e o
# personagem só anda até a bola depois do "Pronto". Até tacar, dá para voltar e mudar.

func _start_placing() -> void:
	_placing = true
	_aim_top = true
	_place_dirty = false
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_table.hide_guide()
	_update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_place_characters(0.0, true)
	_hud.placer.open()
	_cam_speed = 5.0
	_set_camera_top()
	_refresh_hud()
	_update_help()


func _finish_placing() -> void:
	if not _placing or phase != Phase.AIMING or _picking >= 0:
		return
	_placing = false
	_aim_top = false
	_aim_sent = {} # a mira que vai agora conta aos outros que a branca está no lugar
	_aim_wait = 0.0
	_hud.placer.close()
	_refresh_hud()
	_start_aiming(_first_angle())


## Ponto da tela -> ponto da mesa.
func _table_point(at: Vector2) -> Vector2:
	var from: Vector3 = _camera.project_ray_origin(at)
	var dir: Vector3 = _camera.project_ray_normal(at)
	if dir.y > -0.01:
		return Vector2.INF
	var hit: Vector3 = from + dir * ((C.BALL_RADIUS - from.y) / dir.y)
	return Vector2(hit.x, hit.z)


func _move_cue_ball(to: Vector2) -> void:
	if not _placing or phase != Phase.AIMING or _picking >= 0 or not to.is_finite():
		return
	var p: Vector2 = SimTable.nearest_place(state.balls, to)
	if p.is_finite() and state.place_cue(p):
		_table.sync_balls(state.balls)
		_hud.placer.set_ball(_camera.unproject_position(TableView.to_world(p)))
		_place_dirty = true


func _update_aim_effects(delta: float) -> void:
	if _placing:
		return
	_sway_time += delta
	if _flags.has("shaky"):
		_sway = sin(_sway_time * 2.6) * 0.044 + sin(_sway_time * 6.3) * 0.019
		_show_my_cue()
		_guide_dirty = true
	else:
		_sway = 0.0
	# O traçado simula a tacada de verdade, um pedaço por quadro para não engasgar.
	# Mexeu na mira no meio da conta: termina esta, mostra e começa outra.
	if not _flags.has("guide"):
		_preview = null
		_table.hide_guide()
		return
	if _preview == null and _guide_dirty:
		_guide_dirty = false
		var power: float = _aim.power if _aim.power > 0.05 else 0.55
		_preview = ShotPreview.new(state, _aim.angle + _sway, power, _spin, int(_flags["guide"]), _elevation)
	if _preview == null:
		return
	var whole: bool = int(_flags["guide"]) == ShotPreview.WHOLE
	var done: bool = _preview.advance(GUIDE_BUDGET_USEC * (2 if whole else 1))
	# A tacada inteira é longa: mostra o começo logo e vai crescendo, ou recomeça se a mira andou
	if done or (whole and _preview.has_enough()):
		_table.show_guide(_preview.result())
		if done or _guide_dirty:
			_preview = null


## Próximo quadro com o jogo andando (na pausa, espera).
func _next_frame() -> void:
	await get_tree().process_frame
	while get_tree().paused:
		await get_tree().process_frame


## Taco do jogador na mira atual, com a tremedeira se tiver.
func _show_my_cue() -> void:
	if _placing:
		return
	_guide_dirty = true
	_update_cue(state.ball(0).pos, _aim.angle + _sway, _aim.power, true, true)


func _begin_turn() -> void:
	if GoldenShot.voting(state):
		_open_vote()
		_run_local_vote()
		return
	if GoldenShot.shooting(state):
		GoldenShot.place(state)
	var played: Array[Dictionary] = []
	CardSystem.begin_turn(state)
	var p: Dictionary = state.current_player()
	if bool(p["is_bot"]):
		played = CardSystem.bot_play(state, int(p["difficulty"]), _rng)
		if state.cue_free:
			state.place_cue(BotPlayer.choose_place(state, int(p["difficulty"]), _rng))
			state.cue_free = false
	var attacks: Array[Dictionary] = CardSystem.bots_react(state, _bot_level(), _rng)
	_hold_plays(played, attacks)
	_show_table_changes()
	_show_turn(played, attacks)


# --- tacada de ouro -----------------------------------------------------------------------
# A 8 caiu antes da hora: a mesa vota (GoldenShot). No online quem conta os votos é o
# MatchServer; aqui, _run_local_vote.

func _open_vote() -> void:
	phase = Phase.VOTING
	_announced_turn = -1
	_shot_wait = -1.0
	_placing = false
	_aim_top = false
	_aim.enabled = false
	if _picking >= 0:
		_on_pocket_picked(-1)
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_hud.set_cards_enabled(false)
	_table.hide_guide()
	_update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_place_characters(0.0, true)
	for ch: ChibiCharacter in _characters:
		ch.set_power_level(0.0)
	_show_table_changes()
	_refresh_hud()
	_hud.set_message("") # o painel já diz
	_hud.set_turn("Votação", "Acabar ou tacada de ouro?", false)
	_cam_speed = 4.0
	_apply_watch_camera()
	_update_help()
	_audio.play("my_turn", 0.8, 0.0)
	var players: Array[Dictionary] = []
	for i: int in state.players.size():
		players.append({"name": "Você" if i == _viewer() and _mode != "local_2p" else String(state.players[i]["name"]), "look": _player_looks[i]})
	var again: bool = int(state.golden["round"]) > 1
	_hud.golden_vote.open("Empate na tacada de ouro!" if again else "A 8 caiu antes da hora!",
		_vote_note(),
		players, MatchServer.VOTE_TIME if _mode == "online" else -1.0)
	_show_votes()


func _vote_note() -> String:
	var side: int = 1 - int(state.golden["loser"])
	var names: PackedStringArray = _side_names(side)
	var other: String = " e ".join(_side_names(1 - side))
	var whose: String = "de " + " e ".join(names)
	var has_side: bool = _mode != "local_2p" and not _is_spectator()
	if has_side and int(state.players[_viewer()]["side"]) == side:
		whose = "sua" if names.size() == 1 else "da sua dupla"
	elif has_side:
		other = "você" if names.size() == 1 else "a sua dupla"
	return "Acabar agora: a vitória é %s\nTacada de ouro: se %s ganhar, o jogo volta de onde estava" % [whose, other]


func _side_names(side: int) -> PackedStringArray:
	var names: PackedStringArray = []
	for p: Dictionary in state.players:
		if int(p["side"]) == side:
			names.append(p["name"])
	return names


## Quem vota agora neste aparelho (-1 = ninguém).
func _next_voter() -> int:
	for i: int in state.players.size():
		if _is_local(i) and int(state.golden["votes"][i]) < 0:
			return i
	return -1


func _show_votes() -> void:
	var i: int = _next_voter()
	var ask: String = "" if i < 0 else "%s, o que você quer?" % state.players[i]["name"] if _mode == "local_2p" else "O que você quer?"
	_hud.golden_vote.set_votes(state.golden["votes"], ask)


func _on_golden_voted(gold: bool) -> void:
	if phase != Phase.VOTING:
		return
	_audio.play("click", 0.8)
	if _mode == "online":
		_online.send({"type": "golden_vote", "gold": gold})
		return
	GoldenShot.vote(state, _next_voter(), gold)
	_show_votes()


## Sem internet: os bots votam sozinhos e, com todos os votos, a partida segue.
func _run_local_vote() -> void:
	var asked: MatchState = state
	var time: float = 0.0
	var counted: float = 0.0
	while counted < MatchServer.VOTE_SHOW:
		await _next_frame()
		if state != asked or phase != Phase.VOTING:
			return
		time += get_process_delta_time()
		if GoldenShot.all_voted(state):
			counted += get_process_delta_time()
			continue
		for i: int in state.players.size():
			if bool(state.players[i]["is_bot"]) and time > MatchServer.BOT_VOTE + i * 0.4 and GoldenShot.vote(state, i, GoldenShot.bot_vote(state, i, _rng)):
				_show_votes()
	var result: Dictionary = GoldenShot.close_vote(state, _rng)
	if result.is_empty():
		_begin_turn()
	else:
		_show_result(state.turn_index, state.current_side(), result)


func _apply_golden(d: Dictionary) -> void:
	if phase == Phase.GAME_OVER:
		return
	NetProtocol.apply_state(state, d["state"])
	if not GoldenShot.voting(state):
		return
	if phase == Phase.VOTING:
		_show_votes()
	else:
		_open_vote()


## Dificuldade dos bots desta partida.
func _bot_level() -> int:
	for p: Dictionary in state.players:
		if bool(p["is_bot"]):
			return int(p["difficulty"])
	return 0


## Prepara a tela para a vez que está em `state`. `played`: cartas que o bot jogou ao começar;
## `attacks`: as que os bots do outro time jogaram contra ele, como em `MatchState.last_play`.
## Cartas do começo da vez (do bot e as de atrapalhar dos bots): todas ganham aviso, então o
## efeito delas na mesa espera o aviso sair. Antes, nem aparecia (o relógio do Parar o Tempo).
func _hold_plays(played: Array[Dictionary], attacks: Array[Dictionary]) -> void:
	for list: Array[Dictionary] in [CardSystem.seen_plays(state, played, _viewer()), attacks]:
		for p: Dictionary in list:
			_hold_fx(String(p["id"]))


func _show_turn(played: Array[Dictionary] = [], attacks: Array[Dictionary] = []) -> void:
	played = CardSystem.seen_plays(state, played, _viewer()) # a defesa do outro time é segredo
	_hud.golden_vote.close()
	_hud.set_cards_enabled(CardSystem.enabled(state)) # na tacada de ouro elas saem de cena
	_sway = 0.0
	# Toda vez começa em primeira pessoa e com o taco deitado
	_aim_top = false
	_elevation = 0.0
	_table.cue_elevation = 0.0
	_elev_slider.value = 0.0
	_placing = state.cue_free
	_place_to = Vector2.INF
	_hud.placer.close()
	for list: Array[Dictionary] in [played, attacks]:
		for play: Dictionary in list:
			_mark_stolen(play) # antes de a mão na tela mudar
			_note_guard(play)
	_refresh_hud()
	var new_player: bool = _announce_turn()
	# O que pegou em alguém (ou soltou mais efeitos) ganha o aviso grande; o resto, só a lista
	var helped: Array[String] = []
	for play: Dictionary in played:
		if CardLibrary.is_power(play["id"]) or int(play["to"]) >= 0 or not (play["extra"] as Array).is_empty():
			_announce_play(play)
		else:
			helped.append(play["id"])
	_hud.announce_cards("%s usou" % state.current_player()["name"], helped)
	for a: Dictionary in attacks:
		_announce_play(a)
	for list: Array[Dictionary] in [played, attacks]:
		for play: Dictionary in list:
			_count_play(play)
	if not played.is_empty() or not attacks.is_empty():
		_audio.play("card", 0.9)
	_hud.set_hand_visible(not _is_spectator())
	_table.hide_guide()
	var angle: float = _first_angle()
	_aim.angle = angle
	_spin = Vector2.ZERO
	_table.cue_spin = Vector2.ZERO
	if not _is_local(state.turn_index):
		phase = Phase.BOT_THINKING
		_aim.enabled = false
		_hud.set_power_interactive(false)
		_hud.set_spin_visible(false, true)
		_cam_speed = 4.0
		_apply_watch_camera()
		_update_help()
		if _mode == "online":
			_watch_player(angle)
		else:
			_plan_bot_shot()
	else:
		phase = Phase.AIMING
		if not new_player:
			_audio.play("turn", 0.5, 0.0) # joga de novo: só o toque curto
		if _placing:
			_start_placing()
		else:
			_start_aiming(angle)


## Faixa no meio da tela e som quando muda quem joga (quem joga de novo já tem a mensagem).
## Devolve true se mudou.
func _announce_turn() -> bool:
	var i: int = state.turn_index
	if i == _announced_turn:
		return false
	_announced_turn = i
	var mine: bool = i == _viewer() and _mode != "local_2p"
	var note: String = ""
	if _placing:
		note = "Falta! Coloque a branca onde quiser" if _is_local(i) else "Falta! Vai colocar a branca"
	elif GoldenShot.shooting(state):
		note = "Tacada de ouro: a mesma jogada para todos"
	elif mine and CardSystem.why_not_power(state, i) == "":
		note = "Seu poder está pronto!"
	elif _mode != "local_2p" and not mine and not _is_spectator():
		note = "Sua dupla" if i % 2 == _viewer() % 2 else "Adversário"
	_hud.show_turn_banner("SUA VEZ!" if mine else "VEZ DE %s" % String(state.players[i]["name"]).to_upper(), note, i % 2, _is_local(i))
	_audio.play("my_turn" if _is_local(i) else "other_turn", 1.0 if _is_local(i) else 0.7, 0.0)
	return true


## Mira inicial: na saída, reto no triângulo; depois, na bola legal mais próxima.
func _first_angle() -> float:
	var cue_pos: Vector2 = state.ball(0).pos
	var targets := state.legal_targets()
	if state.is_break or targets.is_empty():
		return 0.0
	var best: int = targets[0]
	for id: int in targets:
		if state.ball(id).pos.distance_to(cue_pos) < state.ball(best).pos.distance_to(cue_pos):
			best = id
	return (state.ball(best).pos - cue_pos).angle()


## A sua mira começa: o personagem vai até a bola e a câmera desce para o taco.
func _start_aiming(angle: float) -> void:
	var cue_pos: Vector2 = state.ball(0).pos
	_aim.angle = angle
	_place_characters(angle, true)
	_update_cue(cue_pos, angle, 0.0, true, true)
	_cam_speed = 6.0
	_set_camera_shot(cue_pos, angle)
	_aim.enabled = true
	_hud.set_power_interactive(true)
	_hud.set_spin_visible(true, true)
	_update_help()


## O bot decide a jogada antes e já vai andando para o lugar certo dela. Se jogam uma
## carta contra ele no meio disso, começa de novo.
func _plan_bot_shot() -> void:
	_bot_plan += 1
	var cue_pos: Vector2 = state.ball(0).pos
	_bot_shot = BotPlayer.choose_shot(state.clone(), int(state.current_player()["difficulty"]), _rng)
	var angle: float = float(_bot_shot["angle"]) + _rng.randf_range(-0.12, 0.12)
	_aim.angle = angle
	_hud.set_power(0.0)
	_place_characters(angle, true)
	_update_cue(cue_pos, angle, 0.0, true, false)
	_run_bot_turn(_bot_plan)


## O bot ainda está preparando esta tacada?
func _bot_is_on(plan: int) -> bool:
	return phase == Phase.BOT_THINKING and plan == _bot_plan


## Espera o bot chegar no lugar e, se você tem carta para atrapalhar, dá um tempo para usar.
## Olhar uma carta gasta esse tempo mais devagar; escolher a caçapa para o relógio.
func _wait_for_reaction(plan: int) -> void:
	var total: float = REACT_TIME if CardSystem.can_react(state, _viewer()) else 1.2 # dá para ler de quem é a vez
	var left: float = total
	var shown: float = 0.0 # o bot espera o aviso e o efeito das cartas na mesa
	while left > 0.0 or _is_choosing() or (_shooter() != null and _shooter().is_walking()) or (_fx_pending() and shown < FX_WAIT_MAX):
		shown += get_process_delta_time()
		await _next_frame()
		if not _bot_is_on(plan):
			return
		if not _is_choosing():
			left -= get_process_delta_time() * (0.35 if _hud.is_hand_busy() else 1.0)
		if total == REACT_TIME:
			_hud.set_react(maxf(left, 0.0) / total)
	_hud.set_react(-1.0)


func _run_bot_turn(plan: int) -> void:
	var cue_pos: Vector2 = state.ball(0).pos
	await _wait_for_reaction(plan)
	if not _bot_is_on(plan):
		return
	var shot: Dictionary = _bot_shot
	# Ajuste fino da mira (gira um pouquinho) e depois puxa o taco para trás
	var from_angle: float = _aim.angle
	var to_angle: float = float(shot["angle"])
	var t: float = 0.0
	while t < 1.0:
		if not _is_choosing():
			t += get_process_delta_time() / 0.55
		var a: float = lerp_angle(from_angle, to_angle, ease(minf(t, 1.0), -2.0))
		_update_cue(cue_pos, a, 0.0, true, false)
		await _next_frame()
		if not _bot_is_on(plan):
			return
	t = 0.0
	while t < 1.0 or _is_choosing():
		if not _is_choosing():
			t += get_process_delta_time() / 0.5
		var pw: float = float(shot["power"]) * ease(minf(t, 1.0), 0.6)
		_update_cue(cue_pos, to_angle, pw, true, false)
		_hud.set_power(pw)
		await _next_frame()
		if not _bot_is_on(plan):
			return
	_aim.angle = to_angle
	_shoot(to_angle, float(shot["power"]))


func _on_aim_changed(angle: float) -> void:
	if phase == Phase.AIMING:
		var cue_pos: Vector2 = state.ball(0).pos
		_show_my_cue()
		_cam_speed = 18.0 # mirando: a câmera acompanha o taco sem atraso
		_set_camera_shot(cue_pos, angle)


func _on_elevation_changed(elevation: float) -> void:
	if phase != Phase.AIMING:
		return
	_elevation = elevation
	_table.cue_elevation = elevation
	_show_my_cue()
	_cam_speed = 18.0
	_set_camera_shot(state.ball(0).pos, _aim.angle)


func _on_power_changed(power: float) -> void:
	_hud.set_power(power)
	if phase == Phase.AIMING:
		_show_my_cue()


func _on_spin_changed(spin: Vector2) -> void:
	if phase != Phase.AIMING:
		return
	_spin = spin
	_table.cue_spin = spin
	_show_my_cue()


func _on_shot_requested(angle: float, power: float) -> void:
	if phase != Phase.AIMING:
		return
	if _mode == "online":
		if _sync_text() != "":
			return
		_send_shot(angle + _sway, power)
	else:
		_shoot(angle + _sway, power)


## Tacada: o taco vai para frente acelerando, bate na branca (aí a física
## começa) e acompanha um pouquinho antes de sumir.
func _shoot(angle: float, power: float) -> void:
	if _hold_table or not _held_fx.is_empty():
		_release_held_fx() # a tacada não espera: a mesa tem de estar certa antes
	_human_striking = phase == Phase.AIMING
	state.cue_free = false
	_aim_top = false
	var hands: bool = _human_striking
	phase = Phase.STRIKING
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_hud.set_react(-1.0)
	_hud.set_message("")
	if _human_striking:
		_hud.power_scene.hurry()
	_table.hide_guide()
	var cue_pos: Vector2 = state.ball(0).pos
	var duration: float = lerpf(0.22, 0.1, power)
	var t: float = 0.0
	while t < 1.0:
		t = minf(t + get_process_delta_time() / duration, 1.0)
		var pw: float = power * (1.0 - t * t)
		_update_cue(cue_pos, angle, pw, true, hands)
		_hud.set_power(pw)
		await _next_frame()
		if phase != Phase.STRIKING:
			return
	_events.clear()
	_sounded_events = 0
	_sliced.clear()
	# As cartas podem mudar a tacada (taco invertido) e a física (gelo, caçapas...)
	var shot: Dictionary = _net_shot
	if _mode == "online":
		_params = _net_params
	else:
		_params = CardSystem.shot_params(state)
		shot = CardSystem.resolve_intent(state, angle, power, _spin, _elevation if _human_striking else 0.0)
	PhysicsStep.strike(state.balls, shot["angle"], shot["power"], shot["spin"], float(shot["elevation"]))
	_elevation = 0.0
	_elev_slider.value = 0.0
	state.shot_running = true
	_fx.chalk_puff(TableView.to_world(cue_pos), power)
	_audio.play("cue", 0.35 + power * 0.65)
	_shake = maxf(_shake, 0.001 + power * power * 0.006)
	phase = Phase.ROLLING
	_refresh_hand() # agora só valem as cartas contra o inimigo
	_update_help()
	_follow_through(cue_pos, angle, power, hands)
	_hud.set_one_eye(false)
	if _human_striking:
		# Fica um instante atrás do taco vendo a branca sair, depois sobe
		get_tree().create_timer(0.5, false).timeout.connect(func() -> void:
			if phase == Phase.ROLLING and _picking < 0:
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
		_update_cue(cue_pos, angle, maxf(reach * ease(t, 0.5), limit), true, hands)
		await _next_frame()
		if phase != Phase.ROLLING:
			return
	await get_tree().create_timer(0.3, false).timeout
	if phase == Phase.ROLLING:
		# Primeiro o personagem levanta e pega o próprio taco; só então o taco da mesa some
		var ch: ChibiCharacter = _shooter()
		if ch != null:
			ch.pose = "idle"
			_step_back(ch)
		await get_tree().create_timer(0.1, false).timeout
		if phase == Phase.ROLLING:
			_update_cue(Vector2.ZERO, 0.0, 0.0, false)
			_table.cue_elevation = 0.0


func _physics_process(_delta: float) -> void:
	if phase != Phase.ROLLING:
		return
	# Resultado já esperando: rola mais rápido para alcançar os outros, sem pular a jogada
	var steps: int = CATCH_UP_SPEED if _mode == "online" and _inbox_wait > CATCH_UP_AFTER else 1
	var moving: bool = true
	# Bola no ar esperando a espada: a mesa anda em câmera lenta, e a tacada só acaba depois que ela cai
	if steps == 1 and _table.is_slicing():
		_slow = (_slow + 1) % SLICE_SLOW
		steps = 1 if _slow == 0 else 0
	while moving and steps > 0:
		moving = PhysicsStep.tick(state.balls, _events, _params)
		steps -= 1
	_start_slices()
	_table.sync_balls(state.balls, C.TICK_DT)
	_fx.update_trails(state.balls)
	_play_event_sounds()
	if not moving and not _table.is_slicing():
		_finish_shot()


## Corte do Samurai: a bola cortada neste tick já caiu na física, mas na tela sobe e espera a espada. Vem antes de
## `sync_balls`, que a poria na caçapa.
func _start_slices() -> void:
	for i: int in range(_sounded_events, _events.size()):
		var e: Dictionary = _events[i]
		if e["type"] != "slash":
			continue
		var id: int = int(e["ball"])
		var from := Vector2(float(e["x"]), float(e["y"]))
		var pocket: int = int(e["pocket"])
		var top: Vector3 = TableView.to_world(from) + Vector3.UP * TableView.SLICE_HEIGHT
		_sliced.append(id)
		var goal: Vector3 = TableView.to_world(SimTable.pockets()[pocket])
		_fx.katana(top, goal, TableView.SLICE_UP + TableView.SLICE_HANG)
		_table.slice(id, from, pocket, func() -> void:
			_audio.play("slash", 1.0)
			_shake = maxf(_shake, 0.01)
			_fx.slash(top, goal), func() -> void:
			_sliced.erase(id)
			_audio.play("pocket", 0.9)
			_shake = maxf(_shake, 0.0025)
			_play_event_fx({"type": "pocket", "ball": id, "pocket": pocket}))


## Toca os sons das colisões novas deste tick (no máximo alguns por vez).
func _play_event_sounds() -> void:
	var played: int = 0
	while _sounded_events < _events.size():
		var e: Dictionary = _events[_sounded_events]
		_sounded_events += 1
		if e["type"] == "pocket" and int(e["ball"]) in _sliced:
			continue # ainda está no ar: o som e o confete esperam ela cair
		_play_event_fx(e)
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
			"land":
				# Branca caindo no pano depois do pulo
				_audio.play("cushion", float(e.get("speed", 1.0)) / 2.0)
				played += 1
			"explosion":
				_audio.play("boom", 0.9)
				_shake = maxf(_shake, 0.012)
				played += 1
			"meteor":
				_audio.play("meteor", 1.0, 0.0)
				_shake = maxf(_shake, 0.03)
				played += 1
			"tilt":
				_audio.play("cushion", 1.0)
				_audio.play("boom", 0.5)
				_shake = maxf(_shake, 0.015)
				played += 1
			"freeze":
				_audio.play("freeze", 0.9)
				played += 1


## Efeitos visuais de cada evento da física (faísca, confete).
func _play_event_fx(e: Dictionary) -> void:
	match String(e["type"]):
		"collision":
			var s: float = float(e.get("speed", 0.0))
			if s > 0.5:
				var a: Vector2 = state.ball(int(e["a"])).pos
				var b: Vector2 = state.ball(int(e["b"])).pos
				_fx.spark(TableView.to_world((a + b) * 0.5), s)
		"cushion":
			var s2: float = float(e.get("speed", 0.0))
			if s2 > 1.6:
				_fx.spark(TableView.to_world(state.ball(int(e["ball"])).pos), s2 * 0.5)
		"pocket":
			var id: int = int(e["ball"])
			_fx.pocket_burst(TableView.to_world(SimTable.pockets()[int(e["pocket"])], TableView.FRAME_H), TableView.ball_color(id))
			_table.spend_special(id)
		"meteor":
			var hit: Vector3 = TableView.to_world(Vector2(float(e["x"]), float(e["y"])))
			_table.drop_meteor(hit, _fx.meteor.bind(hit))
		"twin": # Tacada Dupla: a segunda bola vai junto
			_fx.swirl(TableView.to_world(Vector2(float(e["x"]), float(e["y"]))))
		"tilt":
			_table.spend_special(int(e["ball"]))
			_table.tip(SimTable.side_dir(int(e["side"])))
			_fx.tip(TableView.to_world(Vector2(float(e["x"]), float(e["y"]))))
		"level":
			_table.tip(Vector2.ZERO)
		"freeze":
			_table.spend_special(int(e["ball"]))
			_fx.freeze(TableView.to_world(Vector2(float(e["x"]), float(e["y"]))))
		"explosion":
			_table.spend_special(int(e.get("ball", -1)))
			_fx.explosion(TableView.to_world(Vector2(float(e["x"]), float(e["y"]))))


func _finish_shot() -> void:
	if _mode == "online":
		phase = Phase.REACTING # o resultado vem do servidor
		return
	var shooter: int = state.turn_index
	var shooter_side: int = state.current_side()
	var result: Dictionary = Rules.resolve_shot(state, _events)
	var reacted: bool = _show_result(shooter, shooter_side, result)
	if result["game_over"]:
		return
	if not reacted and not _is_choosing():
		_begin_turn()
		return
	_refresh_hand()
	# Dá um tempinho para ver a reação antes da próxima vez
	phase = Phase.REACTING
	if reacted:
		await get_tree().create_timer(1.1, false).timeout
	while _is_choosing() and phase == Phase.REACTING:
		await _next_frame()
	if phase == Phase.REACTING:
		_begin_turn()


## Mostra o resultado da tacada (ou o fim da partida). Devolve true se os personagens reagiram.
func _show_result(shooter: int, shooter_side: int, result: Dictionary) -> bool:
	var reacted: bool = _react_to_shot(shooter, shooter_side, result)
	if shooter == _viewer() and _counts_for_me():
		profile.stats.add_shot(result, result.get("golden", "") in ["hit", "miss", "saved"] or (result["game_over"] and _ended_in_golden()))
	if result.get("cursed", false):
		_rising = true # a Maldição devolve as bolas: elas saem do pano, como na Volta dos Mortos
		_audio.play("meteor", 0.5)
		_show_table_changes()
	_table.sync_balls(state.balls)
	_table.set_specials(state.specials, state.ownerless)
	_table.tip(Vector2.ZERO) # se a tacada acabou com a mesa ainda tombada
	_hud.set_scores(_score(0), _score(1))
	_hud.golden_vote.close()
	if result["game_over"]:
		phase = Phase.GAME_OVER
		_placing = false
		_hud.placer.close()
		_on_pocket_picked(-1)
		_update_cue(Vector2.ZERO, 0.0, 0.0, false)
		var winner_side: int = int(result["winner_side"])
		var winner: String = _side_label(winner_side)
		var won: bool = _mode != "local_2p" and not _is_spectator() and winner_side == int(state.players[_viewer()]["side"])
		_audio.play("win" if (won or _mode == "local_2p" or _is_spectator()) else "lose", 1.0, 0.0)
		var reward: String = _give_rewards(won)
		_check_awards()
		_hud.set_message("")
		_hud.set_hand_visible(false)
		_hud.show_game_over("%s\n%s venceu!\nPlacar: %d a %d\n%s" % [result["message"], winner, _score(0), _score(1), reward], not _mode in ["run", "story"])
		if _cup != null:
			_hud.offer_cup()
		_update_help()
		return reacted
	if result["foul"]:
		_audio.play("foul", 0.7, 0.0)
	var message: String = result["message"]
	var drawn: int = int(result.get("cards_drawn", 0))
	var chalk: int = int(result.get("chalk_gained", 0)) # no lugar das cartas que não couberam na mão
	var hit_chalk: int = int(state.pace.get("chalk_per_hit", 0)) if CardSystem.enabled(state) and int(result["own_pocketed"]) > 0 and not result["foul"] else 0
	if drawn > 0 or chalk > 0:
		_audio.play("card_draw", 0.8)
		if not (result["pocketed"] as Array).is_empty():
			var hole: Vector2 = _camera.unproject_position(TableView.to_world(state.ball(int(result["pocketed"][0])).pos))
			_hud.flights.gain(drawn, hole, _player_spot(shooter))
			_hud.flights.chalk(chalk + hit_chalk, hole, _player_spot(shooter), drawn * CardFlights.STAGGER)
		if _is_local(shooter):
			var who: String = String(state.players[shooter]["name"]) if _mode == "local_2p" else "Você"
			var fresh: Array[String] = CardSystem.hand(state, shooter)
			_hud.announce_cards("%s ganhou" % who, fresh.slice(fresh.size() - drawn), chalk)
	elif int(result["own_pocketed"]) > 0 and not result["foul"] and CardSystem.enabled(state) and _is_local(shooter):
		message += "  Giz no máximo: use uma carta"
	if result.get("rewind", false):
		message = "Segunda Chance! Tente de novo."
	elif int(result.get("gold", 0)) > 0:
		message += "  Bola Dourada!" if chalk > 0 else "  Bola Dourada: +%d cartas!" % int(result["gold"]) # com a mão cheia, o aviso das cartas diz quanto giz veio
	if result.get("frozen", false):
		message = (message + "  Mesa congelada!").strip_edges()
	if result.get("tipped", false):
		message = (message + "  A mesa tombou!").strip_edges()
	_hud.set_message(message)
	return reacted


## Personagens reagem ao resultado da tacada. Devolve true se alguém reagiu.
func _react_to_shot(shooter: int, shooter_side: int, result: Dictionary) -> bool:
	if shooter >= _characters.size():
		return false
	if result["game_over"]:
		var winner_side: int = int(result["winner_side"])
		for i: int in _characters.size():
			var won: bool = int(state.players[i]["side"]) == winner_side
			_characters[i].pose = "idle"
			if won:
				_characters[i].idle_anim = "Dance"
				_characters[i].react("Jump")
			else:
				_characters[i].idle_anim = "Idle_FoldArms"
				_characters[i].react(["Idle_No", "Hit_Knockback"].pick_random())
		return true
	var me: ChibiCharacter = _characters[shooter]
	if result.get("golden", "") in ["hit", "miss", "saved"]:
		me.react("Idle_No" if result["golden"] == "miss" else "Jump")
		return true
	if result["foul"]:
		me.react(["Idle_No", "Hit_Chest"].pick_random())
		for i: int in _characters.size():
			if int(state.players[i]["side"]) != shooter_side and randf() < 0.7:
				_characters[i].react("Yes")
		return true
	if not (result["pocketed"] as Array).is_empty() and result["continue_turn"]:
		me.react(["Yes", "Jump"].pick_random())
		for i: int in _characters.size():
			if i != shooter and int(state.players[i]["side"]) == shooter_side:
				_characters[i].react("Yes")
		return true
	return false


## Recompensa de progressão (moedas e XP) no fim da partida.
func _give_rewards(won: bool) -> String:
	if _mode == "local_2p" or _is_spectator():
		return ""
	if _mode == "online":
		if _rewarded_game == _net_game:
			return "" # voltou depois do fim: esta já foi paga
		_rewarded_game = _net_game
	profile.stats.end_match(_stats_mode(), won, _ended_in_golden()) # quem dá o prêmio salva logo abaixo
	if _mode == "run":
		var act: int = _run.act()
		var gain: Dictionary = _run.report_result(won)
		_run.save()
		if won:
			return "+%d fichas  •  %s" % [gain["chips"], _reward_text(20 + act * 10, 40 + act * 10)] + ("" if _run.is_over() else "\nAgora escolha sua carta nova!")
		return "Você perdeu 1 vida (restam %d)\n%s" % [_run.lives, _reward_text(5, 15)] + "\nVença para ganhar uma carta"
	if _mode == "story":
		_story_won = won
		if not won:
			return _reward_text(5, 15) + "\nTente de novo quando quiser, com este deck ou com outro"
		var had: int = profile.new_items().size()
		var step: int = profile.story_step
		var fame: int = Reputation.worth(_story_fight, _story_fight == step)
		if _story_fight != step:
			profile.stats.add("story_replays")
		var power: String = profile.win_story(_story_fight)
		var text: String = _reward_text(50, 60, "  •  +%d de reputação" % fame) + ("" if power == "" else "\nPoder novo: %s!" % CardLibrary.get_card(power).title)
		if profile.story_step > step:
			text += "\nCartas novas para o seu deck: %d!" % Story.cards_of(_story_fight).size()
		return text + ("" if profile.new_items().size() <= had else "\nItens de %s liberados na loja!" % Story.title_of(_story_fight))
	return _reward_text(50 if won else 10, 60 if won else 25)


func _reward_text(coins: int, xp: int, more: String = "") -> String:
	var news: PackedStringArray = profile.add_rewards(coins, xp)
	profile.save()
	var text := "+%d moedas  •  +%d XP" % [coins, xp] + more
	for line: String in news:
		text += "\n" + line
	return text


## Reputação e conquistas: entrega o que a pessoa acabou de cumprir e avisa.
func _check_awards() -> void:
	var fresh: Array[Dictionary] = Titles.collect(profile)
	if fresh.is_empty():
		return
	profile.save()
	_hud.refresh_profile()
	_hud.awards.tell(fresh)


# --- estatísticas do perfil (PlayerStats) -------------------------------------------------
# Só contam as partidas em que a pessoa joga. Tudo sai do que esta tela já recebe: nada a mais vai para a rede.

func _counts_for_me() -> bool:
	return _mode not in ["", "local_2p"] and not _is_spectator()


## Em que gaveta esta partida entra. Sala online só com bots conta como contra bots.
func _stats_mode() -> String:
	if _mode == "story":
		return "story"
	if _mode != "online":
		return "bots"
	if _online.solo:
		return "cup"
	for i: int in state.players.size():
		if i != _me and not bool(state.players[i]["is_bot"]):
			return "online"
	return "bots"


## A partida acabou na disputa da tacada de ouro (e não na votação)?
func _ended_in_golden() -> bool:
	return state.golden.get("stage", "") == "shoot"


func _count_play(p: Dictionary) -> void:
	if _counts_for_me():
		profile.stats.add_play(p, _viewer())


## Sair no meio é perder, como a pergunta avisa.
func _count_giving_up() -> void:
	if _counts_for_me() and phase not in [Phase.MENU, Phase.GAME_OVER]:
		profile.stats.end_match(_stats_mode(), false)
		profile.save()
		_check_awards()


# --- online ------------------------------------------------------------------------------
# O MatchServer (no aparelho de quem criou a sala) manda "start", "turn", "aim", "card",
# "shot" e "result". A tela anima a tacada com a mesma física e, no "result", fica
# exatamente como ele disse. O que chega cedo demais espera em `_inbox`.

func _setup_online() -> void:
	_online = OnlineSession.new()
	add_child(_online)
	_online.message.connect(_on_online_message)
	_online.trouble.connect(func(lost: bool) -> void:
		if not lost or _mode != "online": # na partida, o carregando já avisa
			_hud.toast("A internet caiu. Tentando voltar..." if lost else "Conectado de novo!", "bad" if lost else "good"))
	_online.ended.connect(_on_online_ended)
	var screen: OnlineScreen = _hud.online_screen
	screen.create_requested.connect(_open_online.bind(""))
	screen.join_requested.connect(_open_online)
	screen.leave_requested.connect(func() -> void:
		_online.leave()
		screen.open())
	screen.start_requested.connect(func() -> void:
		if not _online.server.cards_on or _hud.deck_ready(true):
			_online.server.start())
	_hud.customize_closed.connect(func() -> void: _online.update_profile(profile))
	screen.size_requested.connect(_on_room_size)
	_hud.cup_view.leave_requested.connect(_on_cup_leave)
	_hud.cup_view.room_requested.connect(func() -> void: _online.send({"type": "rematch"}))
	_hud.cup_requested.connect(_open_cup)
	_hud.table_requested.connect(func() -> void: _online.send({"type": "watch"}))
	screen.swap_requested.connect(func(a: int, b: int) -> void: _online.server.swap_slots(a, b))
	screen.options_changed.connect(func(map: String, cards: bool, difficulty: int, balls: int) -> void:
		_online.server.set_options(map, cards, difficulty, balls))
	_setup_update()
	# Acabou de atualizar com uma sala aberta: volta para ela
	var room: Dictionary = UpdateCheck.room_to_resume()
	if not room.is_empty() and NetConfig.server_url() != "":
		_hud.online_screen.asked_name = true
		_hud.cup_view.solo = false
		_online.resume(profile, room)
		_hud.online_screen.show_waiting("Voltando para a sala %s..." % NetProtocol.text(room, "code"))
		return
	# Abriu o jogo por um link de convite: entra direto
	var code: String = NetConfig.invited_code()
	if code != "" and NetConfig.server_url() != "":
		_open_online(code)


## Trocou o modo da sala: 1x1, 2x2 ou torneio de 4 ou 8.
func _on_room_size(n: int, cup: bool) -> void:
	var server: MatchServer = _online.server
	if cup and not server.cup_on and server.balls == 7:
		server.balls = 5 # torneio com partida completa demora: começa na média, e dá para mudar
	if not server.set_size(n, cup):
		_hud.toast("Tem gente demais na sala para isso", "bad")
		server.sync_all()


# --- torneio -------------------------------------------------------------------------------
# O CupServer manda "cup" a cada mudança da chave. Antes de cada fase e no fim ela aparece
# sozinha; durante as partidas, quem assiste abre pelo botão.

func _on_cup_message(d: Dictionary) -> void:
	var cup: Cup = Cup.unpack(NetProtocol.dict(d, "cup"))
	if cup == null:
		return
	if _cup == null:
		_cup_paid = false
	_cup = cup
	_cup_info = d
	_hud.set_watching(_is_spectator(), NetProtocol.integer(d, "tables") > 1)
	if NetProtocol.text(d, "phase") == "play":
		_hud.cup_view.update_cup(cup, d)
	elif _mode == "online":
		_inbox.append(d) # espera a última bola parar
	else:
		_open_cup()


func _open_cup() -> void:
	if _cup == null:
		return
	_hud.online_screen.close()
	if NetProtocol.text(_cup_info, "phase") != "play":
		_hud.hide_game_over()
	_hud.cup_view.show_cup(_cup, _cup_info)
	if _cup.champion() < 0 or _cup_paid:
		return
	_cup_paid = true
	_audio.play("win", 1.0, 0.0)
	if _cup.champion() == NetProtocol.integer(_cup_info, "you", -1):
		profile.stats.add("cups")
		_hud.toast("Prêmio do %s: " % _hud.cup_view.word() + _reward_text(100, 100).replace("\n", "  "), "good")
		_check_awards()


func _on_cup_leave() -> void:
	if _online.solo and NetProtocol.text(_cup_info, "phase") == "done":
		_leave_online() # já acabou: não há o que perder
		return
	_hud.confirm("Quer sair do %s?" % _hud.cup_view.word(), "Sair", _give_up_online)


func _close_cup() -> void:
	_cup = null
	_cup_info = {}
	_hud.cup_view.visible = false
	_hud.set_watching(false, false)


# --- versão nova ---------------------------------------------------------------------------

func _setup_update() -> void:
	_updates = UpdateCheck.new()
	add_child(_updates)
	var notice: UpdateNotice = _hud.update_notice
	_updates.found.connect(notice.set_version)
	_updates.failed.connect(notice.show_error)
	_updates.ready_to_restart.connect(func() -> void: _update_ready = true)
	_updates.installer_opened.connect(notice.show_installer)
	notice.update_requested.connect(func() -> void:
		if OS.has_feature("web") or OS.has_feature("android"):
			notice.set_busy(true)
		else:
			notice.later() # o endereço de baixar abre fora do jogo
		_updates.update())


## O aviso só aparece no menu e na sala. Se a partida começar enquanto baixa, a troca espera.
func _watch_update(delta: float) -> void:
	var here: bool = phase == Phase.MENU and _hud.on_menu() and _cup == null
	if here and not _updates.watching:
		_updates.check_now()
	_updates.watching = here
	var room: Dictionary = _online.ticket()
	_hud.update_notice.refresh(here, not room.is_empty() and _updates.keeps_room(), _updates.progress(), delta)
	if here and _update_ready:
		_update_ready = false
		profile.save()
		_updates.restart(room)


func _open_online(code: String) -> void:
	if code == "" and _online.limit_text() != "": # salas abertas ainda aceitam gente
		_hud.online_screen.open(_online.limit_text()) # nem tenta: ainda não voltou
		return
	_rewarded_game = -1
	_hud.cup_view.solo = false
	_online.open(profile, code)
	_hud.online_screen.show_waiting("Criando a sala..." if code == "" else "Entrando na sala %s..." % code)


func _give_up_online() -> void:
	_count_giving_up()
	_leave_online()


func _leave_online() -> void:
	_online.leave()
	_end_online()
	_back_to_menu()


func _end_online() -> void:
	_close_cup()
	_mode = ""
	_inbox.clear()
	_shot_wait = -1.0


func _on_online_ended(text: String) -> void:
	if _mode != "online":
		_close_cup()
		_hud.online_screen.open(text)
		return
	# O fim da partida pode ter chegado junto: mostra antes de sair
	for d: Dictionary in _inbox:
		if d["type"] == "result" and d["result"]["game_over"]:
			_inbox.clear()
			_apply_result(d)
			break
	if phase == Phase.GAME_OVER and _cup == null:
		_hud.toast(text)
		return
	_end_online()
	_back_to_menu()
	_hud.online_screen.open(text)


func _ask_rematch() -> void:
	if _cup != null:
		_open_cup()
		return
	if _online.is_active():
		_hud.toast("Pedido de revanche enviado!", "good")
		_online.send({"type": "rematch"})
	else:
		_leave_online()
		_hud.toast("A sala acabou", "bad")


func _on_online_message(d: Dictionary) -> void:
	match NetProtocol.text(d, "type"):
		"cup":
			_on_cup_message(d)
		"room":
			if _online.solo: # o campeonato acabou: volta para a tela de montar outro
				_leave_online()
				_hud.open_room("cup")
				return
			_close_cup()
			if _mode == "online":
				_end_online()
				_back_to_menu()
			_hud.online_screen.show_room(d, _online.room_code())
		"note":
			_hud.toast(NetProtocol.text(d, "text", 120))
		"start":
			_on_online_start(d)
		_:
			if _mode == "online":
				_inbox.append(d)


## Partida nova, ou esta mesma de novo porque voltei. Uma tacada nunca é cortada no meio.
func _on_online_start(d: Dictionary) -> void:
	var same: bool = _mode == "online" and int(d["game"]) == _net_game and phase != Phase.GAME_OVER
	var rolling: bool = d.get("rolling", false)
	if same and rolling and _shown_shot == int(d["state"]["shots"]):
		return # é a tacada que já está nesta tela
	_inbox.clear()
	if same and phase in [Phase.STRIKING, Phase.ROLLING]:
		_inbox.append(d) # espera a bola parar
	else:
		_start_online(d)


func _start_online(d: Dictionary) -> void:
	var shown_time: float = _match_time
	if int(d["game"]) != _net_game or _mode != "online":
		shown_time = 0.0
		_shown_shot = -1
		profile.stats.begin_match()
	_replaying = d.get("rolling", false)
	_table_wait = 0.0
	_mode = "online"
	_run = null
	_me = int(d["you"])
	_net_game = int(d["game"])
	_shot_wait = -1.0
	_inbox_wait = 0.0
	_human_striking = false
	var players: Array[Dictionary] = []
	_player_looks.clear()
	for i: int in (d["players"] as Array).size():
		var p: Dictionary = d["players"][i]
		players.append({"name": p["name"], "side": i % 2, "is_bot": int(p["seat"]) == 0, "difficulty": 0})
		_player_looks.append(CharacterKit.look_for(int(p["character"]), p.get("outfit", {})))
	if _picking >= 0:
		_on_pocket_picked(-1)
	state = MatchState.create(players, clampi(NetProtocol.integer(d, "balls", 7), 1, 7))
	NetProtocol.apply_state(state, d["state"])
	_online_table = _shared_table(d["players"])
	_set_map(MapCatalog.get_map(d["map"])["id"])
	_hud.set_rematch_mode("online")
	_set_up_table(Phase.REACTING)
	_match_time = maxf(NetProtocol.num(d, "clock"), shown_time) # esta mesma partida de novo: o relógio não volta
	_hud.set_hand_visible(not _is_spectator())
	_hud.set_watching(_is_spectator(), NetProtocol.integer(_cup_info, "tables") > 1)
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_hud.set_spin_visible(false)
	_update_cue(Vector2.ZERO, 0.0, 0.0, false)
	_cam_speed = 4.0
	_apply_watch_camera()
	_refresh_hud()


func _update_online(delta: float) -> void:
	_read_inbox(delta)
	if _mode != "online":
		return
	_table_wait = _table_wait + minf(delta, 0.25) if phase == Phase.REACTING and _inbox.is_empty() else 0.0
	_hud.sync_overlay.set_text(_sync_text())
	if phase == Phase.BOT_THINKING:
		_glide_cue_ball(delta)
		_follow_remote_aim(delta)
	if _shot_wait >= 0.0:
		_shot_wait += delta
		if _shot_wait > SHOT_ECHO_LIMIT:
			_shot_wait = SHOT_WAIT_NOTICE
			_online.check_connection()
	elif phase == Phase.AIMING:
		_aim_wait -= delta
		if _aim_wait <= 0.0 and _placing:
			if _place_dirty:
				_place_dirty = false
				_aim_wait = AIM_SEND_EVERY
				_send_cue_place({"type": "place"})
		elif _aim_wait <= 0.0:
			var now: Dictionary = NetProtocol.pack_shot(_aim.angle, _aim.power, _spin, _elevation)
			if _aim_changed(now):
				_aim_sent = now.duplicate()
				_aim_wait = AIM_SEND_EVERY
				now["type"] = "aim"
				_online.send(now)


## O que o carregando diz ("" = esta tela está em dia).
func _sync_text() -> String:
	if phase == Phase.GAME_OVER:
		return ""
	if _online.problem() != "":
		return _online.problem()
	if _shot_wait > SHOT_WAIT_NOTICE:
		return "Enviando a tacada..."
	return "Esperando a partida..." if _table_wait > TABLE_WAIT_NOTICE else ""


func _send_cue_place(message: Dictionary) -> void:
	var p: Vector2 = state.ball(0).pos
	message["cx"] = p.x
	message["cy"] = p.y
	_online.send(message)


func _aim_changed(now: Dictionary) -> bool:
	for k: String in now:
		if absf(float(now[k]) - float(_aim_sent.get(k, INF))) > AIM_MIN_CHANGE:
			return true
	return false


func _read_inbox(delta: float) -> void:
	while not _inbox.is_empty():
		var d: Dictionary = _inbox[0]
		var type: String = d["type"]
		if type in ["result", "turn", "shot", "start", "golden", "cup"] and phase in [Phase.STRIKING, Phase.ROLLING]:
			# A bola ainda está rolando nesta tela. Se demorar demais, pula para o resultado
			_inbox_wait += delta
			if _inbox_wait < 12.0:
				return
			phase = Phase.REACTING
		_inbox_wait = 0.0
		_inbox.pop_front()
		match type:
			"start":
				_start_online(d)
			"cup":
				_open_cup()
			"turn":
				_apply_turn(d)
			"aim":
				_apply_aim(d)
			"place":
				_apply_place(d)
			"card":
				_apply_card(d)
			"sold":
				if CardLibrary.get_card(NetProtocol.text(d, "id")) != null:
					_tell_sold(NetProtocol.text(d, "id"), NetProtocol.integer(d, "chalk"))
			"stole":
				var by: int = NetProtocol.integer(d, "player")
				var from: int = NetProtocol.integer(d, "from")
				if CardLibrary.get_card(NetProtocol.text(d, "id")) != null and mini(by, from) >= 0 and maxi(by, from) < state.players.size():
					_tell_stolen(by, from, NetProtocol.text(d, "id"))
			"shot":
				_apply_shot(d)
			"golden":
				_apply_golden(d)
			"result":
				_apply_result(d)


func _apply_turn(d: Dictionary) -> void:
	if _picking >= 0:
		_on_pocket_picked(-1)
	_shot_wait = -1.0
	_aim_sent = {}
	NetProtocol.apply_state(state, d["state"])
	var n: int = state.players.size()
	_hold_plays(CardSystem.seen_plays(state, NetProtocol.read_plays(d, "played", n), _viewer()), NetProtocol.read_plays(d, "attacks", n))
	_show_table_changes()
	_show_turn(NetProtocol.read_plays(d, "played", n), NetProtocol.read_plays(d, "attacks", n))


## Outra pessoa (ou um bot) vai tacar: o personagem vai até a bola e segue a mira dela.
func _watch_player(angle: float) -> void:
	_remote_aim = {"angle": angle, "power": 0.0, "spin": Vector2.ZERO, "elevation": 0.0}
	_remote_power = 0.0
	_hud.set_power(0.0)
	_place_characters(angle, true)
	_update_cue(state.ball(0).pos, angle, 0.0, not _placing)


## Outra pessoa está colocando a branca depois da falta.
func _apply_place(d: Dictionary) -> void:
	if phase != Phase.BOT_THINKING:
		return
	if not _placing:
		_placing = true # voltou para mudar de lugar
		_update_cue(Vector2.ZERO, 0.0, 0.0, false)
		_refresh_hud()
	var p: Vector2 = NetProtocol.read_cue(d)
	if p.is_finite():
		_place_to = p
		_place_speed = maxf(state.ball(0).pos.distance_to(p) / (AIM_SEND_EVERY * 1.15), 0.05)


func _put_cue_ball(d: Dictionary) -> void:
	var p: Vector2 = NetProtocol.read_cue(d)
	_place_to = Vector2.INF
	if p.is_finite():
		state.ball(0).pos = p
		_table.sync_balls(state.balls)


## Quem assiste recebe o lugar da branca poucas vezes por segundo: ela desliza de um ao outro.
func _glide_cue_ball(delta: float) -> void:
	if not _place_to.is_finite():
		return
	var b: SimBall = state.ball(0)
	b.pos = b.pos.move_toward(_place_to, _place_speed * delta)
	_table.sync_balls(state.balls)
	if b.pos == _place_to:
		_place_to = Vector2.INF


## Chegou a mira ou a tacada: a branca já está no lugar.
func _end_placing(angle: float) -> void:
	if not _placing:
		return
	_placing = false
	if _place_to.is_finite():
		state.ball(0).pos = _place_to
		_place_to = Vector2.INF
		_table.sync_balls(state.balls)
	_hud.placer.close()
	_refresh_hud()
	_aim.angle = angle
	_place_characters(angle, true)


func _apply_aim(d: Dictionary) -> void:
	if phase == Phase.AIMING and d.get("bot", false):
		# Demorou demais ou caiu na sua vez: um bot taca por você
		_hud.toast("Tempo esgotado: um bot vai tacar por você")
		_shot_wait = -1.0
		if _picking >= 0:
			_on_pocket_picked(-1)
		phase = Phase.BOT_THINKING
		_aim.enabled = false
		_aim_top = false
		_hud.set_power_interactive(false)
		_hud.set_spin_visible(false)
		_table.hide_guide()
		_cam_speed = 4.0
		_apply_watch_camera()
		_update_help()
	if phase == Phase.BOT_THINKING:
		_remote_aim = NetProtocol.read_shot(d)
		_end_placing(_remote_aim["angle"])


func _follow_remote_aim(delta: float) -> void:
	if _placing:
		return
	var k: float = 1.0 - exp(-delta * 7.0)
	_aim.angle = lerp_angle(_aim.angle, _remote_aim["angle"], k)
	_remote_power = lerpf(_remote_power, _remote_aim["power"], k)
	_table.cue_elevation = lerpf(_table.cue_elevation, _remote_aim["elevation"], k)
	_table.cue_spin = _remote_aim["spin"]
	_update_cue(state.ball(0).pos, _aim.angle, _remote_power, true)
	_hud.set_power(_remote_power)


func _apply_card(d: Dictionary) -> void:
	var play: Dictionary = NetProtocol.read_play(NetProtocol.dict(d, "play"), state.players.size())
	var card: CardData = CardLibrary.get_card(play.get("id", ""))
	# Só carta que mexe na mesa traz as bolas: as outras não podem atrapalhar uma tacada na tela
	var moves: bool = card != null and card.effect.changes_table() and phase not in [Phase.STRIKING, Phase.ROLLING]
	NetProtocol.apply_state(state, d["state"], moves)
	if card != null:
		_tell_play(play)
	if moves:
		_show_table_changes()
	if phase in [Phase.STRIKING, Phase.ROLLING, Phase.REACTING]:
		_refresh_hand() # a tacada que está rolando não muda mais
	elif phase != Phase.GAME_OVER:
		_refresh_table_info()


func _send_shot(angle: float, power: float) -> void:
	var d: Dictionary = NetProtocol.pack_shot(angle, power, _spin, _elevation)
	d["type"] = "shot"
	if state.cue_free:
		_send_cue_place(d)
	else:
		_online.send(d)
	_shot_wait = 0.0
	_aim.enabled = false
	_hud.set_power_interactive(false)
	_aim.power = power # o taco fica puxado até a resposta chegar
	_on_power_changed(power)


func _apply_shot(d: Dictionary) -> void:
	_shot_wait = -1.0
	if _replaying:
		# Voltei no meio da tacada: vê a jogada desde o começo
		_replaying = false
		phase = Phase.BOT_THINKING
		_place_characters(float(d["a"]))
	if phase not in [Phase.AIMING, Phase.BOT_THINKING]:
		return # é a que acabei de ver
	_shown_shot = state.shot_count
	_put_cue_ball(d)
	_end_placing(float(d["a"]))
	_net_shot = NetProtocol.read_shot(d["real"])
	_net_params = CardSystem.shot_params(state)
	var shot: Dictionary = NetProtocol.read_shot(d)
	_aim.angle = shot["angle"]
	_table.cue_elevation = shot["elevation"]
	_shoot(shot["angle"], shot["power"])


## Quanto a física desta tela ficou longe do resultado oficial (aparece no console).
func _log_drift(shown: Dictionary) -> void:
	var worst: float = 0.0
	for b: SimBall in state.balls:
		if shown.has(b.id) and not b.pocketed:
			worst = maxf(worst, b.pos.distance_to(shown[b.id]))
	print("online: esta tela ficou a %.2f mm do resultado" % (worst * 1000.0))


func _apply_result(d: Dictionary) -> void:
	if phase == Phase.GAME_OVER:
		return
	_shot_wait = -1.0
	var shooter: int = int(d["shooter"])
	var shown: Dictionary = {}
	for b: SimBall in state.balls:
		if b.id != 0 and not b.pocketed:
			shown[b.id] = b.pos
	NetProtocol.apply_state(state, d["state"])
	_log_drift(shown)
	var result: Dictionary = NetProtocol.read_result(d["result"])
	if result["game_over"]:
		_aim.enabled = false
		_hud.set_power_interactive(false)
		_hud.set_spin_visible(false)
		_hud.set_one_eye(false)
	phase = Phase.REACTING
	_show_result(shooter, int(state.players[shooter]["side"]), result)
	if not result["game_over"]:
		_refresh_hand()
