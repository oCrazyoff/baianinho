class_name CupView
extends Control
## A chave do torneio: aparece antes de cada fase, quando quem assiste pede e no fim, com o
## campeão. Só mostra e emite sinais; quem manda no torneio é o CupServer.

signal leave_requested
signal room_requested

const CARD := Vector2(214, 40)
const COLUMN: float = 262.0
const HEIGHT: float = 400.0

## No Solo é um campeonato contra bots: não há sala nem dono para esperar.
var solo: bool = false

var _title: Label
var _note: Label
var _bracket: Control
var _back: Button
var _room: Button
var _leave: Button
var _cup: Cup
var _me: int = -1
var _left: float = 0.0
var _phase: String = ""
var _host: bool = false
var _lines: Array[PackedVector2Array] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var w := UiKit.window(0.72, 12)
	add_child(w["dim"])
	(w["dim"] as Control).visible = true
	var box: VBoxContainer = w["box"]
	_title = _line(box, UiKit.H1, UiKit.YELLOW)
	_bracket = Control.new()
	_bracket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bracket.draw.connect(_draw_lines)
	box.add_child(_bracket)
	_note = _line(box, UiKit.H3, UiKit.TEXT)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_leave = UiKit.paint(UiKit.button("Sair do torneio", func() -> void: leave_requested.emit(), Vector2(210, 58)), UiKit.GRAY)
	row.add_child(_leave)
	_back = UiKit.primary(UiKit.button("Voltar para a mesa", close, Vector2(270, 58)))
	row.add_child(_back)
	_room = UiKit.primary(UiKit.button("Voltar para a sala", func() -> void: room_requested.emit(), Vector2(270, 58)))
	row.add_child(_room)


func _line(box: Control, font_size: int, color: Color) -> Label:
	var l := UiKit.label("", font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


## O nome disto, conforme de onde veio.
func word() -> String:
	return "campeonato" if solo else "torneio"


func close() -> void:
	visible = false


## Esc ou "voltar" do Android.
func go_back() -> void:
	if _phase == "play":
		close()
	else:
		leave_requested.emit()


## `d`: mensagem "cup" (NetProtocol), com `cup` já lido.
func show_cup(cup: Cup, d: Dictionary) -> void:
	_cup = cup
	_phase = NetProtocol.text(d, "phase")
	_left = NetProtocol.num(d, "next")
	_me = NetProtocol.integer(d, "you", -1)
	_host = d.get("host", false) == true
	_build()
	_refresh()
	visible = true


## Mudou a chave com ela aberta?
func update_cup(cup: Cup, d: Dictionary) -> void:
	if visible:
		show_cup(cup, d)


func _process(delta: float) -> void:
	if visible and _phase == "break":
		_left = maxf(_left - delta, 0.0)
		_refresh()


func _refresh() -> void:
	var done: bool = _phase == "done"
	var champion: int = _cup.champion()
	var stage: String = Cup.round_name(_cup.matches().size())
	_title.text = "Fim do %s" % word() if done else "%s  •  %s" % [word().capitalize(), stage]
	_leave.text = "Sair do %s" % word()
	_room.text = "Jogar outro" if solo else "Voltar para a sala"
	_back.visible = _phase == "play"
	_room.visible = done and _host
	_leave.visible = _phase != "play"
	if done and champion >= 0:
		_note.text = "Você venceu o %s!" % word() if champion == _me else "%s venceu o %s!" % [_cup.entrants[champion]["name"], word()]
		if not _host:
			_note.text += "  Esperando quem criou a sala voltar..."
	elif _phase == "break":
		_note.text = "%s em %d s" % [_my_match(), ceili(_left)]
	else:
		_note.text = "As partidas desta fase estão rolando"


## O que eu faço na próxima fase.
func _my_match() -> String:
	for m: Dictionary in _cup.matches():
		if _me >= 0 and _me in [int(m["a"]), int(m["b"])]:
			var other: int = int(m["b"]) if int(m["a"]) == _me else int(m["a"])
			return "Você joga contra %s" % _cup.entrants[other]["name"]
	# Só bots: ninguém assiste, o resultado sai na hora
	if _cup.matches().all(func(m: Dictionary) -> bool: return int(_cup.entrants[m["a"]]["seat"]) + int(_cup.entrants[m["b"]]["seat"]) == 0):
		return "Você está fora. Os bots decidem a %s" % Cup.round_name(_cup.matches().size()).to_lower()
	return "%s começa" % Cup.round_name(_cup.matches().size()) if _me < 0 or _cup.rounds.size() == 1 else "Você assiste. %s começa" % Cup.round_name(_cup.matches().size())


# --- desenho da chave ---------------------------------------------------------------------------

func _build() -> void:
	UiKit.clear(_bracket)
	_lines.clear()
	var first: int = _cup.rounds[0].size()
	var columns: int = 3 if first == 4 else 2
	_bracket.custom_minimum_size = Vector2(columns * COLUMN + 190.0, HEIGHT + 30.0)
	for c: int in columns:
		var n: int = first >> c
		var name_label := UiKit.label(Cup.round_name(n), UiKit.BODY, UiKit.SOFT)
		name_label.position = Vector2(c * COLUMN, 0)
		name_label.custom_minimum_size.x = CARD.x
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bracket.add_child(name_label)
		for i: int in n:
			var y: float = _center(c, i, first)
			var m: Dictionary = _cup.rounds[c][i] if c < _cup.rounds.size() else {"a": -1, "b": -1, "winner": -1}
			_add_player(Vector2(c * COLUMN, y - CARD.y - 2.0), int(m["a"]), int(m["winner"]))
			_add_player(Vector2(c * COLUMN, y + 2.0), int(m["b"]), int(m["winner"]))
			var from := Vector2(c * COLUMN + CARD.x, y)
			var to := Vector2((c + 1) * COLUMN, _center(c + 1, i >> 1, first) if c + 1 < columns else y)
			var mid: float = (from.x + to.x) * 0.5
			_lines.append(PackedVector2Array([from, Vector2(mid, from.y), Vector2(mid, to.y), to]))
	# O campeão, grande, no fim da linha
	var champion: int = _cup.champion()
	var spot := Vector2(columns * COLUMN + 8.0, _center(columns - 1, 0, first))
	if champion >= 0:
		var face := Portrait.new(150)
		face.position = spot + Vector2(12, -105)
		_bracket.add_child(face)
		face.set_look(_look(champion))
	var crown := GameIcon.new("crown", GameIcon.GOLD if champion >= 0 else UiKit.GRAY.lightened(0.2))
	crown.custom_minimum_size = Vector2.ONE * 56.0
	crown.size = crown.custom_minimum_size
	crown.position = spot + Vector2(59, -160 if champion >= 0 else -28)
	_bracket.add_child(crown)
	if champion >= 0:
		var l := UiKit.label(_cup.entrants[champion]["name"], UiKit.H3, UiKit.YELLOW)
		l.position = spot + Vector2(-4, 50)
		l.size = Vector2(182, 30)
		l.clip_text = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bracket.add_child(l)
	_bracket.queue_redraw()


func _center(column: int, index: int, first: int) -> float:
	var n: int = first >> column
	return 30.0 + HEIGHT * (index + 0.5) / n


func _look(entrant: int) -> Dictionary:
	return CharacterKit.look_for(int(_cup.entrants[entrant]["character"]), _cup.entrants[entrant]["outfit"])


func _add_player(at: Vector2, entrant: int, winner: int) -> void:
	var p := UiKit.panel(UiKit.PANEL_DARK, 10, 4)
	p.position = at
	p.custom_minimum_size = CARD
	p.size = CARD
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bracket.add_child(p)
	var sb := p.get_theme_stylebox("panel") as StyleBoxFlat
	var won: bool = entrant >= 0 and winner == entrant
	sb.border_color = UiKit.YELLOW if won else UiKit.BLUE.lightened(0.2) if entrant >= 0 and entrant == _me else UiKit.GRAY
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	p.add_child(row)
	if entrant < 0:
		return
	var face := Portrait.new(30)
	row.add_child(face)
	face.set_look(_look(entrant))
	var l := UiKit.label(_cup.entrants[entrant]["name"] + (" (você)" if entrant == _me else ""), UiKit.BODY, UiKit.YELLOW if won else UiKit.TEXT)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	if winner >= 0 and not won:
		p.modulate.a = 0.45


func _draw_lines() -> void:
	for l: PackedVector2Array in _lines:
		_bracket.draw_polyline(l, UiKit.GRAY.lightened(0.15), 3.0)
