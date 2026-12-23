extends SceneTree
## Ferramenta de desenvolvimento: os efeitos que mudam a mesa (torta, gelo, buraco, caçapas),
## sozinhos e juntos, de cima e na mira. Salva user://fx_*.png.
##   Godot --path . --fixed-fps 20 --script res://tests/table_fx_check.gd [-- --map=boteco] [--mesa=juninho]

const COMBOS: Dictionary = {
	"torta": ["tilted_table"],
	"gelo": ["ice_table"],
	"torta_gelo": ["tilted_table", "ice_table"],
	"tudo": ["tilted_table", "ice_table", "black_hole", "greedy_pockets", "blocked_pocket", "master_hand"],
}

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
	for i: int in 2:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://fx_%s.png" % shot)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var map: String = "neon"
	var table: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--map="):
			map = a.trim_prefix("--map=")
		elif a.begins_with("--mesa="): # mesa da loja
			table = "table_" + a.trim_prefix("--mesa=")
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.5)
	_main.get("profile").set("map", map)
	_main.get("profile").set("outfit", {"table": table} if table != "" else {})
	_main.call("_start_match", "vs_bot", 1)
	_state = _main.get("state")
	_state.is_break = false
	await _wait(4.0)
	for b: SimBall in _state.balls:
		if b.id != 0:
			b.pos = Vector2(-0.75 + (b.id % 5) * 0.38, -0.36 + (b.id / 5) * 0.24)
	_main.get("_table").call("sync_balls", _state.balls)
	Input.warp_mouse(Vector2(1276, 4)) # sem o balão da bola na foto
	for combo: String in COMBOS:
		_state.modifiers.clear()
		for id: String in COMBOS[combo]:
			CardSystem.add_modifier(_state, id, 0, 1)
			if id == "tilted_table":
				_state.modifiers[-1]["data"] = {"side": 1}
			elif id == "blocked_pocket":
				_state.modifiers[-1]["data"] = {"pocket": 1, "chosen": true}
		_main.call("_refresh_cards")
		await _wait(1.5)
		await _shot("%s_%s" % [map + table.trim_prefix("table"), combo])
		_main.call("_toggle_view")
		await _wait(1.2)
		await _shot("%s_%s_cima" % [map + table.trim_prefix("table"), combo])
		_main.call("_toggle_view")
		await _wait(1.0)
	quit()
