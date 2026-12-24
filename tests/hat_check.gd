extends SceneTree
## Ferramenta de desenvolvimento: cada chapéu, boné e gorro nas 13 cabeças, para conferir que
## assenta na cabeça e cobre o cabelo (topete, coque, franja). Sem --headless.
## Rodar: Godot --path . --script res://tests/hat_check.gd  (-- --side de lado, --top de cima, --only=cap, --extra=belly para vestir junto)
## Prints em user://hat_<peça>.png

const HATS: Array[String] = ["cap", "cap_back", "beanie", "straw_hat", "top_hat", "cowboy", "crown", "headband", "hachimaki"]

var _side: bool = false
var _top: bool = false
var _only: String = ""
var _extra: Array = []


func _initialize() -> void:
	_side = "--side" in OS.get_cmdline_user_args()
	_top = "--top" in OS.get_cmdline_user_args()
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.substr(7)
		if a.begins_with("--extra="):
			_extra = Array(a.substr(8).split(","))
	_go()


func _go() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.08, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.55, 0.7)
	e.ambient_light_energy = 0.45
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.4, 0)
	sun.light_energy = 0.75
	world.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 30
	world.add_child(cam)
	DisplayServer.window_set_size(Vector2i(1800, 420))
	root.size = Vector2i(1800, 420)
	var n: int = CharacterPresets.PRESETS.size()
	var list: Array[String] = HATS.duplicate()
	if _only != "" and not _only in list:
		list.append(_only) # outra peça (corrente, por exemplo)
	for job: int in list.size() * 2:
		var hat: String = list[job / 2]
		if _only != "" and hat != _only:
			continue
		var first: int = 0 if job % 2 == 0 else 7
		var count: int = mini(7, n - first)
		var made: Array[Node] = []
		for k: int in count:
			var i: int = first + k
			var ch := ChibiCharacter.new({"model": CharacterPresets.PRESETS[i]["model"]})
			ch.position = Vector3((k - 3) * 0.72, 0, 0)
			ch.rotation.y = (1.1 if _side else 0.3) if not _top else 0.3
			world.add_child(ch)
			made.append(ch)
			var lab := Label3D.new()
			lab.text = "Cabeça %d" % (i + 1)
			lab.font_size = 30
			lab.pixel_size = 0.002
			lab.outline_size = 8
			lab.position = Vector3(ch.position.x, 0.06, 0.35)
			world.add_child(lab)
			made.append(lab)
		await process_frame
		for node: Node in made:
			if node is ChibiCharacter:
				CharacterKit.apply(node, {"parts": [hat] + _extra})
		if _top:
			cam.look_at_from_position(Vector3(0, 3.3, 1.5), Vector3(0, 0.95, 0))
		else:
			cam.look_at_from_position(Vector3(0, 1.25, 3.4), Vector3(0, 0.9, 0))
		for _f in 30:
			await process_frame
		root.get_texture().get_image().save_png("user://hat_%s%s_%d%s.png" % [hat, "_" + "_".join(PackedStringArray(_extra)) if not _extra.is_empty() else "", job % 2 + 1, "_cima" if _top else ("_lado" if _side else "")])
		print("salvo ", hat)
		for node: Node in made:
			node.queue_free()
		await process_frame
	quit()
