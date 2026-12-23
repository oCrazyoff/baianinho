extends SceneTree
## Ferramenta de desenvolvimento: a loja de verdade, tocando nos botões, e os tacos e mesas na
## partida. Salva user://shop_*.png. Sem --headless.
##   Godot --path . --script res://tests/shop_check.gd [-- --only=loja|tacos|mesas] [--map=boteco] [--mesa=ze,rex] [--passo=8]

var _main: Node
var _hud: Hud
var _profile: PlayerProfile


func _initialize() -> void:
	_go()


func _arg(key: String, other: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return other


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	for i: int in 2:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://shop_%s.png" % shot)
	print("salvo ", shot)


## Todas as fotos dos cartões prontas?
func _photos() -> void:
	var thumbs: Node = _hud.shop.get("_thumbs")
	while thumbs.get("_busy"):
		await process_frame
	await _wait(0.4)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.0)
	_hud = _main.get("_hud")
	_profile = _main.get("profile")
	_profile.outfit = {}
	_profile.owned_items.clear()
	_profile.seen_items.clear()
	var only: String = _arg("only", "")
	if only in ["", "loja"]:
		await _shop()
	if only in ["", "tacos"]:
		await _cues()
	if only in ["", "mesas"]:
		await _tables()
	quit()


func _shop() -> void:
	var shop: ShopScreen = _hud.shop
	_profile.story_step = int(_arg("passo", "3")) # confrontos já vencidos
	_profile.coins = 430
	_hud.refresh_profile()
	await _save("lobby")
	for i: int in 3:
		_hud.open_shop(i)
		await _photos()
		await _save("aba_%d" % i)
		var bar: ScrollContainer = shop.get("_scroll")
		bar.scroll_vertical = 9999
		await process_frame
		if bar.scroll_vertical > 0:
			await _save("aba_%d_fim" % i)
	shop.call("_select", ShopCatalog.find("table_ze"))
	await _wait(0.3)
	await _save("trancado")
	_hud.open_shop(0)
	await _photos()
	shop.call("_select", ShopCatalog.find("cue_cleide"))
	shop.get("_action").pressed.emit()
	await _wait(0.3)
	await _save("pergunta")
	shop.call("_buy")
	await _wait(0.3)
	await _save("comprando")
	await _wait(1.0)
	shop.get("_action").pressed.emit()
	await _wait(0.4)
	await _save("em_uso")
	assert(_profile.coins == 250 and _profile.outfit.get("cue", "") == "cue_cleide")
	shop.close()
	await _wait(0.5)
	await _save("lobby_depois")
	_hud.call("_open_customize")
	for t: String in ["Acessórios", "Taco e mesa"]:
		for b: Button in _hud.get("_custom").find_children("*", "Button", true, false):
			if b.text == t:
				b.pressed.emit()
		await _wait(0.3)
		await _save("personalizar_" + t.left(4).to_lower())
	_hud.call("_close_customize")


## Todos os tacos lado a lado: o cabo de perto e o taco inteiro.
func _cues() -> void:
	_main.process_mode = Node.PROCESS_MODE_DISABLED
	var ids: Array = CueModels.SKINS.keys()
	var stage := ShopStage.new(Vector2i(1280, 720))
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	for close: bool in [true, false]:
		var group := Node3D.new()
		stage.add_child(group)
		for i: int in ids.size():
			var c: Node3D = CueModels.build(ids[i], 1.45)
			c.position = Vector3((i - (ids.size() - 1) * 0.5) * (0.075 if close else 0.16), -0.45 if close else 0.0, 0)
			group.add_child(c)
		var cam: Camera3D = stage.get("_camera")
		cam.position = Vector3(0, 0, 1.0 if close else 2.9)
		cam.rotation = Vector3.ZERO
		for i: int in 3:
			await process_frame
		stage.get_texture().get_image().save_png("user://shop_tacos_%s.png" % ("cabo" if close else "inteiro"))
		group.queue_free()
	stage.queue_free()
	_main.process_mode = Node.PROCESS_MODE_INHERIT


## Uma partida em cada mesa, com a mira em primeira pessoa e de cima.
func _tables() -> void:
	_profile.map = _arg("map", "neon")
	_profile.owned_items.assign(ShopCatalog.ITEMS.map(func(it: Dictionary) -> String: return it["id"]))
	var cues: Array = CueModels.SKINS.keys()
	var wanted: String = _arg("mesa", "")
	for id: String in TableSkins.SKINS:
		if wanted != "" and not id.trim_prefix("table_") in wanted.split(","):
			continue
		var i: int = TableSkins.SKINS.keys().find(id)
		_profile.outfit = {"table": id, "cue": cues[i + 1]}
		_main.call("_start_match", "vs_bot", 1)
		var state: MatchState = _main.get("state")
		state.is_break = false
		for b: SimBall in state.balls:
			if b.id != 0:
				b.pos = Vector2(-0.75 + (b.id % 5) * 0.38, -0.36 + (b.id / 5) * 0.24)
		_main.get("_table").call("sync_balls", state.balls)
		root.disable_3d = true # esperar sem desenhar: sem placa de vídeo, é o que pesa
		await _wait(4.0)
		root.disable_3d = false
		await _wait(0.5)
		await _save("mesa_%s_mira" % id.trim_prefix("table_"))
		_main.call("_toggle_view")
		await _wait(1.5)
		await _save("mesa_%s_cima" % id.trim_prefix("table_"))
		_main.call("_back_to_menu")
