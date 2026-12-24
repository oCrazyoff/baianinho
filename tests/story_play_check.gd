extends SceneTree
## Ferramenta de desenvolvimento: joga de verdade, tacada por tacada, os confrontos abertos do modo
## história. Um bot difícil joga no seu lugar pela mira da tela. Perdeu, tenta de novo.
##   Godot --headless --path . --fixed-fps 30 --script res://tests/story_play_check.gd [-- lose]
## Com `lose`, a primeira tentativa de cada um é jogada à toa, para passar também pela derrota.
## Termina com "PARTIDAS OK" ou diz onde parou.

const TRIES: int = 8
const FRAME_LIMIT: int = 40000 # mais de 20 minutos de jogo numa partida só: travou

var _main: Node
var _hud: Hud
var _rng := RandomNumberGenerator.new()
var _shots: int = 0
var _blind: bool = false # joga à toa, para perder


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _talk() -> void:
	while _hud.dialogue.visible:
		_hud.dialogue.call("_advance")
		await _wait(0.2)


## Joga até a tela de fim. false = travou.
func _play() -> bool:
	for i: int in FRAME_LIMIT:
		await process_frame
		var s: MatchState = _main.get("state")
		var phase: int = _main.get("phase")
		if phase == 6: # GAME_OVER
			return true
		if phase == 7 and _hud.golden_vote.get("_can_vote"):
			_hud.golden_vote.call("_vote", true)
			await _wait(0.5)
		elif phase == 1:
			await _wait(0.6)
			if int(_main.get("phase")) != 1:
				continue
			if _main.get("_placing"):
				_main.call("_move_cue_ball", BotPlayer.choose_place(s, 2, _rng))
				_main.call("_finish_placing")
				await _wait(0.3)
			var aim: AimController = _main.get("_aim")
			var shot: Dictionary = BotPlayer.choose_shot(s.clone(), 2, _rng)
			if _blind:
				shot = {"angle": _rng.randf() * TAU, "power": 0.25}
			aim.call("_set_angle", shot["angle"])
			await _wait(0.1)
			aim.set_external_power(shot["power"])
			await _wait(0.1)
			aim.release_power()
			_shots += 1
			await _wait(0.3)
	return false


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	root.disable_3d = true
	_rng.seed = 7
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.5)
	_hud = _main.get("_hud")
	var profile: PlayerProfile = _main.get("profile")
	_hud.emit_signal("story_requested")
	await _wait(0.3)
	await _talk()
	var ok: bool = true
	var losses: int = 0
	for i: int in Story.playable():
		for attempt: int in TRIES:
			_shots = 0
			_blind = attempt == 0 and "lose" in OS.get_cmdline_user_args()
			_hud.story_map.call("_pick", i)
			_hud.story_map.call("_on_play")
			await _wait(0.3)
			await _talk()
			if not await _play():
				print("TRAVOU no confronto %d, fase %d" % [i, _main.get("phase")])
				quit(1)
				return
			await _wait(1.0)
			var won: bool = _main.get("_story_won")
			var s: MatchState = _main.get("state")
			print("confronto %d, tentativa %d: %s em %d tacadas suas (vencedor: lado %d)" % [i, attempt + 1, "venceu" if won else "perdeu", _shots, s.winner_side])
			ok = ok and won == (s.winner_side == 0)
			_hud.emit_signal("game_over_closed")
			await _wait(0.4)
			await _talk()
			await _wait(2.0)
			_hud.story_map.call("_end_news")
			ok = ok and profile.story_step == (i + 1 if won else i) and _hud.story_map.visible
			if won:
				break
			losses += 1
		if profile.story_step != i + 1:
			print("não passou do confronto %d em %d tentativas" % [i, TRIES])
			break
	ok = ok and profile.story_step == Story.playable()
	print("PARTIDAS OK, %d derrotas no caminho" % losses if ok else "PARTIDAS com erro, passo %d" % profile.story_step)
	quit(0 if ok else 1)
