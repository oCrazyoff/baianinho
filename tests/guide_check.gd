extends SceneTree
## Ferramenta de desenvolvimento: a linha da carta Mira Longa e a do poder Mão de Mestre na
## mesma mesa, com a branca parada na área das Caçapas Gulosas. Salva user://guide_*.png.
##   Godot --path . --fixed-fps 20 --script res://tests/guide_check.gd

var _main: Node
var _state: MatchState


func _initialize() -> void:
	_go()


## Espera sem desenhar a mesa: sem placa de vídeo, é ela que pesa.
func _wait(seconds: float) -> void:
	root.disable_3d = true
	await create_timer(seconds).timeout
	root.disable_3d = false


func _shot(shot: String) -> void:
	for i: int in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://guide_%s.png" % shot)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.5)
	_main.call("_start_match", "vs_bot", 1)
	_state = _main.get("state")
	_state.is_break = false
	await _wait(4.0)
	var spots: Dictionary = {0: Vector2(-1.03, 0.47), 1: Vector2(0.1, 0.2), 9: Vector2(0.62, -0.32), 3: Vector2(0.75, 0.35), 11: Vector2(-0.35, -0.3), 8: Vector2(0.35, -0.05)}
	for b: SimBall in _state.balls:
		b.pocketed = not spots.has(b.id)
		if spots.has(b.id):
			b.pos = spots[b.id]
	_main.get("_table").call("sync_balls", _state.balls)
	var aim: Node = _main.get("_aim")
	for cards: Array in [["long_aim"], ["master_hand"], ["master_hand", "greedy_pockets"]]:
		_state.modifiers.clear()
		for id: String in cards:
			CardSystem.add_modifier(_state, id, 0, 1)
		aim.set("angle", (spots[1] as Vector2).angle_to_point(spots[0]) + PI + 0.012)
		_main.call("_refresh_cards")
		await _wait(1.5)
		var shot: String = "_".join(PackedStringArray(cards))
		await _shot(shot)
		_main.call("_toggle_view")
		await _wait(1.2)
		await _shot(shot + "_cima")
		_main.call("_toggle_view")
		await _wait(1.0)
	quit()
