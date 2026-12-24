extends SceneTree
## Toca todos os efeitos, um por segundo, com a música do lobby. Para ouvir ou medir sem jogar:
##   godot --path . --resolution 64x64 --script res://tests/sfx_check.gd --write-movie sfx.avi --fixed-fps 30
## Sai com erro se algum som não carregar.


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var audio := GameAudio.new()
	root.add_child(audio)
	await create_timer(3.0).timeout
	var bad: int = 0
	for sfx: String in GameAudio.SFX_FILES:
		for stream: AudioStream in audio._sfx[sfx]:
			if stream == null or stream.get_length() < 0.05:
				bad += 1
				print("SEM SOM: ", sfx)
		print("%5.1f s  %s" % [Engine.get_process_frames() / 30.0, sfx])
		audio.play(sfx, 1.0, 0.0)
		await create_timer(6.0 if GameAudio.DUCKS.has(sfx) else 1.5).timeout
	for who: String in GameAudio.VOICES:
		print("%5.1f s  voz %s" % [Engine.get_process_frames() / 30.0, who])
		for i: int in 5:
			if audio.voice_stream(who, i) == null:
				bad += 1
				print("SEM VOZ: ", who, " ", GameAudio.VOWELS[i])
			audio.talk([who, GameAudio.VOICES[who], 1.0], i)
			await create_timer(0.1).timeout
	print("sons com problema: ", bad)
	quit(1 if bad > 0 else 0)
