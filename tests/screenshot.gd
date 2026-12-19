extends SceneTree
## Ferramenta de desenvolvimento: abre o jogo, passa pelas telas e salva prints em user://.
## Rodar (sem --headless): Godot --path . --script res://tests/screenshot.gd

var _main: Node
var _frame: int = 0


func _initialize() -> void:
	var scene: PackedScene = load("res://game/main.tscn")
	_main = scene.instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	var hud: Node = _main.get("_hud")
	match _frame:
		40:
			_save("lobby")
			hud.get("_settings").visible = true
		60:
			_save("settings")
			hud.get("_settings").visible = false
			hud.call("_open_customize")
		90:
			_save("customize")
			hud.get("_custom").visible = false
			_main.call("_start_match", "vs_bot", 1)
		165:
			_main.call("_on_spin_changed", Vector2(0.35, -0.6))
			_main.get("_hud").get("_spin_picker").set("spin", Vector2(0.35, -0.6))
		170:
			_main.get("_aim").call("set_external_power", 0.6)
		200:
			_save("shot_view")
			_main.get("_aim").call("release_power")
		330:
			_save("rolling_top")
			_main.call("_toggle_view")
		420:
			_save("watch_free")
		1300:
			_save("later")
			return true
	return false


func _save(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("user://shot_%s.png" % name)
	print("salvo ", name)
