extends SceneTree
## Ferramenta de desenvolvimento: o placar no 1x1 e em dupla, com o poder vazio, pela metade e pronto.
## Prints em user://board_*.png, a tela toda. Rode com --resolution 1600x720 para a de um celular.
##   Godot --path . --resolution 1280x720 --script res://tests/board_check.gd

var _main: Node
var _bad: int = 0


func _initialize() -> void:
	_go()


func _expect(ok: bool, what: String) -> void:
	print("ok    " if ok else "ERRO  ", what)
	_bad += int(not ok)


func _photo(shot: String) -> void:
	await create_timer(1.4).timeout
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://board_%s.png" % shot)


func _charge(values: Array) -> void:
	var state: MatchState = _main.get("state")
	for i: int in state.players.size():
		state.card_slots[i]["charge"] = values[i]
	_main.call("_refresh_cards")


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.0).timeout
	var hud: Hud = _main.get("_hud")
	var sides: Array = hud.get("_sides")
	var powers: Array[String] = ["hellfire", "samurai_cut", "whirlpool", "curse"]
	for mode: String in ["vs_bot", "2v2_bots"]:
		_main.call("_start_match", mode, 1)
		while not (_main.call("_is_my_turn") and int(_main.get("phase")) == 1):
			await create_timer(0.2).timeout
		await create_timer(3.0).timeout
		var state: MatchState = _main.get("state")
		state.side_groups = [MatchState.Group.STRIPES, MatchState.Group.SOLIDS]
		for id: int in [9, 11, 2]:
			state.ball(id).pocketed = true
		for i: int in state.players.size():
			state.card_slots[i]["power"] = powers[i]
		for shot: Array in [["vazia", [0, 0, 0, 0]], ["metade", [55, 40, 70, 20]], ["pronta", [70, 100, 100, 35]]]:
			_charge(shot[1])
			await _photo("%s_%s" % [mode, shot[0]])
		_check(hud, sides, mode)
		# A vez do outro lado
		hud.set_active_player(1, 0, (_main.get("_player_looks") as Array)[1])
		await _photo("%s_vez_dele" % mode)
		# Só a 8, de um lado, nomes compridos e uma partida sem cartas
		for id: int in range(9, 16):
			state.ball(id).pocketed = true
		var names: Array = [["Maximiliano da Silva", "Wellingtonny"], ["Kenji \"Fio Curto\" da Silva", "Mestre Kurosawa"]]
		for side: int in 2:
			(sides[side] as SideCard).set_players([{}, {}].slice(0, names[side].size() if mode == "2v2_bots" else 1), names[side].slice(0, 2 if mode == "2v2_bots" else 1))
		_main.call("_refresh_cards")
		await _photo("%s_oito" % mode)
		_check(hud, sides, mode + " nomes compridos")
		var none: Array[Dictionary] = [{"id": "", "charge": 0}, {"id": "", "charge": 0}]
		var ids: Array[int] = []
		for side: int in 2:
			hud.set_side_info(side, ids, ids, 7, -1, 0, none)
		await _photo("%s_normal" % mode)
	print("PLACAR OK" if _bad == 0 else "PLACAR com %d erros" % _bad)
	quit(_bad)


func _check(hud: Hud, sides: Array, mode: String) -> void:
	var screen: Rect2 = root.get_visible_rect()
	var a: Rect2 = (sides[0] as Control).get_global_rect()
	var b: Rect2 = (sides[1] as Control).get_global_rect()
	print(mode, " ", a, " ", b)
	_expect(screen.encloses(a) and screen.encloses(b) and a.size == b.size, "os dois lados inteiros na tela e do mesmo tamanho")
	_expect(maxf(a.end.y, b.end.y) <= 98.0, "o placar não desce sobre a mesa")
	_expect(((hud.get("_effects") as EffectsPanel).rects() as Array).all(func(r: Rect2) -> bool: return not r.intersects(a)), "nada em cima dos efeitos")
