extends "res://tests/effects_check.gd"
## Ferramenta de desenvolvimento: as cartas do parceiro na dupla, com o mouse e com o dedo. Prints em
## user://partner_*.png. Rode com --resolution 1600x720 para a tela de um celular.
##   Godot --path . --resolution 1280x720 --script res://tests/partner_check.gd

const HANDS: Array = [["turbo"], ["shaky_hand", "chalk_shield", "turbo"], ["meteor", "shaky_hand", "mirror", "tilted_table", "magnet"]]

var _hand: PartnerHand


func _photo(shot: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://partner_%s.png" % shot)


func _spot(i: int) -> Vector2:
	return _hand.global_position + _hand._place(i, _hand._views.size()) - Vector2(0, 30)


func _partner_balloon() -> Rect2:
	var b: CardBalloon = _hand._balloon
	return b._panel.get_global_rect() if b.modulate.a > 0.9 else Rect2()


func _go() -> void:
	PlayerProfile.persist = false
	RunState.persist = false
	_main = (load("res://game/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await create_timer(1.0).timeout
	await _start("2v2_bots")
	var hud := _main.get("_hud") as Hud
	_panel = hud.get("_effects")
	_hand = hud.get("_partner")
	var aim: AimController = _main.get("_aim")
	await _put([["shaky_hand", 0, 1, 1], ["mirror", 0, -1, 0], ["magnet", 0, 1, 0], ["ice_table", -1, 2, -1], ["hiccup", 1, 1, 0],
		["chalk_shield", 2, -1, 2], ["sticky_ball", 3, 1, 2]])
	for ids: Array in HANDS:
		var state: MatchState = _main.get("state")
		var hand: Array[String] = CardSystem.hand(state, 2)
		hand.assign(ids)
		_main.call("_refresh_hand")
		await _mouse(Vector2(640, 250))
		var n: int = ids.size()
		var meter: Control = hud.get("_power_meter")
		_expect(_hand._views.size() == n, "%d cartas" % n)
		_expect(_panel.rects().all(func(r: Rect2) -> bool: return not r.intersects(_hand.get_global_rect())), "fora dos efeitos ativos")
		_expect(not meter.get_global_rect().intersects(_hand.get_global_rect()), "fora do quadro do poder")
		await _photo("%d_fechado" % n)
		for i: int in n:
			await _mouse(_spot(i))
			await _mouse(_spot(i)) # o leque abriu: a carta andou
			var b: Rect2 = _partner_balloon()
			_expect(_hand._hover == i and b.has_area() and root.get_visible_rect().encloses(b), "mouse na %d: ela sobe e o balão cabe na tela" % (i + 1))
			_expect(not b.has_point(_panel.ball) and b.end.x < _panel.ball.x - 30.0, "balão longe da branca e da mira")
			_expect(_panel.rects().all(func(r: Rect2) -> bool: return not r.intersects(b)), "balão fora dos efeitos ativos")
			await _photo("%d_mouse_%d" % [n, i + 1])
	await _mouse(Vector2(640, 250))
	_expect(not _partner_balloon().has_area(), "tirou o mouse: fecha")
	var angle: float = aim.angle
	await _finger(_spot(1))
	_expect(_hand._hover == 1 and _partner_balloon().has_area(), "tocar abre a que foi tocada")
	await _photo("toque")
	await _finger(_spot(1))
	_expect(_hand._hover == -1, "tocar de novo fecha")
	await _finger(_spot(1))
	await _finger(_spot(1), _spot(3))
	_expect(_hand._hover == 3, "deslizar o dedo passa para outra")
	_expect(CardSystem.hand(_main.get("state"), 2).size() == 5, "nenhuma carta foi jogada")
	await _finger(Vector2(640, 300))
	_expect(_hand._hover == -1, "tocar fora fecha")
	_expect(is_equal_approx(aim.angle, angle), "nada disso mexeu na mira")
	print("PARCEIRO OK" if _bad == 0 else "PARCEIRO com %d erros" % _bad)
	quit(_bad)
