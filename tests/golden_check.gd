extends SceneTree
## Ferramenta de desenvolvimento: a 8 cai antes da hora na tela de verdade, a mesa vota e joga
## a tacada de ouro até acabar. Salva prints em user://golden_*.png.
##   Godot --path . --script res://tests/golden_check.gd -- [modo: vs_bot, 2v2_bots, local_2p] [end = votar para acabar]

var _main: Node
var _mode: String = "vs_bot"


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _save(shot: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("user://golden_%s_%s.png" % [_mode, shot])


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		_mode = args[0]
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(0.5)
	_main.call("_start_match", _mode, 1)
	var s: MatchState = _main.get("state")
	s.is_break = false
	s.side_groups = [1, 2] as Array[int]
	s.turn_index = 0
	for b: SimBall in s.balls:
		b.pocketed = b.id not in [0, 1, 2, 8, 9]
	s.ball(1).pos = Vector2(-0.6, 0.3)
	s.ball(2).pos = Vector2(-0.4, 0.3)
	s.ball(9).pos = Vector2(-0.6, -0.3)
	s.ball(8).pos = SimTable.pocket_aim_point(2)
	s.ball(0).pos = Vector2(0.5, 0.0)
	_main.call("_begin_turn")
	await _wait(2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hud: Hud = _main.get("_hud")
	var votes: int = 0
	var aims: int = 0
	var spots: Array[String] = []
	for i: int in 6000:
		await process_frame
		var phase: int = _main.get("phase")
		if phase == 6:
			break
		if votes > 0 and s.golden.is_empty() and phase in [1, 2]:
			await _wait(2.0)
			await _save("back")
			print("o jogo voltou: vez %d, 8 em %s, cartas %s" % [s.turn_index, s.ball(8).pos, CardSystem.hand(s, 0)])
			break
		if phase == 7 and hud.golden_vote.get("_can_vote"):
			await _wait(0.7)
			await _save("vote%d" % votes)
			votes += 1
			print("voto %d: %s" % [votes, hud.golden_vote.get("_ask").text])
			hud.golden_vote.call("_vote", not args.has("end"))
			await _wait(0.4)
			await _save("voted%d" % votes)
		elif phase == 1:
			await _wait(2.4)
			if int(_main.get("phase")) != 1:
				continue
			var aim: AimController = _main.get("_aim")
			var shot: Dictionary = {"angle": (s.ball(8).pos - s.ball(0).pos).angle(), "power": 0.4}
			if GoldenShot.shooting(s):
				spots.append("%s %s %.4f" % [s.ball(0).pos, s.ball(8).pos, aim.angle])
				await _save("aim%d" % aims)
				aims += 1
				shot = BotPlayer.choose_shot(s.clone(), 1, rng)
			aim.call("_set_angle", shot["angle"])
			await _wait(0.2)
			aim.set_external_power(shot["power"])
			await _wait(0.2)
			aim.release_power()
			await _wait(0.4)
	await _wait(0.8)
	await _save("end")
	print("lugares e mira inicial: ", spots)
	print("fim: fase %d, venceu %d, %s" % [_main.get("phase"), s.winner_side, s.golden])
	quit()
