class_name GameAudio
extends Node
## Sons gravados (CC0 e Pixabay) e música de fundo. Volumes nos barramentos "Music", "SFX" e "UI" (botões).
## Créditos e licenças em assets/audio/CREDITS.md.

const POOL_SIZE: int = 12
const SFX_DIR := "res://assets/audio/sfx/"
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
	"foul": 0,
	"win": 0,
	"card": 2,
	"card_draw": 2,
	"chips": 0,
	"boom": 0,
}

var _sfx: Dictionary = {} # nome -> Array[AudioStream]
var _last_variant: Dictionary = {} # nome -> índice usado por último (evita repetir)
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music: AudioStreamPlayer
var _ambience: AudioStreamPlayer
var _music_mode: String = ""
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
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.stream = _looping(load("res://assets/audio/music/jazz_lounge.ogg"))
	add_child(_music)
	_ambience = AudioStreamPlayer.new()
	_ambience.bus = "Music"
	_ambience.stream = _looping(load("res://assets/audio/music/crowd_ambience.ogg"))
	add_child(_ambience)
	set_music("lobby")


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
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(volume, 0.001)))


# --- música -----------------------------------------------------------------------

## "lobby": jazz mais alto. "match": jazz baixinho e o burburinho do salão.
func set_music(mode: String) -> void:
	if mode == _music_mode:
		return
	_music_mode = mode
	var music_db: float = MUSIC_DB if mode == "lobby" else MUSIC_DB - 5.0
	if not _music.playing:
		_music.volume_db = -40.0
		_music.play()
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
