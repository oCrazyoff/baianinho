extends SceneTree
## Ferramenta de desenvolvimento: gera as fotos dos mapas usadas na Sala de Jogo.
## Rodar (sem --headless) quando a mesa ou um mapa mudar:
## Godot --path . --script res://tests/map_thumbs.gd --resolution 1280x540

func _initialize() -> void:
	_go()


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var main: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await create_timer(1.0).timeout
	main.set("watch_mode", "free")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/maps"))
	for m: Dictionary in MapCatalog.MAPS:
		main.call("_start_match", "local_2p", 0)
		main.call("_set_map", m["id"])
		main.get("_aim").enabled = false
		main.set("phase", 5) # REACTING: câmera livre, sem taco
		main.set("_orbit_yaw", 0.55)
		main.set("_orbit_pitch", 0.42)
		main.set("_orbit_dist", 2.5)
		main.call("_update_cue", Vector2.ZERO, 0.0, 0.0, false)
		for c: Node3D in main.get("_characters"):
			c.position.y = -50.0 # só a mesa e o lugar
		(main.get("_hud") as CanvasLayer).visible = false
		await create_timer(2.0).timeout
		await process_frame
		var img: Image = root.get_viewport().get_texture().get_image()
		img.resize(640, 270, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/ui/maps/%s.png" % m["id"])
		print("salvo ", m["id"])
	quit()
