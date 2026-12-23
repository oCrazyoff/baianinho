extends SceneTree
## Prints da tela Personalizar com roupa e acessórios (user://outfit_*.png). Sem --headless.
var _main: Node

func _initialize() -> void:
	_go()

func _save(n: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://outfit_%s.png" % n)
	print("salvo ", n)

func _go() -> void:
	PlayerProfile.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.5).timeout
	var hud: Node = _main.get("_hud")
	var profile: PlayerProfile = _main.get("profile")
	profile.outfit = {"shirt": "ff8a1f", "legs": "2b2b33", "hat": "straw_hat"}
	hud.call("_open_customize")
	await create_timer(0.5).timeout
	# Aba Roupas
	var tabs: Array = hud.get("_custom").find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Roupas" or b.text == "Acessórios")
	(tabs[0] as Button).pressed.emit()
	await create_timer(0.3).timeout
	await _save("roupas")
	(tabs[1] as Button).pressed.emit()
	hud.call("_set_outfit", "skin", "void")
	hud.call("_set_outfit", "aura", "halo_rings")
	await create_timer(0.5).timeout
	await _save("acessorios")
	hud.get("_custom").visible = false
	await create_timer(0.3).timeout
	await _save("lobby")
	quit()
