extends SceneTree
## Ferramenta de desenvolvimento: abre o jogo, faz uma tacada e salva prints em user://.
## Rodar (sem --headless): Godot --path . --script res://tests/screenshot.gd

var _main: Node
var _frame: int = 0


func _initialize() -> void:
	var scene: PackedScene = load("res://game/main.tscn")
	_main = scene.instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		20:
			_save("menu")
			_main.call("_start_match", "vs_bot", 1)
		40:
			var aim: Node = _main.get("_aim")
			aim.set("angle", 0.0)
			aim.emit_signal("power_changed", 0.7)
		45:
			_save("aiming")
			_main.call("_shoot", 0.0, 1.0)
		110:
			_save("break")
		700:
			_save("after_break")
		1300:
			_save("later")
			return true
	return false


func _save(name: String) -> void:
	var img := root.get_viewport().get_texture().get_image()
	img.save_png("user://shot_%s.png" % name)
	print("salvo ", name)
