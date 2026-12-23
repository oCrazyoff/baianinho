extends SceneTree
## Ferramenta de desenvolvimento: procura braço entrando na mesa, em movimento.
## Para cada personagem e várias posições da branca: anda até o lugar, chega,
## pega o taco, puxa a força, solta e volta a esperar. A cada quadro mede os
## braços de todos os personagens contra o volume da mesa (pano, tabela e madeira).
## Rodar (sem --headless): Godot --path . --script res://tests/arm_check.gd
## Resultado no console e em user://arm_check.txt; print do pior caso em user://arm_worst.png

const C = preload("res://simulation/constants.gd")
const CASES: Array = [
	[Vector2(0.0, 0.0), 0.0],
	[Vector2(-0.9, 0.05), 0.0],
	[Vector2(0.3, 0.5), -PI * 0.5],
	[Vector2(0.3, -0.5), PI * 0.5],
	[Vector2(0.85, -0.38), PI * 0.8],
	[Vector2(-1.05, 0.48), -0.4],
	[Vector2(1.05, 0.0), PI],
	[Vector2(-0.5, -0.3), PI * 0.2],
	[Vector2(0.25, -0.05), PI],
	[Vector2(0.0, 0.5), -PI * 0.25],
	[Vector2(-1.05, -0.5), 0.6],
]

var _main: Node
var _worst: float = 0.0
var _worst_text: String = ""
var _log: PackedStringArray = []
var _hits: int = 0
var _samples: int = 0
var _phase_name: String = ""
var _snap_taken: bool = false
var _snap_pending: bool = false
var _snap_point: Vector3
var _snaps: int = 0
var _by_phase: Dictionary = {}
var _only: int = 2
var _fix_on: bool = OS.get_cmdline_user_args().has("--fix")


func _initialize() -> void:
	_go()


func _wait(seconds: float) -> void:
	var end: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		_measure_all()


## Altura do que é sólido na mesa naquele ponto (ou -INF fora dela).
static func _solid_top(x: float, z: float, y: float) -> float:
	var ax: float = absf(x)
	var az: float = absf(z)
	var outer_x: float = C.HALF_L + TableView.RAIL_W + TableView.FRAME_W
	var outer_z: float = C.HALF_W + TableView.RAIL_W + TableView.FRAME_W
	if ax > outer_x or az > outer_z or y < -0.25:
		return -INF
	# Embaixo da madeira só a saia, 4 cm para dentro
	if y < -0.05 and (ax > outer_x - 0.04 or az > outer_z - 0.04):
		return -INF
	if ax <= C.HALF_L and az <= C.HALF_W:
		return 0.0
	if ax <= C.HALF_L + TableView.RAIL_W and az <= C.HALF_W + TableView.RAIL_W:
		return C.BALL_RADIUS * 1.4
	return TableView.FRAME_H


func _measure_all() -> void:
	if _snap_pending and _snaps < 6:
		_snap_pending = false
		_snaps += 1
		var p: Vector3 = _snap_point
		var out := Vector3(signf(p.x), 0, signf(p.z)) * 0.9
		var tr := Transform3D(Basis.IDENTITY, p + out + Vector3(0, 0.45, 0)).looking_at(p, Vector3.UP)
		var old: Transform3D = _main.get("_cam_target")
		var was_fp: bool = _main.get("_first_person")
		_main.set("_cam_target", tr)
		_main.set("_cam_smoothed", tr)
		_main.set("_first_person", false)
		var hud: Node = _main.get("_hud")
		hud.set("visible", false)
		await process_frame
		await process_frame
		root.get_viewport().get_texture().get_image().save_png("user://arm_%d.png" % _snaps)
		_main.set("_cam_target", old)
		_main.set("_cam_smoothed", old)
		_main.set("_first_person", was_fp)
		hud.set("visible", true)
		print("print arm_%d: " % _snaps, _worst_text)
	for ch: ChibiCharacter in _main.get("_characters"):
		if not ch.visible and false:
			continue
		for side: int in 2:
			_measure_arm(ch, side)


func _measure_arm(ch: ChibiCharacter, side: int) -> void:
	# Pontos finais (depois de todas as animações e ajustes), guardados pelo próprio personagem
	var avoid: Object = ch.get("_avoid")
	if avoid == null:
		return
	avoid.set("enabled_fix", _fix_on)
	var pts: PackedVector3Array = avoid.get("last_points")
	if pts.size() < 8:
		return
	for j: int in 4:
		var p: Vector3 = pts[side * 4 + j]
		var top: float = _solid_top(p.x, p.z, p.y)
		_samples += 1
		if top == -INF:
			continue
		var depth: float = top - (p.y - 0.018) # braço tem ~1,8 cm de raio
		if depth > 0.004:
			_hits += 1
			var key: String = "%s %s %s" % [_phase_name, "atirador" if ch == _main.call("_shooter") else "outro", "esq" if side == 0 else "dir"]
			var rec: Array = _by_phase.get(key, [0, 0.0, Vector3.ZERO])
			rec[0] += 1
			if depth > rec[1]:
				rec[1] = depth
				rec[2] = p
			_by_phase[key] = rec
			if depth > _worst:
				_worst = depth
				_worst_text = "%s braço %s fundo %.3f m em (%.2f, %.2f, %.2f) [%s, pose %s]" % [
					ch.look.get("model", "?"), "esq" if side == 0 else "dir", depth, p.x, p.y, p.z, _phase_name, ch.pose]
				_snap_point = p
				_snap_pending = true


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await _wait(1.5)
	_main.call("_start_match", "vs_bot", 1)
	for i: int in 60:
		await _wait(0.2)
		if _main.call("_is_my_turn"):
			break
	var s: MatchState = _main.get("state")
	s.is_break = false
	var chars: Array = _main.get("_characters")
	var me: ChibiCharacter = chars[s.turn_index]
	var presets: int = mini(_only, CharacterPresets.PRESETS.size())
	for preset: int in presets:
		me.look = CharacterPresets.get_look(preset)
		me.rebuild()
		var other: ChibiCharacter = chars[1 - s.turn_index]
		other.look = CharacterPresets.get_look((preset + 5) % CharacterPresets.PRESETS.size())
		other.rebuild()
		var before: int = _hits
		for c: Array in CASES:
			var pos: Vector2 = c[0]
			var angle: float = c[1]
			s.ball(0).pos = pos
			(_main.get("_table") as TableView).sync_balls(s.balls)
			_main.get("_aim").set("angle", angle)
			# Anda até o lugar (vindo do lugar de assistir) e chega
			_phase_name = "andando"
			me.position = Vector3(-1.35, RoomView.FLOOR_Y, -1.55)
			me.pose = "idle"
			_main.call("_place_characters", angle, true)
			_main.call("_update_cue", pos, angle, 0.0, true, true)
			for f: int in 120:
				await _wait(0.03)
				if not me.is_walking():
					break
			_phase_name = "chegando"
			await _wait(0.5)
			# Puxa a força devagar
			_phase_name = "puxando"
			for f: int in 10:
				_main.call("_update_cue", pos, angle, f / 10.0, true, true)
				await _wait(0.03)
			# Solta e volta a esperar
			_phase_name = "voltando"
			me.pose = "idle"
			_main.call("_update_cue", Vector2.ZERO, 0.0, 0.0, false)
			await _wait(0.4)
			_phase_name = "comemorando"
			me.react("Dance")
			other.react("Yes")
			await _wait(0.8)
		_log.append("%s: %d amostras dentro da mesa" % [me.look.get("model", "?"), _hits - before])
		print(_log[-1])
	for k: String in _by_phase:
		_log.append("  %s: %d (fundo %.3f em %s)" % [k, _by_phase[k][0], _by_phase[k][1], str(_by_phase[k][2])])
		print(_log[-1])
	_log.append("TOTAL: %d de %d amostras dentro da mesa" % [_hits, _samples])
	_log.append("PIOR: " + (_worst_text if _worst_text != "" else "nenhum"))
	print(_log[-2])
	print(_log[-1])
	var f := FileAccess.open("user://arm_check.txt", FileAccess.WRITE)
	f.store_string("\n".join(_log))
	quit()
