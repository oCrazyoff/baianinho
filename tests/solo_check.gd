extends SceneTree
## Ferramenta de desenvolvimento: as telas do Solo e um campeonato inteiro contra bots, sem
## servidor de salas. Prints em user://solo_*.png.
##   Godot --path . --resolution 1600x720 --script res://tests/solo_check.gd -- --places=4 --mode=cup
## `--mode=`: cup (padrão), vs_bot, 2v2_bots ou screens (só as telas). `--lose`: perde a primeira partida.

var _main: Node
var _hud: Hud
var _args: Dictionary = {}


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://solo_%s.png" % shot)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_hud = _main.get("_hud")
	var online: OnlineSession = _main.get("_online")
	var profile: PlayerProfile = _main.get("profile")
	profile.name = "Walysson"
	var mode: String = _args.get("mode", "cup")
	_hud.call("_open_modes")
	await _wait(0.4)
	await _save("menu")
	_hud.call("_open_solo")
	await _wait(0.4)
	await _save("solo")
	for m: String in ["vs_bot", "2v2_bots", "cup"]:
		_hud.open_room(m)
		await _wait(0.6)
		await _save("room_" + m)
	_hud.set("_places", 8)
	_hud.refresh_modes()
	await _wait(0.6)
	await _save("room_cup8")
	if mode == "screens":
		quit()
		return
	_hud.set("_places", int(_args.get("places", "4")))
	(_hud.get("_match_balls") as Dictionary)[mode] = 3
	_hud.open_room(mode)
	(_hud.get("_go") as Button).pressed.emit()
	await _wait(1.0)
	await _save("start_" + mode)
	var rng := RandomNumberGenerator.new()
	var last: String = ""
	var paused_once: bool = false
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 1000 * int(_args.get("limit_s", "300")):
		await process_frame
		var phase: int = _main.get("phase")
		var info: Dictionary = _main.get("_cup_info")
		var now: String = "%s chave=%s eu=%s jogo=%s fim=%s aviso=%s" % [info.get("phase", "-"), _hud.cup_view.visible, _main.get("_me"), _main.get("_net_game"), phase == 6, _hud.sync_overlay.visible]
		if now != last:
			last = now
			print("SOLO %d s: %s | envios %d" % [(Time.get_ticks_msec() - began) / 1000, now, (online.get("_client") as RoomClient).packets_sent])
			await _wait(1.2)
			await _save("%s_%d" % [mode, (Time.get_ticks_msec() - began) / 1000])
		if info.get("phase", "") == "done" and _hud.cup_view.visible:
			await _wait(1.5)
			await _save("champion")
			_hud.cup_view.room_requested.emit()
			await _wait(1.0)
			print("DEPOIS sala=%s online=%s modo='%s'" % [(_hud.get("_room") as Control).visible, online.is_active(), _main.get("_mode")])
			await _save("after")
			break
		if mode != "cup" and phase == 6:
			break
		if phase == 7 and _hud.golden_vote.get("_can_vote"):
			_hud.golden_vote.call("_vote", true)
		if phase != 1 or float(_main.get("_shot_wait")) >= 0.0:
			continue
		if not paused_once and mode == "cup": # a pausa para tudo, inclusive o relógio do servidor
			paused_once = true
			_hud.set_paused(true)
			var table: MatchServer = online.server.cup.get("_tables").filter(func(t: MatchServer) -> bool: return t != null)[0]
			var before: float = table.get("_time")
			await _wait(1.0)
			print("PAUSA parou=%s" % is_equal_approx(before, table.get("_time")))
			await _save("pause")
			_hud.set_paused(false)
			if _args.has("lose"):
				table._forfeit(1 - table.slots.find(1), "Teste")
				continue
			table.set("_time", MatchServer.TURN_TIME + 1.0)
			await _wait(0.3)
			print("SEM RELOGIO ainda minha vez=%s" % (table.step == MatchServer.Step.HUMAN))
		var state: MatchState = _main.get("state")
		await _wait(0.6)
		if int(_main.get("phase")) != 1:
			continue
		if _main.get("_placing"):
			_main.call("_finish_placing")
			await _wait(0.4)
		var s: Dictionary = BotPlayer.choose_shot(state.clone(), 2, rng)
		var aim: AimController = _main.get("_aim")
		aim.call("_set_angle", s["angle"])
		aim.set_external_power(s["power"])
		await _wait(0.2)
		aim.release_power()
		await _wait(0.3)
	print("BOLAS ", (_main.get("state") as MatchState).per_group if _main.get("state") != null else "-")
	quit()
