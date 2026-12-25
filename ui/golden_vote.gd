class_name GoldenVote
extends Control
## Votação de quando a 8 cai antes da hora: acabar a partida ou tentar a tacada de ouro.
## Mostra o voto de cada um. Clique, toque ou teclas 1 e 2. Só mostra e emite sinais.
## Fora do painel os cliques passam: a mesa continua à vista e o botão de pausa funciona.

signal voted(gold: bool)

const FACE: float = 84.0

var _title: Label
var _note: Label
var _row: HBoxContainer
var _ask: Label
var _buttons: HBoxContainer
var _clock: Label
var _votes: Array[Label] = []
var _names: Array[String] = []
var _left: float = -1.0
var _can_vote: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	visible = false


func _ready() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 110 # por baixo do placar e da mensagem
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	_title = _line(box, UiKit.H1, UiKit.YELLOW)
	_note = _line(box, UiKit.BODY, UiKit.SOFT)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 22)
	box.add_child(_row)
	_ask = _line(box, UiKit.H3, UiKit.TEXT)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	box.add_child(_buttons)
	_buttons.add_child(UiKit.primary(UiKit.button("Tacada de ouro", _vote.bind(true), Vector2(280, 66))))
	_buttons.add_child(UiKit.paint(UiKit.button("Acabar a partida", _vote.bind(false), Vector2(280, 66)), UiKit.BLUE))
	_clock = _line(box, UiKit.BODY, UiKit.SOFT)


func _line(box: Control, font_size: int, color: Color) -> Label:
	var l := UiKit.label("", font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


## `players`: [{"name": String, "look": Dictionary}]. `seconds` < 0 = sem relógio.
func open(title: String, note: String, players: Array[Dictionary], seconds: float) -> void:
	_title.text = title
	_note.text = note
	_left = seconds
	_votes.clear()
	_names.clear()
	UiKit.clear(_row)
	for p: Dictionary in players:
		var col := VBoxContainer.new()
		_row.add_child(col)
		var face := Portrait.new(FACE)
		face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(face)
		face.set_look(p["look"])
		_line(col, UiKit.BODY, UiKit.TEXT).text = p["name"]
		var v := _line(col, UiKit.BODY, UiKit.SOFT)
		v.custom_minimum_size.x = 150
		_votes.append(v)
		_names.append(p["name"])
	visible = true


## `votes` como em GoldenShot. `ask` é a pergunta para quem vota agora ("" = só esperar).
func set_votes(votes: Array, ask: String) -> void:
	for i: int in mini(votes.size(), _votes.size()):
		var v: int = int(votes[i])
		_votes[i].text = ["Pensando...", "Acabar", "Tacada de ouro"][v + 1]
		_votes[i].add_theme_color_override("font_color", [UiKit.SOFT, UiKit.BLUE.lightened(0.45), UiKit.YELLOW][v + 1])
	_can_vote = ask != ""
	for b: Button in _buttons.get_children():
		b.disabled = not _can_vote
	_ask.text = ask if _can_vote else "Votos contados!" if not -1 in votes else "Esperando os outros votarem..."
	if not -1 in votes:
		_left = -1.0


func close() -> void:
	visible = false
	_can_vote = false


func _process(delta: float) -> void:
	if not visible:
		return
	_left = maxf(_left - delta, 0.0) if _left >= 0.0 else -1.0
	_clock.text = "Quem não votar em %d s fica com a tacada de ouro" % ceili(_left) if _left >= 0.0 else "Empate nos votos: tacada de ouro"


func _vote(gold: bool) -> void:
	if visible and _can_vote:
		_can_vote = false
		voted.emit(gold)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var key: int = (event as InputEventKey).keycode
	if key in [KEY_1, KEY_2]:
		get_viewport().set_input_as_handled()
		_vote(key == KEY_1)
