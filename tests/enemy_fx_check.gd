extends SceneTree
## Ferramenta de desenvolvimento: o bot usa de verdade uma carta com efeito na mesa no começo da
## vez dele (CardSystem.bot_play, o mesmo caminho da partida) e a tela mostra o aviso, depois o
## efeito, e só então o bot taca. Salva uma tira de 16 quadros (um a cada 0,4 s) em
## user://inimigo_<carta>.png e conta no console quando cada coisa aconteceu.
##   Godot --path . --fixed-fps 30 --script res://tests/enemy_fx_check.gd [-- --2v2 | --online] [-- --only=stop_time]

const CARDS: Array[String] = ["stop_time", "crazy_deck", "living_dead", "swap_fate", "meteor", "black_hole",
	"cue_rain", "giant_pocket", "hellfire", "sticky_ball", "ghost_ball", "magnet"]
const EVERY: float = 0.4
const SHOTS: int = 16

var _main: Node
var _state: MatchState
var _hud: Hud
var _fx: Node3D
var _ok: int = 0
var _bad: Array[String] = []


func _initialize() -> void:
	_go()


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var only: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	var duo: bool = "--2v2" in OS.get_cmdline_user_args()
	var net: bool = "--online" in OS.get_cmdline_user_args()
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	root.scaling_3d_scale = 0.5
	await create_timer(0.5).timeout
	for card: String in CARDS:
		if only != "" and card != only:
			continue
		if net:
			await _online(card)
			await create_timer(1.0).timeout
			continue
		_main.call("_start_match", "2v2_bots" if duo else "vs_bot", 2)
		_state = _main.get("state")
		_hud = _main.get("_hud")
		_fx = _main.get("_fx")
		_state.is_break = false
		await create_timer(3.5).timeout
		await _bot_uses(card, 1)
	print("RESULTADO  %d certas, %d com problema %s" % [_ok, _bad.size(), _bad])
	quit()


## Deixa a mesa pronta para a carta valer a pena para o bot (bolas caídas para a Volta dos Mortos).
func _prepare(card: String, bot: int) -> void:
	var dropped: int = 0
	for b: SimBall in _state.balls:
		if b.id != 0 and b.id != 8 and dropped < 4 and b.id < 16:
			if card == "living_dead":
				b.pocketed = true
				dropped += 1
	_state.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	for slot: Dictionary in _state.card_slots:
		slot["hand"] = [] as Array[String]
		slot["chalk"] = 9
	var slot: Dictionary = _state.card_slots[bot]
	slot["hand"] = [card] as Array[String]
	slot["deck"] = [] as Array[String] # nada para comprar: a carta da mão é a que ele usa
	slot["discard"] = [] as Array[String]
	slot["played"] = false
	if slot.has("legends"):
		slot["legends"] = [] as Array[String]
	slot["charge"] = 0 # sem poder: só a carta
	_state.players[bot]["difficulty"] = 2
	var table: TableView = _main.get("_table")
	table.sync_balls(_state.balls)


func _bot_uses(card: String, bot: int) -> void:
	_prepare(card, bot)
	# Carta de atrapalhar: o bot usa no começo da sua vez (bots_react); as outras, na vez dele
	var react: bool = CardLibrary.get_card(card).effect.can_react()
	_state.turn_index = 0 if react else bot
	var before: int = _fx.get_child_count()
	var strip := Image.create(480 * 4, 270 * 4, false, Image.FORMAT_RGB8)
	_main.call("_begin_turn")
	print("  segurando: ", _main.get("_held_fx"), " mesa=", _main.get("_hold_table"), " jogadas: ", _state.last_play.get("id", ""))
	var played: Array = []
	if _state.last_play.get("id", "") == card:
		played.append(card)
	else:
		# Nesta mesa ele não quis: joga a carta do mesmo jeito que chega uma jogada no meio da vez
		var why: String = CardSystem.why_not(_state, bot, 0)
		if why == "" and CardSystem.play(_state, bot, 0, -1, 0) == card:
			_main.call("_after_play")
			played.append(card)
			print("  ", card, ": o bot não escolheu sozinho; jogada no meio da vez")
		else:
			print("  o bot não usou ", card, ": ", why)
	var t: float = 0.0
	var notice_end: float = -1.0
	var fx_at: float = -1.0
	var shot_at: float = -1.0
	var shot_i: int = 0
	var next_shot: float = 0.0
	var told: bool = false
	var saved: bool = false
	while t < SHOTS * EVERY + 6.0:
		await process_frame
		t += 1.0 / 30.0 # com --fixed-fps 30, cada quadro é 1/30 s do jogo
		var telling: bool = _hud.is_telling()
		if telling:
			told = true
		elif told and notice_end < 0.0:
			notice_end = t
		var held: bool = _main.call("_fx_pending")
		if fx_at < 0.0 and (_fx.get_child_count() > before or (not held and notice_end >= 0.0 and card in ["meteor", "black_hole", "cue_rain", "giant_pocket", "hellfire", "sticky_ball", "ghost_ball", "magnet"])):
			fx_at = t
		var phases: Dictionary = _main.get_script().get_script_constant_map()["Phase"]
		if shot_at < 0.0 and int(_main.get("phase")) in [int(phases["STRIKING"]), int(phases["ROLLING"])]:
			shot_at = t
		if fx_at >= 0.0 and not saved and t >= fx_at + 0.7:
			saved = true
			root.get_viewport().get_texture().get_image().save_png("user://inimigo_%s_perto.png" % card) # o meio do efeito, inteiro
		if shot_i < SHOTS and t >= next_shot:
			var img: Image = root.get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			strip.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i(shot_i % 4 * 480, shot_i / 4 * 270))
			shot_i += 1
			next_shot += EVERY
	strip.save_png("user://inimigo_%s.png" % card)
	var used: bool = not played.is_empty()
	var good: bool = used and notice_end >= 0.0 and fx_at >= notice_end - 0.05 and (shot_at < 0.0 or shot_at >= fx_at)
	print("%s  %s: usou=%s, aviso saiu em %.1f s, efeito em %.1f s, tacada em %.1f s" % [
		"OK  " if good else "ERRO", card, used, notice_end, fx_at, shot_at])
	if good:
		_ok += 1
	else:
		_bad.append(card)


func _used(card: String, bot: int) -> bool:
	return not (_state.card_slots[bot]["hand"] as Array).has(card)


## Online (o Campeonato do Solo roda o MatchServer de verdade, com as mensagens da sala): na sua
## vez você dá uma tacada fraquinha para o lado vazio, e o bot da sua mesa começa a vez dele com
## a carta. A tela recebe "turn" como no online e o servidor decide quando o bot taca.
func _online(card: String) -> void:
	var hud: Hud = _main.get("_hud")
	var online: OnlineSession = _main.get("_online")
	var profile: PlayerProfile = _main.get("profile")
	profile.cards_on = true
	hud.set("_places", 4)
	(hud.get("_match_balls") as Dictionary)["cup"] = 7
	hud.open_room("cup")
	(hud.get("_go") as Button).pressed.emit()
	var phases: Dictionary = _main.get_script().get_script_constant_map()["Phase"]
	var began: int = Time.get_ticks_msec()
	while int(_main.get("phase")) != int(phases["AIMING"]) and Time.get_ticks_msec() - began < 60000:
		await process_frame
	if int(_main.get("phase")) != int(phases["AIMING"]):
		print("ERRO  online: a sua vez não chegou")
		_bad.append("online " + card)
		return
	await create_timer(2.5).timeout
	var table: MatchServer = null
	for t: MatchServer in online.server.cup.get("_tables"):
		if t != null and t.slots.has(1):
			table = t
	var bot: int = table.slots.find(0)
	var slot: Dictionary = table.state.card_slots[bot]
	slot["hand"] = [card] as Array[String]
	slot["deck"] = [] as Array[String]
	slot["discard"] = [] as Array[String]
	slot["played"] = false
	slot["chalk"] = 9
	if slot.has("legends"):
		slot["legends"] = [] as Array[String]
	slot["charge"] = 0
	table.difficulty = 2
	_state = _main.get("state")
	_hud = hud
	_fx = _main.get("_fx")
	var before: int = _fx.get_child_count()
	_main.call("_send_shot", PI, 0.06) # para a tabela de trás, sem bater em nada: a vez passa
	var strip := Image.create(480 * 4, 270 * 4, false, Image.FORMAT_RGB8)
	var t: float = 0.0
	var turn_at: float = -1.0
	var notice_end: float = -1.0
	var fx_at: float = -1.0
	var shot_at: float = -1.0
	var shot_i: int = 0
	var next_shot: float = 0.0
	var told: bool = false
	var saved: bool = false
	var my_turn_over: bool = false
	while t < 22.0:
		await process_frame
		t += 1.0 / 30.0
		var ph: int = int(_main.get("phase"))
		if not my_turn_over and ph == int(phases["BOT_THINKING"]):
			my_turn_over = true
			turn_at = t
			before = _fx.get_child_count()
		if not my_turn_over:
			continue
		if hud.is_telling():
			told = true
		elif told and notice_end < 0.0:
			notice_end = t
		if fx_at < 0.0 and notice_end >= 0.0 and (_fx.get_child_count() > before or not bool(_main.call("_fx_pending"))):
			fx_at = t
		if shot_at < 0.0 and ph in [int(phases["STRIKING"]), int(phases["ROLLING"])]:
			shot_at = t
		if fx_at >= 0.0 and not saved and t >= fx_at + 0.7:
			saved = true
			root.get_viewport().get_texture().get_image().save_png("user://inimigo_online_%s_perto.png" % card)
		if shot_i < SHOTS and t >= next_shot:
			var img: Image = root.get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.resize(480, 270, Image.INTERPOLATE_BILINEAR)
			strip.blit_rect(img, Rect2i(0, 0, 480, 270), Vector2i(shot_i % 4 * 480, shot_i / 4 * 270))
			shot_i += 1
			next_shot = t + EVERY
		if shot_at >= 0.0 and shot_i >= SHOTS:
			break
	strip.save_png("user://inimigo_online_%s.png" % card)
	var used: bool = String(table.state.last_play.get("id", "")) == card or not (slot["hand"] as Array).has(card)
	var good: bool = used and notice_end >= 0.0 and fx_at >= notice_end - 0.05 and shot_at >= fx_at
	if not used:
		print("PULOU online %s: nesta mesa o bot não quis usar (a jogada forçada está no teste sem rede)" % card)
		online.leave()
		return
	var fx_end: float = fx_at + float((_main.get_script().get_script_constant_map()["CARD_FX_TIME"] as Dictionary).get(card, 0.0))
	good = good and shot_at >= fx_end - 0.1
	print("%s  online %s: usou=%s, vez do bot em %.1f s, aviso saiu em %.1f s, efeito em %.1f s, tacada em %.1f s (efeito acaba em %.1f s)" % [
		"OK  " if good else "ERRO", card, used, turn_at, notice_end, fx_at, shot_at, fx_end])
	if good:
		_ok += 1
	else:
		_bad.append("online " + card)
	online.leave()
