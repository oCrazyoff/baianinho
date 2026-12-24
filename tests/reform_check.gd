extends SceneTree
## Ferramenta de desenvolvimento: as cartas e os poderes da reforma dentro da partida, como a pessoa vê.
## Prints em user://reforma_<parte>_*.png
##   Godot --path . --fixed-fps 20 --script res://tests/reform_check.gd -- parte=protecao|corte|mortos|escolhas|ajudas|mesa|ataques

var _main: Node
var _s: MatchState
var _part: String = "protecao"


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("parte="):
			_part = a.trim_prefix("parte=")
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://reforma_%s_%s.png" % [_part, shot])
	print("salvo ", _part, "_", shot)


## Só estas bolas na mesa.
func _only(places: Dictionary) -> void:
	for b: SimBall in _s.balls:
		b.pocketed = not places.has(b.id)
		b.stop()
		if places.has(b.id):
			b.pos = places[b.id]
	(_main.get("_table") as TableView).sync_balls(_s.balls)


## Dá a carta a quem está jogando e usa como no clique.
func _use(card: String, pocket: int = -1, balls: Array[int] = []) -> void:
	_s.card_slots[0]["hand"] = [card] as Array[String]
	_s.card_slots[0]["chalk"] = 5
	_main.call("_refresh_hand")
	_main.call("_on_card_play", 0, pocket, -1, balls)


func _clear() -> void:
	_s.modifiers.clear()
	_main.call("_refresh_cards")


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.6)
	(_main.get("profile") as PlayerProfile).cards_on = true
	_main.call("_start_match", "vs_bot", 1)
	await _wait(0.5)
	_s = _main.get("state")
	_s.is_break = false
	_s.specials.clear()
	_s.ownerless.clear()
	_s.turn_index = 0
	_s.side_groups = [MatchState.Group.SOLIDS, MatchState.Group.STRIPES]
	(_main.get("_table") as TableView).set_specials(_s.specials, _s.ownerless)
	_main.call("_begin_turn")
	await _wait(2.5)
	await call("_" + _part)
	quit(0)


func _protecao() -> void:
	for card: String in ["chalk_shield", "mirror"]:
		_clear()
		_use(card)
		await _wait(1.2)
		await _save(card)
	_clear()
	_use("giant_pocket", 5)
	CardSystem.add_modifier(_s, "giant_pocket", 1, 3)
	_s.modifiers[-1]["data"] = {"pocket": 0}
	_main.call("_refresh_cards")
	await _wait(1.0)
	await _save("bocas_mira")
	_main.call("_toggle_view")
	await _wait(1.5)
	await _save("bocas_cima")


func _corte() -> void:
	_only({0: Vector2(-0.5, 0.0), 1: Vector2(0.1, 0.0), 2: Vector2(0.5, -0.3), 9: Vector2(0.3, 0.35), 10: Vector2(0.8, 0.1), 8: Vector2(0.9, -0.4)})
	_s.card_slots[0]["power"] = "samurai_cut"
	_s.card_slots[0]["charge"] = 100
	_main.call("_use_power")
	await _wait(3.5)
	_main.call("_shoot", 0.0, 0.45)
	for i: int in 16:
		await _wait(0.1)
		if i >= 6:
			await _save("%02d" % i)


func _mortos() -> void:
	_only({0: Vector2(-0.5, 0.0), 1: Vector2(0.1, 0.3), 2: Vector2(0.5, -0.3), 12: Vector2(0.8, 0.1), 8: Vector2(0.9, -0.4)})
	_use("living_dead")
	for i: int in 9:
		await _wait(0.25)
		await _save("%d" % i)


func _escolhas() -> void:
	_use("tilted_table")
	await _wait(1.6)
	await _save("lado")
	_main.call("_on_pocket_picked", 1)
	await _wait(1.0)
	await _save("torta")
	_clear()
	_use("ball_swap")
	await _wait(1.5)
	await _save("troca")
	_main.call("_on_balls_picked", [] as Array[int])
	_use("card_up_sleeve")
	await _wait(1.0)
	await _save("manga")
	_main.call("_on_steal_chosen", CardSystem.steal_options(_s, 0)[0])
	await _wait(1.0)
	await _save("manga_veio")


func _ajudas() -> void:
	_use("magnet", -1, [3] as Array[int])
	await _wait(1.0)
	await _save("ima")
	_main.call("_toggle_view")
	await _wait(1.5)
	await _save("ima_cima")
	_main.call("_toggle_view")
	await _wait(1.0)
	_clear()
	_use("ice_table")
	await _wait(1.0)
	await _save("gelo")


func _mesa() -> void:
	_s.card_slots[0]["power"] = "whirlpool"
	_s.card_slots[0]["charge"] = 100
	_main.call("_toggle_view")
	await _wait(1.5)
	_main.call("_use_power")
	for i: int in 9:
		await _wait(0.45)
		await _save("redemoinho_%d" % i)


func _ataques() -> void:
	_main.call("_toggle_view")
	CardSystem.add_modifier(_s, "black_hole", 0, -1)
	_s.modifiers[-1]["data"] = {"turns": 2}
	_s.modifiers[-1]["by"] = 1
	CardSystem.add_modifier(_s, "explosive_ball", 0, -1)
	_s.modifiers[-1]["data"] = {"turns": 1, "ball0": 3}
	_s.modifiers[-1]["by"] = 1
	_main.call("_refresh_cards")
	await _wait(1.0)
	await _save("buraco_armada")
	_main.call("_toggle_view")
	await _wait(1.5)
	await _save("buraco_mira")
	_clear()
	_s.card_slots[0]["power"] = "hellfire"
	_s.card_slots[0]["charge"] = 100
	_main.call("_use_power")
	await _wait(3.5)
	await _save("fogo")
