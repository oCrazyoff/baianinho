class_name BallPicker
extends TablePicker
## Escolher bolas na mesa vista de cima (Troca-Troca, Meteoro). Vale a bola mais perto do
## clique ou toque; tocar de novo numa escolhida desmarca.

signal chosen(balls: Array[int])

const REACH: float = 70.0 # até onde o toque pega uma bola, em pixels

var _need: int = 1
var _balls: Array[Dictionary] = [] # [{"id", "at": Vector2 na tela, "radius"}]
var _picked: Array[int] = []
var _hot: int = -1
var _time: float = 0.0


func open(card_id: String, need: int) -> void:
	_need = need
	_picked.clear()
	_hot = -1
	_open(card_id, "Escolha uma bola" if need == 1 else "Escolha %d bolas" % need, CardLibrary.get_card(card_id).description)


## Onde está cada bola que vale escolher (a câmera pode estar andando).
func set_balls(balls: Array[Dictionary]) -> void:
	_balls = balls
	_picked = _picked.filter(func(id: int) -> bool: return not _find(id).is_empty())
	queue_redraw()


## As já escolhidas.
func picked() -> Array[int]:
	return _picked


func _find(id: int) -> Dictionary:
	for b: Dictionary in _balls:
		if b["id"] == id:
			return b
	return {}


func _nearest(p: Vector2) -> int:
	var best: int = -1
	var best_d: float = REACH
	for b: Dictionary in _balls:
		var d: float = p.distance_to(b["at"])
		if d < best_d:
			best_d = d
			best = b["id"]
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hot = _nearest((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var id: int = _nearest((event as InputEventMouseButton).position)
		if id < 0:
			return
		if id in _picked:
			_picked.erase(id)
			return
		_picked.append(id)
		if _picked.size() == _need:
			chosen.emit(_picked.duplicate() as Array[int])


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_time += delta


func _draw() -> void:
	for b: Dictionary in _balls:
		var on: bool = b["id"] in _picked
		var hot: bool = b["id"] == _hot or on
		var r: float = float(b["radius"]) + (7.0 if hot else 4.0 + sin(_time * 4.0))
		draw_arc(b["at"], r, 0, TAU, 32, UiKit.OUTLINE, 7.0, true)
		draw_arc(b["at"], r, 0, TAU, 32, UiKit.YELLOW if on else Color.WHITE if hot else UiKit.ORANGE, 3.5 if hot else 2.5, true)
	if _picked.size() == 1 and _hot >= 0 and _hot != _picked[0]:
		draw_dashed_line(_find(_picked[0])["at"], _find(_hot)["at"], UiKit.YELLOW, 4.0, 10.0)
