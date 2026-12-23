class_name CutsceneView
extends Control
## Cena da história atrás da conversa: um desenho na tela toda, com movimento lento de câmera,
## que entra do preto, passa de um para o outro se misturando e some por cima da tela seguinte.
## O desenho é `assets/story/scenes/<id>.png` (16:9). Enquanto ele não existe, aparece o mapa
## do ato, de perto, no lugar que `Story.SCENES` diz. Só mostra; quem manda é a DialogueBox.

const FADE_IN: float = 0.55
const MIX: float = 0.8
const FADE_OUT: float = 0.6
const DIR: String = "res://assets/story/scenes/%s.png"

var scene: String = "" # a cena na tela ("" = nenhuma)
var _shots: Array[_Shot] = []
var _fade: Tween


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


static func has_art(id: String) -> bool:
	return ResourceLoader.exists(DIR % id)


func show_scene(id: String) -> void:
	if id == scene:
		return
	if id == "":
		close()
		return
	var first: bool = scene == ""
	scene = id
	if first:
		_clear()
		visible = true
		modulate.a = 0.0
		_restart_fade().tween_property(self, "modulate:a", 1.0, FADE_IN)
	var shot := _Shot.new(id)
	add_child(shot)
	_shots.append(shot)
	# Do preto no começo; depois, por cima da cena anterior, que só sai quando não aparece mais
	shot.modulate = Color.BLACK if first else Color(1, 1, 1, 0)
	var tw := shot.create_tween()
	tw.tween_property(shot, "modulate", Color.WHITE, MIX).set_delay(FADE_IN * 0.6 if first else 0.0)
	if not first:
		tw.tween_callback(_drop_before.bind(shot))


## Some aos poucos: a tela que vem depois já está pronta por baixo.
func close() -> void:
	if scene == "":
		return
	scene = ""
	var tw := _restart_fade()
	tw.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	tw.tween_callback(func() -> void:
		visible = false
		_clear())


func _restart_fade() -> Tween:
	if _fade != null:
		_fade.kill()
	_fade = create_tween()
	return _fade


func _drop_before(shot: _Shot) -> void:
	while not _shots.is_empty() and _shots[0] != shot:
		(_shots.pop_front() as _Shot).queue_free()


func _clear() -> void:
	for s: _Shot in _shots:
		s.queue_free()
	_shots.clear()


## Um desenho cobrindo a tela, com a câmera andando devagar de `from` até `to`:
## [centro x, centro y, zoom], com o centro de 0 a 1 no desenho.
class _Shot extends Control:
	const EDGE := Color(0.02, 0.01, 0.05)
	const LEGEND: float = 0.875 # quanto da tela é desenho quando ele tem a faixa lisa
	var _art: Texture2D
	var _from: Vector3
	var _to: Vector3
	var _length: float
	var _floor: float = 1.0 # até onde vai o desenho; abaixo é a faixa lisa da legenda
	var _time: float = 0.0

	func _init(id: String) -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var data: Dictionary = Story.SCENES[id]
		_length = float(data.get("time", 14.0))
		if CutsceneView.has_art(id):
			_art = load(CutsceneView.DIR % id)
			_floor = float(data.get("floor", 1.0))
			_from = data.get("from", Vector3(0.5, 0.5, 1.0))
			_to = data.get("to", Vector3(0.5, 0.48, 1.08))
		else:
			_art = load("res://assets/story/act_%d.png" % (int(data["act"]) + 1))
			var at: Vector2 = data["at"]
			_from = Vector3(at.x - 0.03, at.y, 1.9)
			_to = Vector3(at.x + 0.02, at.y, 2.15)

	func _process(delta: float) -> void:
		if is_visible_in_tree() and _time < _length:
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var v: Vector3 = _from.lerp(_to, ease(minf(_time / _length, 1.0), 0.6))
		# A câmera anda só na parte desenhada: a faixa de baixo fica parada na tela
		var view := Vector2(size.x, size.y * (LEGEND if _floor < 1.0 else 1.0))
		var art: Vector2 = _art.get_size() * Vector2(1.0, _floor)
		var seen: Vector2 = view / (maxf(view.x / art.x, view.y / art.y) * v.z)
		var pos: Vector2 = (Vector2(v.x, v.y) * art - seen * 0.5).clamp(Vector2.ZERO, art - seen)
		draw_rect(Rect2(Vector2.ZERO, size), EDGE)
		draw_texture_rect_region(_art, Rect2(Vector2.ZERO, view), Rect2(pos, seen))
		# Escurece embaixo, onde fica a legenda
		var top: float = view.y * 0.7
		var low := Color(EDGE, 0.85 if _floor >= 1.0 else 1.0)
		draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(size.x, top), view, Vector2(0, view.y)]),
			PackedColorArray([Color(EDGE, 0), Color(EDGE, 0), low, low]))
