extends SceneTree
## Ferramenta de desenvolvimento: fotografa cada carta e cada poder com a cara do jogo, em fundo transparente.
##   Godot --path . --resolution 64x64 --fixed-fps 30 --script <caminho completo>/site/capture/cards.gd -- out=<pasta>
## Depois: ffmpeg -i <id>.png -vf scale=300:-1 -c:v libwebp -quality 86 site/page/media/cards/<id>.webp
var _out := "user://"

func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.trim_prefix("out=")
	_go()
func _go() -> void:
	var vp := SubViewport.new()
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.size = Vector2i(400, 520)
	vp.msaa_2d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for f: String in DirAccess.get_files_at("res://cards/data"):
		if not f.ends_with(".tres"): continue
		var id := f.get_basename()
		var v := CardView.new(id, 280.0, false)
		v.position = Vector2(60, 78)
		vp.add_child(v)
		for i in 50: await process_frame
		vp.get_texture().get_image().save_png(_out.path_join(id + ".png"))
		v.free()
	for f: String in DirAccess.get_files_at("res://cards/powers"):
		if not f.ends_with(".tres"): continue
		var id := f.get_basename()
		var v := PowerEmblem.new(300.0, id)
		v.position = Vector2(50, 110)
		vp.add_child(v)
		for i in 20: await process_frame
		vp.get_texture().get_image().save_png(_out.path_join(id + ".png"))
		v.free()
	quit()
