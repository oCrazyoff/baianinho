extends SceneTree
## Ferramenta de desenvolvimento: abre a faixa "vez de..." para cada um da partida, com falta,
## com carta de bot e com nome comprido. Rodar (sem --headless):
##   Godot --path . --script res://tests/turn_check.gd
## Prints em user://turn_<caso>.png

var _main: Node


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://turn_%s.png" % shot)


func _show(shot: String, player: int, foul: bool = false, played: Array[String] = []) -> void:
	var s: MatchState = _main.get("state")
	s.turn_index = player
	s.cue_free = foul
	_main.call("_show_turn", played)
	await _wait(0.6)
	var banner: TurnBanner = (_main.get("_hud") as Hud).get("_turn_banner")
	print("%s: faixa %s, %s" % [shot, "aberta" if banner.visible else "FECHADA", (banner.get("_title") as Label).text])
	await _save(shot)
	await _wait(1.6)
	if banner.visible:
		print("%s: a faixa NÃO fechou" % shot)
	if not played.is_empty():
		await _save(shot + "_cartas")


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_main.call("_start_match", "2v2_bots", 1)
	await _wait(2.0)
	var s: MatchState = _main.get("state")
	s.is_break = false
	_main.set("_announced_turn", -1)
	await _show("minha", 0)
	await _show("bot", 1, false, ["shaky_hand", "extra_chalk"] as Array[String])
	await _show("dupla", 2)
	s.players[3]["name"] = "Nome bem comprido"
	await _show("comprido", 3)
	await _show("falta", 0, true)
	_main.call("_start_match", "local_2p", 1)
	await _wait(0.6)
	await _save("local")
	quit()
