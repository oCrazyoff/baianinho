extends SceneTree
## Prints da tela Personalizar, uma por aba (user://outfit_*.png), e do lobby. Sem --headless.
var _main: Node

func _initialize() -> void:
	_go()

func _save(n: String) -> void:
	await process_frame
	await process_frame
	var tabs: Array = _main.get("_hud").get("_custom_tabs")
	if not tabs.is_empty() and (tabs[0] as Control).is_visible_in_tree():
		print("abas em y = ", (tabs[0] as Control).global_position.y) # tem de ser igual em todas
	root.get_viewport().get_texture().get_image().save_png("user://outfit_%s.png" % n)
	print("salvo ", n)

func _tab(hud: Node, text: String) -> void:
	for b: Button in hud.get("_custom").find_children("*", "Button", true, false):
		if b.text == text:
			b.pressed.emit()
			return

func _go() -> void:
	PlayerProfile.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.5).timeout
	var hud: Node = _main.get("_hud")
	var profile: PlayerProfile = _main.get("profile")
	profile.outfit = {"shirt": "ff8a1f", "legs": "2b2b33", "hat": "cap", "skin_tone": "deep", "hair": "blond", "face": "sunglasses", "neck": "chain"}
	profile.story_step = Story.first_of(1) + 2 # Ato 1 vencido e dois do Ato 2
	hud.call("_open_customize")
	await create_timer(0.5).timeout
	await _save("personagens")
	hud.call("_pick_hero", "tony") # ainda trancado: não troca
	hud.call("_pick_hero", "cleide")
	await create_timer(0.4).timeout
	await _save("personagem_historia")
	_tab(hud, "Roupas") # trancado com personagem da história
	await create_timer(0.3).timeout
	print("aba Roupas aberta com a Cleide: ", (hud.get("_custom_pages")[1] as Control).visible)
	hud.call("_pick_hero", "")
	await create_timer(0.3).timeout
	_tab(hud, "Roupas")
	await create_timer(4.0).timeout
	await _save("roupas_aba")
	_tab(hud, "Cores")
	await create_timer(0.3).timeout
	await _save("cores")
	hud.call("_set_outfit", "eyes", "3fbf6a")
	await create_timer(0.3).timeout
	await _save("cores_olhos")
	hud.call("_set_outfit", "eyes", "")
	_tab(hud, "Acessórios")
	hud.call("_set_outfit", "body", "belly")
	await create_timer(9.0).timeout
	await _save("acessorios")
	# Arrastar gira o personagem e ele fica onde parou
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.relative = Vector2(110, 0)
	(hud.get("_custom_portrait") as Control).call("_gui_input", drag)
	await create_timer(1.0).timeout
	await _save("acessorios_girado")
	_tab(hud, "Taco e mesa")
	await create_timer(5.0).timeout
	await _save("taco_mesa")
	hud.get("_custom").visible = false
	await create_timer(0.3).timeout
	await _save("lobby")
	quit()
