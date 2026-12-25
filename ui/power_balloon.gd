class_name PowerBalloon
extends Control
## Balão do poder ao passar o mouse no botão dele, no estilo do balão das cartas: o desenho, o nome, o
## que ele faz e, em amarelo, por que não dá para usar agora. Fica em cima do botão, na beirada da
## tela; se a branca estiver ali atrás, desce para baixo dele. Filho do PowerMeter.

const WIDTH: float = 296.0
const TAIL: float = 13.0
const DELAY: float = 0.2 ## o mouse só de passagem não abre
const ART: float = 44.0

## Onde está a branca na tela, para não ficar em cima dela.
var ball: Vector2 = Vector2.INF

var _panel: PanelContainer
var _art: CenterContainer
var _title: Label
var _desc: Label
var _foot: Label
var _id: String = ""
var _over: float = 0.0 # há quanto tempo o mouse está no botão
var _below: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 30
	modulate.a = 0.0
	visible = false
	_panel = UiKit.panel(CardBalloon.BACK, 14, 12)
	_panel.custom_minimum_size.x = WIDTH
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	sb.border_color = UiKit.ORANGE
	sb.shadow_color = Color(0, 0, 0, 0.4)
	sb.shadow_size = 8
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_art = CenterContainer.new()
	_art.custom_minimum_size = Vector2(ART, ART)
	_art.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_art)
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 3)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	_title = UiKit.label("", UiKit.BODY, UiKit.YELLOW)
	texts.add_child(_title)
	var w: float = WIDTH - ART - 34.0
	_desc = UiKit.text("", UiKit.BODY, w)
	texts.add_child(_desc)
	_foot = UiKit.text("", UiKit.SMALL, w, UiKit.WARNING)
	texts.add_child(_foot)


## `why`: por que não dá para usar agora ("" = dá).
func set_power(card: CardData, why: String) -> void:
	if card.id != _id:
		_id = card.id
		UiKit.clear(_art)
		_art.add_child(CardView.art_view(card.id, ART))
		_title.text = card.title
		_desc.text = card.description
	_foot.text = why
	_foot.visible = why != ""


## `over`: o mouse está no botão, que ocupa `button` (nas medidas do pai).
func follow(over: bool, button: Rect2, delta: float) -> void:
	_over = _over + delta if over else 0.0
	var opening: bool = modulate.a == 0.0
	modulate.a = move_toward(modulate.a, 1.0 if _over > DELAY else 0.0, delta * 9.0)
	visible = modulate.a > 0.0
	if not visible:
		return
	_panel.reset_size()
	var above := Vector2(button.position.x, button.position.y - TAIL - _panel.size.y)
	if opening: # escolhe o lado uma vez: não fica pulando com a câmera andando
		_below = Rect2(above, _panel.size).grow(16.0).has_point(get_global_transform().affine_inverse() * ball)
	_panel.position = Vector2(above.x, button.end.y + TAIL) if _below else above
	queue_redraw()


func _draw() -> void:
	# A ponta, por baixo da borda do painel
	var x: float = _panel.position.x + 52.0
	var y: float = _panel.position.y + 3.0 if _below else _panel.position.y + _panel.size.y - 3.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - 13, y), Vector2(x + 13, y), Vector2(x, y + (-TAIL if _below else TAIL))]), UiKit.ORANGE)
