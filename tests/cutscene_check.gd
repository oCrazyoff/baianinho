extends SceneTree
## Ferramenta de desenvolvimento: passa por todas as conversas com cena (cutscene), também dos atos ainda fechados,
## e salva um print de cada cena em user://cena_<id>.png, mais um no meio de uma passagem entre duas.
##   Godot --path . --script res://tests/cutscene_check.gd
## Termina com "CENAS OK" ou diz o que faltou, e lista as cenas ainda sem desenho.

var _bad: int = 0
var _box: DialogueBox
var _view: CutsceneView


func _initialize() -> void:
	_go()


func _save(shot: String) -> void:
	for i: int in 2:
		await process_frame
	root.get_texture().get_image().save_png("user://cena_%s.png" % shot)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("ERRO  ", what)


func _go() -> void:
	PlayerProfile.persist = false
	await process_frame
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_view = CutsceneView.new()
	layer.add_child(_view)
	_box = DialogueBox.new()
	_box.cutscene = _view
	layer.add_child(_box)
	var profile := PlayerProfile.new()
	var seen: Dictionary = {}
	for act: Dictionary in Story.ACTS:
		var talks: Array = [[act.get("intro", []), ""], [act.get("outro", []), ""]]
		for f: Dictionary in act["fights"]:
			talks.append([f["before"], f["rivals"][0]])
			talks.append([f["after"], f["rivals"][0]])
		for talk: Array in talks:
			if (talk[0] as Array).any(func(l: Array) -> bool: return l.size() > 2):
				await _play(talk[0], talk[1], profile, seen)
	for id: String in Story.SCENES:
		_expect(seen.has(id), "cena que nunca aparece: %s" % id)
		if not CutsceneView.has_art(id):
			print("sem desenho: ", id)
	print("CENAS OK" if _bad == 0 else "CENAS com %d erros" % _bad)
	quit(0 if _bad == 0 else 1)


func _play(lines: Array, rival: String, profile: PlayerProfile, seen: Dictionary) -> void:
	_box.open(lines, rival, profile)
	for i: int in lines.size():
		var id: String = lines[i][2] if lines[i].size() > 2 else ""
		if id != "":
			_expect(_view.scene == id and _view.visible, "a cena %s não apareceu" % id)
			if i > 0:
				await create_timer(CutsceneView.MIX * 0.5).timeout
				await _save("passagem_" + id)
			await create_timer(1.6).timeout
			_box.get("_text").visible_characters = String(lines[i][1]).length()
			await _save(id)
			seen[id] = true
		_box.get("_text").visible_characters = String(lines[i][1]).length()
		_box.call("_advance")
	_expect(not _box.visible and _view.scene == "", "a conversa não fechou a cena")
	await create_timer(CutsceneView.FADE_OUT + 0.2).timeout
	_expect(not _view.visible, "a cena não sumiu")
