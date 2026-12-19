class_name GameAudio
extends Node
## Sons e música gerados por código (síntese simples), sem arquivos de áudio.
## Funciona igual no PC, celular e Web. Volumes nos barramentos "Music" e "SFX".

const RATE: int = 22050
const MUSIC_BPM: float = 78.0
const POOL_SIZE: int = 10

var _sfx: Dictionary = {} # nome -> AudioStreamWAV
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _music: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

# Geração da música em partes (para não travar o jogo, principalmente na Web)
var _music_data: PackedByteArray
var _music_samples: int = 0
var _music_pos: int = 0
var _lp_state: float = 0.0


func _ready() -> void:
	_rng.seed = 1234
	_setup_buses()
	for i: int in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	_music.volume_db = -9.0
	add_child(_music)
	_build_sfx()
	_start_music_generation()


func _process(_delta: float) -> void:
	if _music_pos < _music_samples:
		_generate_music_chunk(14000)
		if _music_pos >= _music_samples:
			var wav := AudioStreamWAV.new()
			wav.format = AudioStreamWAV.FORMAT_16_BITS
			wav.mix_rate = RATE
			wav.stereo = false
			wav.data = _music_data
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = _music_samples
			_music.stream = wav
			_music.play()


# --- barramentos e volume -------------------------------------------------------

func _setup_buses() -> void:
	for bus_name: String in ["Music", "SFX"]:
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


# --- tocar ------------------------------------------------------------------------

## Toca um efeito. `strength` de 0 a 1 muda o volume; `pitch` varia um pouco.
func play(sfx_name: String, strength: float = 1.0, pitch_jitter: float = 0.06) -> void:
	var stream: AudioStreamWAV = _sfx.get(sfx_name)
	if stream == null:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = stream
	p.volume_db = linear_to_db(clampf(strength, 0.03, 1.0))
	p.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	p.play()


# --- síntese dos efeitos -------------------------------------------------------------

func _build_sfx() -> void:
	_sfx["ball"] = _make(0.09, _ball_click)
	_sfx["cushion"] = _make(0.16, _cushion_thud)
	_sfx["pocket"] = _make(0.5, _pocket_drop)
	_sfx["cue"] = _make(0.12, _cue_hit)
	_sfx["click"] = _make(0.06, _ui_click)
	_sfx["foul"] = _make(0.5, _foul)
	_sfx["win"] = _make(1.1, _win)
	_sfx["turn"] = _make(0.25, _turn_chime)


func _make(seconds: float, fn: Callable) -> AudioStreamWAV:
	var n: int = int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i: int in n:
		var t: float = float(i) / RATE
		var v: float = clampf(float(fn.call(t)), -1.0, 1.0)
		# Fade de 3 ms no fim para não estalar
		var tail: float = clampf((seconds - t) / 0.003, 0.0, 1.0)
		data.encode_s16(i * 2, int(v * tail * 32000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav


func _noise() -> float:
	return _rng.randf_range(-1.0, 1.0)


func _ball_click(t: float) -> float:
	var env: float = exp(-t / 0.011)
	var tone: float = sin(TAU * 2600.0 * t) * 0.5 + sin(TAU * 3900.0 * t) * 0.3 + sin(TAU * 5600.0 * t) * 0.2
	var click: float = _noise() * exp(-t / 0.0015) * 0.6
	return (tone * env + click) * 0.9


func _cushion_thud(t: float) -> float:
	var env: float = exp(-t / 0.035)
	var tone: float = sin(TAU * 110.0 * t) * 0.7 + sin(TAU * 240.0 * t) * 0.3
	return (tone * env + _noise() * exp(-t / 0.006) * 0.25) * 0.8


func _pocket_drop(t: float) -> float:
	# Batida surda + bola rolando dentro da caçapa
	var thump: float = sin(TAU * (95.0 - 30.0 * t) * t) * exp(-t / 0.07)
	var rattle: float = 0.0
	for k: int in 4:
		var t0: float = 0.09 + k * 0.075
		if t > t0:
			var dt: float = t - t0
			rattle += sin(TAU * (1500.0 - k * 180.0) * dt) * exp(-dt / 0.008) * (0.35 - k * 0.07)
	return thump * 0.8 + rattle


func _cue_hit(t: float) -> float:
	var env: float = exp(-t / 0.018)
	var tone: float = sin(TAU * 720.0 * t) * 0.5 + sin(TAU * 1150.0 * t) * 0.3 + sin(TAU * 300.0 * t) * 0.3
	return (tone * env + _noise() * exp(-t / 0.002) * 0.5) * 0.9


func _ui_click(t: float) -> float:
	return sin(TAU * 1300.0 * t) * exp(-t / 0.012) * 0.5


func _foul(t: float) -> float:
	var f: float = 330.0 if t < 0.22 else 247.0
	var local_t: float = t if t < 0.22 else t - 0.22
	var sq: float = signf(sin(TAU * f * t)) * 0.25 + sin(TAU * f * t) * 0.35
	return sq * exp(-local_t / 0.12) * 0.6


func _win(t: float) -> float:
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	var v: float = 0.0
	for k: int in notes.size():
		var t0: float = k * 0.13
		if t > t0:
			var dt: float = t - t0
			v += (sin(TAU * notes[k] * dt) + 0.3 * sin(TAU * notes[k] * 2.0 * dt)) * exp(-dt / (0.18 if k < 3 else 0.5)) * 0.3
	return v


func _turn_chime(t: float) -> float:
	return (sin(TAU * 880.0 * t) * exp(-t / 0.08) + sin(TAU * 1320.0 * t) * exp(-maxf(t - 0.07, 0.0) / 0.08) * float(t > 0.07)) * 0.3


# --- música (lo-fi em loop) ----------------------------------------------------------

# Acordes (em Hz): Fmaj7, Em7, Dm7, Cmaj7 — 2 compassos cada volta, 2 voltas.
const CHORDS: Array = [
	[174.61, 220.0, 261.63, 329.63],
	[164.81, 196.0, 246.94, 293.66],
	[146.83, 174.61, 220.0, 261.63],
	[130.81, 164.81, 196.0, 246.94],
]
const MELODY: Array[float] = [
	659.25, 0.0, 587.33, 523.25, 0.0, 440.0, 0.0, 0.0,
	587.33, 0.0, 523.25, 493.88, 0.0, 392.0, 0.0, 0.0,
	523.25, 0.0, 440.0, 523.25, 0.0, 587.33, 0.0, 0.0,
	493.88, 0.0, 392.0, 329.63, 0.0, 0.0, 0.0, 0.0,
]


func _start_music_generation() -> void:
	var beat: float = 60.0 / MUSIC_BPM
	var bars: int = CHORDS.size() * 2
	_music_samples = int(bars * 4 * beat * RATE)
	_music_data = PackedByteArray()
	_music_data.resize(_music_samples * 2)
	_music_pos = 0


func _generate_music_chunk(count: int) -> void:
	var beat: float = 60.0 / MUSIC_BPM
	var bar_len: float = beat * 4.0
	var end: int = mini(_music_pos + count, _music_samples)
	for i: int in range(_music_pos, end):
		var t: float = float(i) / RATE
		var bar: int = int(t / bar_len)
		var chord: Array = CHORDS[bar % CHORDS.size()]
		var in_bar: float = fmod(t, bar_len)
		var b: float = in_bar / beat # posição em batidas dentro do compasso
		var v: float = 0.0

		# Piano elétrico: ataque no 1 e no "e" do 2
		var hit_t: float = in_bar if b < 1.5 else in_bar - 1.5 * beat
		var pad_env: float = exp(-hit_t / 0.9) * 0.8 + 0.12
		for f: float in chord:
			v += (sin(TAU * f * t) + 0.25 * sin(TAU * f * 2.0 * t)) * pad_env * 0.07

		# Baixo nos tempos 1 e 3
		var bass_t: float = fmod(in_bar, beat * 2.0)
		v += sin(TAU * float(chord[0]) * 0.5 * t) * exp(-bass_t / 0.5) * 0.22

		# Melodia simples em colcheias (uma nota a cada meia batida)
		var step: int = int(t / (beat * 0.5)) % MELODY.size()
		var mf: float = MELODY[step]
		if mf > 0.0:
			var mt: float = fmod(t, beat * 0.5)
			v += sin(TAU * mf * t) * exp(-mt / 0.25) * 0.08

		# Bateria: bumbo (1 e 3), caixa (2 e 4), chimbal nas colcheias
		var kick_t: float = fmod(in_bar, beat * 2.0)
		v += sin(TAU * (50.0 + 70.0 * exp(-kick_t / 0.03)) * kick_t) * exp(-kick_t / 0.12) * 0.35
		var snare_t: float = fmod(in_bar + beat, beat * 2.0)
		v += _rng.randf_range(-1.0, 1.0) * exp(-snare_t / 0.07) * 0.09
		var hat_t: float = fmod(in_bar, beat * 0.5)
		v += _rng.randf_range(-1.0, 1.0) * exp(-hat_t / 0.015) * 0.035

		# Chiado de vinil bem leve
		if _rng.randf() < 0.0006:
			v += _rng.randf_range(-0.25, 0.25)

		# Filtro passa-baixa para deixar o som "quentinho"
		_lp_state += (v - _lp_state) * 0.35
		_music_data.encode_s16(i * 2, int(clampf(_lp_state, -1.0, 1.0) * 26000.0))
	_music_pos = end
