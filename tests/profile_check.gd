extends SceneTree
## Ferramenta de desenvolvimento: abre o perfil tocando no card do nome e confere a contagem numa partida
## de verdade contra bot e numa do campeonato (que passa pelo mesmo caminho do online, sem rede).
## Salva user://profile_*.png. Sem --headless. Não mexe no progresso salvo.
##   Godot --path . --script res://tests/profile_check.gd [-- --fotos]   (--fotos = só as telas)

var _main: Node
var _hud: Hud
var _profile: PlayerProfile
var _failed: int = 0


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	for i: int in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://profile_%s.png" % shot)
	print("salvo ", shot)


func _check(what: String, got: int, wanted: int) -> void:
	print("%s %s: %d" % ["OK  " if got == wanted else "ERRO", what, got])
	_failed += int(got != wanted)


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * c.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e)
		await process_frame


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.0)
	_hud = _main.get("_hud")
	_profile = _main.get("profile")
	_profile.stats = PlayerStats.unpack({})
	await _photos()
	_profile.stats = PlayerStats.unpack({})
	if not "--fotos" in OS.get_cmdline_user_args():
		await _bot_match()
		await _cup_match()
	print("%d erros" % _failed)
	quit(_failed)


func _photos() -> void:
	await _save("menu")
	await _click(_hud.get("_profile_button"))
	_check("o card abre o perfil", int(_hud.profile_screen.is_open()), 1)
	await _wait(0.5)
	await _save("vazio")
	_hud.profile_screen.close()
	_profile.name = "Walysson da Silva"
	_profile.level = 12
	_profile.xp = 430
	_profile.story_step = 7
	_profile.owned_items.assign(["apron", "cue_beto", "table_ze"])
	_profile.stats = PlayerStats.unpack({"since": "2026-12-24", "cards": {"long_aim": 61, "turbo": 48, "one_eye": 40}, "powers": {CardLibrary.FIRST_POWER: 37},
		"counts": {"matches": 142, "wins": 89, "best_streak": 9, "story_matches": 31, "story_wins": 22, "bots_matches": 58, "bots_wins": 41,
			"cup_matches": 12, "cup_wins": 8, "online_matches": 41, "online_wins": 18, "cups": 2, "golden_wins": 3, "seconds": 52000,
			"shots": 1630, "hits": 702, "balls": 811, "fouls": 214, "best_run": 6, "best_shot": 3, "cards_stolen": 17, "attacks_stopped": 23}})
	_hud.refresh_profile()
	await _save("menu_nome_comprido")
	_hud.profile_screen.open()
	await _wait(0.5)
	await _save("cheio")
	_hud.profile_screen.close()


## Põe a bola `id` na boca da caçapa e a branca atrás dela; devolve o ângulo da tacada.
func _easy(state: MatchState, id: int) -> float:
	var corner: Vector2 = SimTable.pocket_aim_point(5)
	var dir := Vector2(1, 1).normalized()
	state.is_break = false
	state.ball(id).pos = corner - dir * 0.1
	state.ball(0).pos = corner - dir * 0.5
	return dir.angle()


func _until(ready: Callable, limit: float = 40.0) -> bool:
	while limit > 0.0 and not ready.call():
		await _wait(0.1)
		limit -= 0.1
	return limit > 0.0


func _my_turn() -> bool:
	return int(_main.get("phase")) == 1 # AIMING


func _bot_match() -> void:
	var s: PlayerStats = _profile.stats
	_profile.cards_on = true
	_main.call("_start_match", "vs_bot", 0)
	await _until(_my_turn)
	var state: MatchState = _main.get("state")
	var mine: Array[String] = ["turbo", "long_aim"]
	state.card_slots[0]["hand"] = mine
	state.card_slots[0]["chalk"] = 5
	_main.call("_on_card_play", 0)
	_check("cartas usadas", s.cards_used(), 1)
	state.modifiers.clear()
	state.specials.clear()
	var angle: float = _easy(state, 1)
	_main.set("_spin", Vector2(0, -0.7))
	_main.call("_on_shot_requested", angle, 0.35)
	await _wait(1.0)
	await _until(func() -> bool: return s.count("shots") > 0)
	_check("tacadas", s.count("shots"), 1)
	_check("bolas", s.count("balls"), 1)
	await _until(_my_turn)
	# Só falta a 8: encaçapar vence
	for b: SimBall in state.balls:
		b.pocketed = b.id not in [0, 8, 9]
	state.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	state.modifiers.clear()
	angle = _easy(state, 8)
	_main.set("_spin", Vector2(0, -0.7))
	_main.call("_on_shot_requested", angle, 0.35)
	await _until(func() -> bool: return s.count("matches") > 0)
	_check("partidas", s.count("matches"), 1)
	_check("vitórias contra bots", s.count("bots_wins"), 1)
	_check("bolas com a 8", s.count("balls"), 2)
	# Sair no meio é derrota; sair depois do fim, não conta de novo
	_main.call("_count_giving_up")
	_check("depois do fim não conta", s.count("matches"), 1)
	_main.call("_back_to_menu")
	_main.call("_start_match", "vs_bot", 0)
	await _until(_my_turn)
	_main.call("_count_giving_up")
	_main.call("_back_to_menu")
	_check("desistir é derrota", s.count("matches") - s.count("wins"), 1)
	_check("sequência zerou", s.count("streak"), 0)


func _cup_match() -> void:
	_profile.stats = PlayerStats.unpack({})
	var s: PlayerStats = _profile.stats
	_main.call("_start_match", "cup", 0, 3, 4)
	await _wait(1.0)
	(_main.get("_online") as OnlineSession).server.start()
	if not await _until(func() -> bool: return _my_turn() or s.count("matches") > 0, 90.0):
		print("ERRO a vez não chegou (fase %s)" % _main.get("phase"))
		_failed += 1
		return
	_main.call("_on_shot_requested", 0.0, 0.9)
	await _wait(2.0)
	await _until(func() -> bool: return s.count("shots") > 0)
	_check("tacadas no campeonato", s.count("shots"), 1)
	_main.call("_give_up_online")
	_check("desistiu do campeonato", s.count("cup_matches"), 1)
	_check("tempo contado", int(s.count("seconds") > 0), 1)
