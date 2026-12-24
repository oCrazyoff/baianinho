extends SceneTree
## Ferramenta de desenvolvimento: enquanto você mira, o que o HUD tapa da mesa? Põe a branca em vários
## lugares, para todos os lados e com vários ângulos do taco, e conta quando uma peça do HUD fica por cima
## da linha da mira (onde está a bola mirada) ou de uma caçapa lá na frente. Rodar em vários tamanhos:
##   Godot --resolution 1280x720 --path . --script res://tests/hud_table_check.gd -- [--mode=2v2_bots]
## Um print do caso do dono do projeto (branca longe, taco inclinado) em user://hudmesa_<modo>_<largura>_<grau>.png

const C = preload("res://simulation/constants.gd")
const AHEAD: float = 0.6 # radianos para cada lado da mira: caçapa "lá na frente"

var _main: Node


func _initialize() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	var mode: String = "vs_bot"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.0).timeout
	_main.call("_start_match", mode, 1)
	for i: int in 100:
		await create_timer(0.2).timeout
		if _main.call("_is_my_turn") and _main.get("_first_person"):
			break
	await create_timer(3.5).timeout # as faixas do começo somem
	_measure(mode, "um efeito")
	var hud: Hud = _main.get("_hud")
	var table: TableView = _main.get("_table")
	var s: MatchState = _main.get("state")
	s.is_break = false
	for step: int in [0, 2, 4]:
		var lift: float = C.MAX_ELEVATION * step / 4.0
		var pos := Vector2(-C.HALF_L + 0.25, 0.1)
		_main.call("_on_elevation_changed", lift)
		(_main.get("_elev_slider") as ElevationSlider).value = step / 4.0
		s.ball(0).pos = pos
		table.sync_balls(s.balls)
		_main.get("_aim").set("angle", 0.0)
		_main.call("_place_characters", 0.0, false)
		_main.call("_update_cue", pos, 0.0, 0.0, true, true)
		_main.call("_set_camera_shot", pos, 0.0)
		_main.set("_cam_smoothed", _main.get("_cam_target"))
		await create_timer(0.6).timeout
		root.get_viewport().get_texture().get_image().save_png("user://hudmesa_%s_%d_%d.png" % [mode, int(root.get_visible_rect().size.x), roundi(rad_to_deg(lift))])
	# Mão vazia com a defesa ligada (o caso do dono do projeto), mão escondida, uma carta só e muitos efeitos
	table.cue_elevation = C.MAX_ELEVATION
	var hand: HandView = hud.get("_hand")
	var slider: AimSlider = _main.get("_aim_slider")
	for case: String in ["vazia", "escondida", "uma", "efeitos"]:
		var cards: Array = s.card_slots[0]["hand"]
		cards.clear()
		if case != "vazia":
			cards.assign(["turbo"] if case == "uma" else ["turbo", "long_aim", "extra_chalk"])
		if case == "vazia":
			s.modifiers.append({"card": "mirror", "player": 0, "shots": 2, "data": {}})
		if case == "efeitos":
			for id: String in ["ice_table", "shaky_hand", "tilted_table", "greedy_pockets"]:
				s.modifiers.append({"card": id, "player": 0, "shots": 1, "data": {}})
		hand.set_open(case != "escondida")
		_main.call("_refresh_cards")
		await create_timer(1.0).timeout
		print("  mão %s: barra da mira em %s, mão até %.0f" % [case, slider.get_global_rect(), root.get_visible_rect().size.y - hud.hand_height(AimSlider.SIZE.x)])
		if case == "efeitos":
			_measure(mode, "%d efeitos" % s.modifiers.size())
			_main.call("_set_camera_shot", s.ball(0).pos, 0.0)
		root.get_viewport().get_texture().get_image().save_png("user://hudmesa_%s_%d_%s.png" % [mode, int(root.get_visible_rect().size.x), case])
	# Vista de cima na sua vez: o que fica sobre as caçapas ou sobre o pano
	s.modifiers.clear()
	_main.call("_refresh_cards")
	_main.call("_toggle_view")
	await create_timer(1.5).timeout
	var parts: Dictionary = _parts()
	for part: String in parts:
		var c: Control = parts[part]
		if not c.is_visible_in_tree():
			continue
		var rects: Array[Rect2] = [c.get_global_rect()]
		if c is PowerMeter and (c as PowerMeter).compact:
			rects[0].size.x = PowerMeter.EMBLEM
		if c is EffectsPanel:
			rects = (c as EffectsPanel).rects()
		var covered: int = 0
		for ix: int in 41:
			for iy: int in 21:
				var at := Vector2(lerpf(-1, 1, ix / 40.0) * (C.HALF_L - C.BALL_RADIUS), lerpf(-1, 1, iy / 20.0) * (C.HALF_W - C.BALL_RADIUS))
				covered += int(_covered(rects, _main.get("_camera"), at, C.BALL_RADIUS))
		if covered > 0:
			print("  vista de cima: %s tapa %d de 861 lugares da mesa" % [part, covered])
	root.get_viewport().get_texture().get_image().save_png("user://hudmesa_%s_%d_cima.png" % [mode, int(root.get_visible_rect().size.x)])
	quit()


func _parts() -> Dictionary:
	var hud: Hud = _main.get("_hud")
	return {
		"placar": hud.get("_sides")[0].get_parent(), "aviso da vez": hud.get("_turn_box"), "mensagem": hud.get("_message_box"),
		"efeitos": hud.get("_effects"), "dupla": hud.get("_partner"), "poder": hud.get("_power_meter"), "efeito da branca": hud.get("_spin_box"),
		"força": hud.get("_power_bar"), "ângulo": _main.get("_elev_slider"), "barra da mira": _main.get("_aim_slider"),
	}


## Conta, em todas as miras, o que tapa a linha da mira e as caçapas da frente.
func _measure(mode: String, label: String) -> void:
	var parts: Dictionary = _parts()
	var table: TableView = _main.get("_table")
	var camera: Camera3D = _main.get("_camera")
	var line: Dictionary = {}
	var pockets: Dictionary = {}
	var shots: int = 0
	var worst: Dictionary = {}
	for step: int in 5:
		table.cue_elevation = C.MAX_ELEVATION * step / 4.0
		for ix: int in 5:
			for iy: int in 3:
				for ia: int in 24:
					var pos := Vector2(lerpf(-1, 1, ix / 4.0) * (C.HALF_L - 0.06), lerpf(-1, 1, iy / 2.0) * (C.HALF_W - 0.06))
					var angle: float = TAU * ia / 24.0
					var dir := Vector2.from_angle(angle)
					_main.call("_set_camera_shot", pos, angle)
					camera.transform = _main.get("_cam_target")
					shots += 1
					for part: String in parts:
						var c: Control = parts[part]
						if not c.is_visible_in_tree():
							continue
						var rects: Array[Rect2] = [c.get_global_rect()]
						if c is EffectsPanel:
							rects = (c as EffectsPanel).rects()
						var at: Vector2 = pos + dir * 0.25
						while absf(at.x) < C.HALF_L - C.BALL_RADIUS and absf(at.y) < C.HALF_W - C.BALL_RADIUS:
							if _covered(rects, camera, at, C.BALL_RADIUS):
								line[part] = line.get(part, 0) + 1
								worst[part] = "%s %.0f graus, taco %.0f" % [pos, rad_to_deg(angle), rad_to_deg(table.cue_elevation)]
								break
							at += dir * 0.05
						for p: Vector2 in SimTable.pockets():
							if (p - pos).length() > 0.3 and absf(dir.angle_to(p - pos)) < AHEAD and _covered(rects, camera, p, 0.03):
								pockets[part] = pockets.get(part, 0) + 1
								break
	print("%s, tela %s, %d miras, %s" % [mode, root.get_visible_rect().size, shots, label])
	for part: String in parts:
		if line.has(part) or pockets.has(part):
			print("  %s: tapa a linha da mira em %d e uma caçapa da frente em %d. Ex.: %s" % [part, line.get(part, 0), pockets.get(part, 0), worst.get(part, "")])


func _covered(rects: Array[Rect2], camera: Camera3D, at: Vector2, r: float) -> bool:
	var p: Vector3 = TableView.to_world(at)
	if camera.is_position_behind(p):
		return false
	var c: Vector2 = camera.unproject_position(p)
	var grow: float = c.distance_to(camera.unproject_position(p + camera.global_basis.x * r))
	return rects.any(func(rect: Rect2) -> bool: return rect.grow(grow).has_point(c))
