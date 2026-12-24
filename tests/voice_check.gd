extends SceneTree
## Cada personagem fala, na caixa de diálogo de verdade, a primeira fala dele na história.
## Para ouvir sem jogar:
##   godot --path . --script res://tests/voice_check.gd --write-movie vozes.avi --fixed-fps 60
## Com `-- --shots` salva o retrato de cada um em user://voz_<id>.png. Sai com erro se alguém ficar sem voz.


func _initialize() -> void:
	_run()


static func first_line(id: String) -> String:
	for act: Dictionary in Story.ACTS:
		for fight: Dictionary in act["fights"]:
			for part: String in ["before", "after", "lose"]:
				for line: Array in fight.get(part, []):
					if line[0] == id and String(line[1]).length() > 12:
						return line[1]
	return ""


func _run() -> void:
	await process_frame
	var audio := GameAudio.new()
	root.add_child(audio)
	audio.set_volume("Music", 0.0)
	var box := DialogueBox.new()
	box.audio = audio
	root.add_child(box)
	var profile := PlayerProfile.new()
	var bad: int = 0
	var ids: Array = Story.PEOPLE.keys()
	ids.append_array([Story.YOU, ""])
	for id: String in ids:
		var voice: Array = Story.voice_of(id)
		if not GameAudio.VOICES.has(voice[0]):
			bad += 1
			print("SEM VOZ: ", id)
			continue
		var text: String = first_line(id)
		if text == "":
			print("sem fala: ", id)
			continue
		box.open([[id, text]], id if id != Story.YOU else "", profile)
		await process_frame
		var from: int = Engine.get_process_frames()
		while not box._is_done():
			await process_frame
		var to: int = Engine.get_process_frames()
		print("FALA|%s|%d|%d|%s" % [id, from, to, text])
		await create_timer(0.6).timeout
		if "--shots" in OS.get_cmdline_user_args():
			var img: Image = root.get_texture().get_image()
			img.save_png("user://voz_%s.png" % (id if id != "" else "narracao"))
		box.skip_all()
	print("vozes com problema: ", bad)
	quit(1 if bad > 0 else 0)
