class_name BallBalloon
extends Control
## Balão que diz qual é a bola: nome, grupo, de quem ela é e, se for especial, o que ela faz.
## Aparece com o mouse em cima da bola ou com um toque nela. Só mostra: quem acha a bola é o
## `main.gd` (`_update_ball_balloon`).

const TAIL: float = 13.0
const WIDTH: float = 250.0
const TOP_LIMIT: float = 100.0 # acima disso é o placar: o balão vai para baixo da bola
const MARGIN: float = 12.0

var _panel: PanelContainer
var _box: StyleBoxFlat
var _icon: Control
var _title: Label
var _group: Label
var _owner: Label
var _owner_box: StyleBoxFlat
var _text: Label
var _ball: Dictionary = {} # {"id", "at": Vector2 na tela, "radius"}
var _info: Dictionary = {}
var _on: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false


func _ready() -> void:
	_panel = UiKit.panel(CardBalloon.BACK, 14, 12)
	_box = _panel.get_theme_stylebox("panel") as StyleBoxFlat
	_box.shadow_color = Color(0, 0, 0, 0.4)
	_box.shadow_size = 8
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	_icon = Control.new()
	_icon.custom_minimum_size = Vector2(28, 28)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.draw.connect(func() -> void:
		if int(_ball.get("id", 0)) > 0:
			BallRow.paint_ball(_icon, Vector2(14, 14), 14.0, _ball["id"])
		else:
			_icon.draw_circle(Vector2(14, 14), 13.0, Color("f4f1e8"), true, -1.0, true))
	head.add_child(_icon)
	_title = UiKit.label("", UiKit.H3, UiKit.YELLOW)
	head.add_child(_title)
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 6)
	box.add_child(tags)
	_group = UiKit.label("", UiKit.SMALL)
	tags.add_child(_chip(_group))
	_owner = UiKit.label("", UiKit.SMALL)
	var owner_chip := _chip(_owner)
	_owner_box = owner_chip.get_theme_stylebox("panel") as StyleBoxFlat
	tags.add_child(owner_chip)
	_text = UiKit.text("", UiKit.BODY, WIDTH)
	box.add_child(_text)
	_let_through(_panel)


func _chip(content: Label) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := UiKit.flat(UiKit.GRAY, 8)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(content)
	return p


## O balão nunca segura o mouse: dá para mirar e clicar através dele.
func _let_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in c.get_children():
		if child is Control:
			_let_through(child as Control)


## O que dizer da bola para quem é do lado `side`:
## {"title", "group", "owner" ("" = não mostra), "mine", "text", "special" (tipo ou "")}.
static func info(state: MatchState, id: int, side: int) -> Dictionary:
	var out: Dictionary = {"title": "Bola %d" % id, "group": "", "owner": "", "mine": false, "text": "", "special": ""}
	if id == 0:
		out["title"] = "Branca"
		out["group"] = "Bola da tacada"
		out["text"] = "É nela que o taco bate. Se cair na caçapa, é falta."
		return out
	var mine: int = state.side_groups[side] if side >= 0 else MatchState.Group.NONE # -1 = só assiste
	if id == 8:
		out["group"] = "Última bola"
		if GoldenShot.shooting(state):
			out["text"] = "Tacada de ouro: encaçape sem derrubar a branca."
		elif mine != MatchState.Group.NONE and state.remaining_in_group(mine) == 0:
			out["text"] = "Só falta ela: encaçape para vencer."
		else:
			out["text"] = "Fica para o fim. Se cair antes da hora, todos votam: acabar a partida ou tentar a tacada de ouro."
		return out
	var group: int = MatchState.group_of(id)
	out["group"] = "Lisa" if group == MatchState.Group.SOLIDS else "Listrada"
	out["mine"] = group == mine
	out["owner"] = "Ainda sem dono" if mine == MatchState.Group.NONE else "Sua" if group == mine else "Do adversário"
	if side < 0 and group in state.side_groups:
		out["owner"] = "De %s" % state.players[state.side_groups.find(group)]["name"]
	if id in state.ownerless:
		out["mine"] = false
		out["owner"] = "De ninguém"
		out["text"] = "Já usou o poder, mas continua de ninguém: qualquer um pode encaçapar."
	var kind: String = state.specials.get(id, "")
	if kind != "":
		out["special"] = kind
		out["title"] = SpecialBalls.TITLES[kind]
		out["group"] = "%s %d" % [out["group"], id]
		out["text"] = "Especial: " + SpecialBalls.ABOUT[kind] + " Não tem dono: qualquer um pode encaçapar."
		if state.is_break:
			out["text"] += " Na saída, não faz nada."
	return out


func show_ball(ball: Dictionary, p_info: Dictionary) -> void:
	_on = true
	var fresh: bool = p_info != _info or ball["id"] != _ball.get("id", -1)
	_ball = ball
	if fresh:
		_info = p_info
		var color: Color = TableView.SPECIAL_COLORS.get(p_info["special"], UiKit.ORANGE)
		_box.border_color = color
		_title.text = p_info["title"]
		_title.add_theme_color_override("font_color", color.lightened(0.25) if p_info["special"] != "" else UiKit.YELLOW)
		_group.text = p_info["group"]
		_owner.text = p_info["owner"]
		(_owner.get_parent() as Control).visible = p_info["owner"] != ""
		_owner_box.bg_color = UiKit.SUCCESS.darkened(0.25) if p_info["mine"] else UiKit.GRAY
		_text.text = p_info["text"]
		_text.visible = p_info["text"] != ""
		_icon.queue_redraw()
	_panel.reset_size()
	_panel.position = _place()
	queue_redraw()


func hide_ball() -> void:
	_on = false


func _below() -> bool:
	return (_ball["at"] as Vector2).y - float(_ball["radius"]) - TAIL - _panel.size.y < TOP_LIMIT


func _place() -> Vector2:
	var at: Vector2 = _ball["at"]
	var gap: float = float(_ball["radius"]) + 6.0 + TAIL
	var x: float = clampf(at.x - _panel.size.x * 0.5, MARGIN, maxf(MARGIN, size.x - _panel.size.x - MARGIN))
	return Vector2(x, at.y + gap if _below() else at.y - gap - _panel.size.y)


func _process(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 1.0 if _on else 0.0, delta * 9.0)
	visible = modulate.a > 0.0


func _draw() -> void:
	if _ball.is_empty():
		return
	var at: Vector2 = _ball["at"]
	var r: float = float(_ball["radius"]) + 4.0
	draw_arc(at, r, 0, TAU, 32, UiKit.OUTLINE, 5.0, true)
	draw_arc(at, r, 0, TAU, 32, _box.border_color, 2.5, true)
	# A ponta do balão, por baixo da borda do painel
	var below: bool = _below()
	var y: float = _panel.position.y + 3.0 if below else _panel.position.y + _panel.size.y - 3.0
	var x: float = clampf(at.x, _panel.position.x + 26.0, _panel.position.x + _panel.size.x - 26.0)
	var tip := Vector2(at.x, y + (-TAIL if below else TAIL))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 13, y), Vector2(x + 13, y), tip]), _box.border_color)
