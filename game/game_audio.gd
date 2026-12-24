class_name GameAudio
extends Node
## Sons gravados (CC0), montados e nivelados por tools/make_sfx.mjs, e música de fundo. Volumes nos barramentos "Music", "SFX" e "UI" (botões).
## Créditos e licenças em assets/audio/CREDITS.md.

const POOL_SIZE: int = 12
const SFX_DIR := "res://assets/audio/sfx/"
## Músicas de fundo, tocadas em sequência. No site elas ficam fora do jogo e chegam depois
## que ele abre (veja tools/web_warmup/build.mjs), para não pesar na entrada.
const SONGS: Array[String] = ["tarde_no_boteco", "calculated_quiet", "rack_and_rhythm"]
const SONG_DIR := "res://assets/audio/music/songs/"
const MUSIC_DB: float = -11.0
const AMBIENCE_DB: float = -20.0

## nome -> quantas variações existem (arquivo nome_1.ogg, nome_2.ogg...); 0 = arquivo único.
const SFX_FILES: Dictionary = {
	"ball": 6,
	"cushion": 3,
	"cue": 3,
	"pocket": 2,
	"click": 0,
	"turn": 0,
	"my_turn": 0,
	"other_turn": 0,
	"foul": 0,
	"win": 0,
	"lose": 0,
	"card": 2,
	"card_draw": 2,
	"chips": 0,
	"boom": 0,
	"meteor": 0,
	"freeze": 0,
	"slash": 0,
	"power_ready": 0,
	"power_use": 0,
}

## Momentos grandes: a música e o burburinho abaixam enquanto o som toca (segundos).
const DUCKS: Dictionary = {"win": 3.5, "lose": 2.0, "power_ready": 1.2, "power_use": 1.6}
const DUCK_DB: float = -9.0

## Vozes dos diálogos -> afinação em que foram gravadas (Hz). Cada uma tem as cinco vogais em
## voice/<voz>_<vogal>.ogg, feitas por tools/make_voices.mjs. "marimba" é o talk.ogg, sem gente.
const VOICES: Dictionary = {
	"man": 122.0, "deep": 110.0, "clerk": 98.0, "youth": 150.0, "elder": 155.0, "woman": 215.0,
	"lady_calm": 215.0, "lady_old": 167.0, "boy": 305.0, "girl": 280.0, "robot": 120.0, "marimba": 374.0,
}
const VOWELS := "aeiou"
## A marimba não tem vogal: cada uma vira uma nota (em semitons).
const MARIMBA_NOTES: Array[float] = [0.0, 2.0, 4.0, -3.0, -5.0]
const VOICE_DB: float = -8.0

var _sfx: Dictionary = {} # nome -> Array[AudioStream]
var _last_variant: Dictionary = {} # nome -> índice usado por último (evita repetir)
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _voices: Dictionary = {} # "voz_vogal" -> AudioStream
var _mouths: Array[AudioStreamPlayer] = [] # duas, para uma sílaba não cortar a anterior com um estalo
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _songs: Dictionary = {} # nome -> AudioStream já carregado
var _song: int = -1
var _music_mode: String = ""
var _music_db: float = 0.0 # o volume que a pessoa escolheu para a música
var _duck_db: float = 0.0 # quanto ela está abaixada agora
var _duck_tween: Tween
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_setup_buses()
	for i: int in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_load_sfx()
	for i: int in 2:
		var mouth := AudioStreamPlayer.new()
		mouth.bus = "SFX"
		add_child(mouth)
		_mouths.append(mouth)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = -40.0
	_music.finished.connect(_next_song)
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Music"
	_ambience.stream = _looping(load("res://assets/audio/music/crowd_ambience.ogg"))
	add_child(_ambience)
	set_music("lobby")
	_song = _rng.randi_range(0, SONGS.size() - 1)
	_play_song()


func _next_song() -> void:
	_song = (_song + 1) % SONGS.size()
	_play_song()


func _play_song() -> void:
	var id: String = SONGS[_song]
	if not _songs.has(id):
		if ResourceLoader.exists(SONG_DIR + id + ".ogg"):
			_songs[id] = load(SONG_DIR + id + ".ogg")
		elif OS.has_feature("web"):
			_download_song(id)
			return
		else:
			return
	_music.stream = _songs[id]
	_music.play()


func _download_song(id: String) -> void:
	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			get_tree().create_timer(20.0).timeout.connect(_next_song) # sem internet: tenta outra depois
			return
		_songs[id] = AudioStreamOggVorbis.load_from_buffer(body)
		_play_song())
	var url: Variant = JavaScriptBridge.eval("new URL('music/%s.ogg', location.href).href" % id, true)
	if not url is String or http.request(url) != OK:
		http.queue_free()


func _looping(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	return stream


func _load_sfx() -> void:
	for sfx_name: String in SFX_FILES:
		var count: int = int(SFX_FILES[sfx_name])
		var list: Array[AudioStream] = []
		if count == 0:
			list.append(load(SFX_DIR + sfx_name + ".ogg"))
		else:
			for i: int in count:
				list.append(load(SFX_DIR + "%s_%d.ogg" % [sfx_name, i + 1]))
		_sfx[sfx_name] = list


# --- barramentos e volume -------------------------------------------------------

func _setup_buses() -> void:
	for bus_name: String in ["Music", "SFX", "UI"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")


## volume de 0 a 1 (0 = mudo).
func set_volume(bus_name: String, volume: float) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	AudioServer.set_bus_mute(idx, volume <= 0.001)
	var db: float = linear_to_db(maxf(volume, 0.001))
	if bus_name == "Music":
		_music_db = db
		db += _duck_db
	AudioServer.set_bus_volume_db(idx, db)


# --- música -----------------------------------------------------------------------

## "lobby": música mais alta. "match": baixinha, com o burburinho do salão.
func set_music(mode: String) -> void:
	if mode == _music_mode:
		return
	_music_mode = mode
	var music_db: float = MUSIC_DB if mode == "lobby" else MUSIC_DB - 5.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_music, "volume_db", music_db, 1.2)
	if mode == "match":
		if not _ambience.playing:
			_ambience.volume_db = -50.0
			_ambience.play()
		tw.tween_property(_ambience, "volume_db", AMBIENCE_DB, 2.0)
	elif _ambience.playing:
		tw.tween_property(_ambience, "volume_db", -50.0, 1.0)
		tw.chain().tween_callback(_ambience.stop)


# --- tocar ------------------------------------------------------------------------

## Toca um efeito. `strength` de 0 a 1 muda o volume (e um pouco o timbre:
## batida fraca soa mais grave e abafada); `pitch_jitter` varia a afinação.
func play(sfx_name: String, strength: float = 1.0, pitch_jitter: float = 0.06) -> void:
	var list: Array = _sfx.get(sfx_name, [])
	if list.is_empty():
		return
	var idx: int = 0
	if list.size() > 1:
		idx = _rng.randi_range(0, list.size() - 2)
		if idx >= int(_last_variant.get(sfx_name, -1)):
			idx += 1
	_last_variant[sfx_name] = idx
	var s: float = clampf(strength, 0.03, 1.0)
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = list[idx]
	p.bus = "UI" if sfx_name == "click" else "SFX"
	# Curva perceptiva: batidas fracas ficam baixas de verdade
	p.volume_db = linear_to_db(s * s * 0.7 + s * 0.3)
	p.pitch_scale = (0.92 + 0.08 * s) * (1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter))
	p.play()
	if DUCKS.has(sfx_name):
		_duck_music(float(DUCKS[sfx_name]))


func _duck_music(hold: float) -> void:
	if _duck_tween != null:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(_set_duck, _duck_db, DUCK_DB, 0.12)
	_duck_tween.tween_interval(hold)
	_duck_tween.tween_method(_set_duck, DUCK_DB, 0.0, 1.2)


## Pelo volume do barramento: no site os efeitos de barramento (Amplify) não valem.
func _set_duck(db: float) -> void:
	_duck_db = db
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), _music_db + db)


## Uma sílaba da fala nos diálogos. `voice` vem de Story.voice_of, `vowel` é o lugar em VOWELS e
## `tune` é a melodia da frase (1 = o tom normal da pessoa).
func talk(voice: Array, vowel: int, tune: float = 1.0) -> void:
	var who: String = voice[0]
	var pitch: float = float(voice[1]) / float(VOICES[who]) * tune * _rng.randf_range(0.97, 1.03)
	if who == "marimba":
		pitch *= pow(2.0, MARIMBA_NOTES[vowel] / 12.0)
	var mouth := _mouths[0]
	_mouths.reverse()
	mouth.stream = voice_stream(who, vowel)
	mouth.pitch_scale = maxf(pitch, 0.1)
	mouth.volume_db = VOICE_DB - (5.0 if who == "marimba" else 0.0)
	mouth.play()


func voice_stream(who: String, vowel: int) -> AudioStream:
	var id: String = "talk" if who == "marimba" else "voice/%s_%s" % [who, VOWELS[vowel]]
	if not _voices.has(id):
		_voices[id] = load(SFX_DIR + id + ".ogg")
	return _voices[id]
