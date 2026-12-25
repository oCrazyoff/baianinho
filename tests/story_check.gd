extends SceneTree
## Ferramenta de desenvolvimento: joga o modo história do começo ao "Em breve" (chegada, conversa,
## partida, derrota, vitórias, fim do ato) e salva prints em user://story_*.png.
##   Godot --path . --fixed-fps 20 --script res://tests/story_check.gd
## Usa um perfil só na memória. Termina com "HISTÓRIA OK" ou diz o que faltou.

var _main: Node
var _hud: Node
var _map: StoryMap
var _profile: PlayerProfile
var _bad: int = 0


func _initialize() -> void:
	_go()


## Espera sem desenhar o 3D: sem placa de vídeo, é ele que pesa.
func _wait(seconds: float) -> void:
	root.disable_3d = true
	await create_timer(seconds).timeout
	root.disable_3d = false


func _save(shot: String) -> void:
	for i: int in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://story_%s.png" % shot)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("ERRO  ", what)


## Passa a conversa pelos toques, como uma pessoa.
func _talk(shot: String = "") -> void:
	var box: DialogueBox = _hud.get("dialogue")
	_expect(box.visible, "a conversa não abriu (%s)" % shot)
	await _wait(1.2)
	if shot != "":
		await _save(shot)
	var taps: int = 0
	while box.visible and taps < 40:
		box.call("_advance")
		taps += 1
		await _wait(0.3)
	_expect(not box.visible, "a conversa não acabou")
	_expect(box.cutscene.scene == "", "a cena ficou na tela depois da conversa")


## O desenho que está mesmo na mesa.
func _table_skin() -> String:
	return (_main.get("_table") as TableView).skin


## O mapa mostra só `acts` atos, e o "Em breve" só com `soon`.
func _only_acts(acts: int, soon: bool = false) -> void:
	await process_frame
	var land: Control = _map.get("_land")
	var wide: float = _map.size.y * 16.0 / 9.0
	_expect(land.size.x < wide * acts + (StoryMap.SOON_W if soon else maxf(_map.size.x - wide, 0.0)) + 2.0, "dá para arrastar além do ato %d" % acts)
	_expect((_map.get("_soon") as Control).visible == soon, "o \"Em breve\" na hora errada, com %d atos" % acts)
	for i: int in Story.playable():
		var known: bool = int(Story.locate(i)["act"]) < acts
		_expect((_map.get("_points")[i] as Control).visible == known, "lugar %d: aparece=%s com %d atos no mapa" % [i, not known, acts])
		_expect(known or not (_map.get("_bodies")[i] as Control).visible, "o adversário %d aparece antes da hora" % i)


## Joga o confronto escolhido no mapa e termina a mesa a favor de `winner`.
func _fight(winner: int, shot: String = "") -> void:
	_map.call("_on_play")
	await _wait(0.3)
	await _talk("fala_" + shot if shot != "" else "")
	await _wait(3.0)
	_expect(CardSystem.enabled(_main.get("state")), "partida da história sem cartas")
	_expect(_main.get("_map_id") == Story.act_of(_main.get("_story_fight"))["map"], "a partida foi em %s" % _main.get("_map_id"))
	_expect(_table_skin() == Story.table_of(_main.get("_story_fight")), "a mesa da partida foi '%s'" % _table_skin())
	if shot != "":
		await _save("mesa_" + shot)
	var end: Dictionary = {"message": "Bola 8 na caçapa!", "foul": false, "reason": "", "pocketed": [], "own_pocketed": 0, "first_hit": -1,
		"continue_turn": false, "game_over": true, "winner_side": winner}
	_main.call("_show_result", 0, 0, end)
	await _wait(0.3)
	if shot != "":
		await _save("fim_" + shot)
	_hud.emit_signal("game_over_closed")
	await _wait(0.3)
	await _talk("depois_" + shot if shot != "" else "")
	await _wait(0.2)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	root.scaling_3d_scale = 0.6
	await _wait(1.0)
	_hud = _main.get("_hud")
	_map = _hud.get("story_map")
	_profile = _main.get("profile")
	# Com uma mesa da loja em uso, a história continua na mesa de cada adversário
	_profile.owned_items.append("table_kyle")
	_profile.outfit["table"] = "table_kyle"
	_hud.call("_open_solo")
	await _wait(0.3)
	await _save("solo")
	_hud.emit_signal("story_requested")
	await _wait(0.3)
	await _talk("chegada")
	await _save("mapa")
	await _only_acts(1)
	_map.call("_pick", 3)
	_expect((_map.get("_play") as Button).disabled, "dá para pular direto para o chefe")
	await _wait(0.2)
	await _save("trancado")
	# Com o deck aberto não dá para jogar: aparece o aviso, que leva para a tela do deck
	_profile.deck.pop_back()
	_map.call("_pick", 0)
	_map.call("_on_play")
	await _wait(0.3)
	_expect(_hud.get("_asking") != null and not (_hud.get("dialogue") as Control).visible, "jogou com o deck aberto")
	await _save("deck_aberto")
	(_hud.get("_asking") as Control).queue_free()
	_hud.set("_asking", null)
	_profile.deck = Deck.BASE.duplicate()
	await _fight(1, "derrota")
	_expect(_profile.story_step == 0, "perder andou no mapa")
	for i: int in Story.playable():
		_map.call("_pick", i)
		await _fight(0, ["beto", "cleide", "juninho", "ze", "kyle", "brenda", "tony", "sterling", "kenji", "aoi", "ryuji", "kurosawa"][i])
		_expect(_profile.story_step == i + 1, "vencer o confronto %d não andou" % i)
		_expect(_map.visible, "não voltou para o mapa")
		await _wait(0.6)
		if i == 0:
			await _save("andando")
		await _wait(1.6)
		_expect((_map.get("_news") as Control).visible, "não avisou das cartas novas, confronto %d" % i)
		_expect(_profile.new_cards().size() >= Story.cards_of(i).size(), "as cartas do confronto %d não chegaram" % i)
		await _save("cartas_%d" % (i + 1))
		_map.call("_end_news")
		await _wait(0.4)
		await _save("mapa_%d" % (i + 1))
		var last: bool = Story.locate(i)["boss"]
		_expect((_map.get("_party") as Control).visible == last, "comemoração na hora errada, confronto %d" % i)
		if not last:
			continue
		_expect(_profile.has_power(Story.fight(i)["power"]), "não ganhou o poder do chefe %d" % i)
		await _only_acts(int(Story.locate(i)["act"]) + 1)
		_map.call("_end_party")
		await _wait(1.7)
		await _only_acts(mini(int(Story.locate(i)["act"]) + 2, Story.OPEN_ACTS), i + 1 == Story.playable())
		if i + 1 < Story.playable():
			await _talk("chegada_%d" % (int(Story.locate(i + 1)["act"]) + 1))
			await _save("mapa_ato_%d" % (int(Story.locate(i + 1)["act"]) + 1))
		elif Story.act_of(i).has("outro"):
			await _wait(0.3)
			_expect(_profile.story_outros == int(Story.locate(i)["act"]) + 1, "o fecho do ato não foi contado")
			await _talk("fecho")
			await _wait(0.8)
	await _save("em_breve")
	_main.call("_back_to_menu")
	_expect(_table_skin() == "table_kyle", "no menu não voltou a sua mesa")
	await _wait(0.2)
	_main.call("_open_story")
	await _wait(0.6)
	_expect(not (_map.get("_party") as Control).visible, "comemorou de novo")
	_expect(not (_hud.get("dialogue") as Control).visible, "contou a chegada de novo")
	_map.call("_pick", 1)
	await _fight(0)
	_expect(_profile.story_step == Story.playable(), "jogar de novo mexeu no progresso")
	print("HISTÓRIA OK" if _bad == 0 else "HISTÓRIA com %d erros" % _bad)
	quit(0 if _bad == 0 else 1)
