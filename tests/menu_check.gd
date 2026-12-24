extends SceneTree
## Ferramenta de desenvolvimento: clica em cada botão do menu principal e confere o que abre, que nada
## sai da tela nem fica um em cima do outro. Salva user://menu_*.png. Sem --headless. Não mexe no
## progresso salvo. Rode também em tela larga: --resolution 1600x720.
##   Godot --path . --script res://tests/menu_check.gd

var _main: Node
var _hud: Hud
var _failed: int = 0


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	for i: int in 3:
		await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://menu_%s.png" % shot)


func _check(what: String, ok: bool) -> void:
	print("%s %s" % ["OK  " if ok else "ERRO", what])
	_failed += int(not ok)


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = root.get_final_transform() * c.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e)
		await process_frame


func _buttons() -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	for n: Node in _hud.menu.find_children("*", "BaseButton", true, false):
		out.append(n as BaseButton)
	return out


func _button(title: String) -> BaseButton:
	for b: BaseButton in _buttons():
		if b is IconButton and (b as IconButton).icon_kind == title or b is Button and (b as Button).text == title:
			return b
	return null


func _check_places(label: String) -> void:
	var all: Array[BaseButton] = _buttons()
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	for i: int in all.size():
		var a: Rect2 = all[i].get_global_rect()
		_check("%s: botão %d dentro da tela" % [label, i], screen.encloses(a) and a.size.y >= 60.0)
		for j: int in range(i + 1, all.size()):
			if a.intersects(all[j].get_global_rect()):
				_check("%s: botões %d e %d separados" % [label, i, j], false)


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_hud = _main.get("_hud")
	var profile: PlayerProfile = _main.get("profile")
	profile.coins = 340
	_hud.refresh_profile()
	await _save("normal")
	_check_places("normal")
	# Nome no tamanho máximo, muitas moedas, novidades e recuo do furo da câmera
	var old_name: String = profile.name
	profile.name = "WWWWWWWWWWWWWW"
	profile.coins = 999999
	profile.story_step = 6
	_hud.refresh_profile()
	Hud.push_from_sides(_hud.menu, 90.0)
	await _save("cheio")
	_check_places("cheio")
	Hud.push_from_sides(_hud.menu, 0.0)
	profile.name = old_name
	_hud.refresh_profile()

	await _click(_button("Jogar"))
	_check("Jogar abre os modos", (_hud.get("_modes") as Control).visible)
	_hud.call("_close_menus")
	await _click(_button("Meu deck"))
	_check("Meu deck abre o deck", _hud.deck_screen.is_open())
	_hud.deck_screen.close()
	await _click(_button("Personalizar"))
	_check("Personalizar abre", (_hud.get("_custom") as Control).visible)
	_hud.call("_close_customize")
	await _click(_button("Loja"))
	_check("Loja abre", _hud.shop.visible)
	_hud.shop.close()
	await _click(_button("settings"))
	_check("Configurações abre", (_hud.get("_settings") as Control).visible)
	(_hud.get("_settings") as Control).visible = false
	await _click(_hud.menu.profile_button)
	_check("o card abre o perfil", _hud.profile_screen.is_open())
	_hud.profile_screen.close()
	if _button("exit") != null:
		await _click(_button("exit"))
		_check("Sair pergunta antes", _hud.get("_asking") != null)
		await _save("sair")
	print("%d erros" % _failed)
	quit(_failed)
