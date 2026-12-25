class_name AwardNotice
extends Control
## Aviso de reputação que subiu ou de conquista nova: um card que desce do alto da tela, um de cada vez.
## Só avisa: não segura a partida nem o clique. Muitas de uma vez (quem já jogava antes de elas existirem)
## viram um card só, que manda olhar o perfil.

const TOP: float = 18.0
const SHOW: float = 2.8
const MOVE: float = 0.35
const MANY: int = 3

var audio: GameAudio
var _queue: Array[Dictionary] = []
var _busy: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `awards` como em `Titles.collect`.
func tell(awards: Array[Dictionary]) -> void:
	var won: Array[Dictionary] = awards.filter(func(a: Dictionary) -> bool: return a["kind"] == "achievement")
	for a: Dictionary in awards:
		if a["kind"] == "reputation":
			_queue.append({"icon": "crown", "head": "Sua reputação subiu", "name": a["name"], "note": "Título novo no seu perfil"})
		elif won.size() <= MANY:
			_queue.append({"icon": "trophy", "head": "Conquista nova", "name": a["name"], "note": "Título: %s" % a["title"]})
	if won.size() > MANY:
		_queue.append({"icon": "trophy", "head": "Pelo que você já jogou", "name": "%d conquistas" % won.size(), "note": "Veja os títulos no seu perfil"})
	if not _busy:
		_show_next()


## Abriu o perfil: já está vendo tudo lá, e o card taparia as abas.
func clear() -> void:
	_queue.clear()
	UiKit.clear(self)
	_busy = false


func _show_next() -> void:
	_busy = not _queue.is_empty()
	if not _busy:
		return
	var card := _build(_queue.pop_front())
	add_child(card)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	var tall: float = card.get_combined_minimum_size().y
	card.offset_top = -tall - TOP
	card.modulate.a = 0.0
	if audio != null:
		audio.play("chips", 0.8)
	var tw := card.create_tween()
	tw.tween_property(card, "offset_top", TOP, MOVE).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(card, "modulate:a", 1.0, MOVE * 0.5)
	tw.tween_interval(SHOW)
	tw.tween_property(card, "modulate:a", 0.0, MOVE)
	tw.tween_callback(func() -> void:
		card.queue_free()
		_show_next())


func _build(a: Dictionary) -> Control:
	var p := UiKit.panel(UiKit.PANEL_DARK, 14, 12)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.ORANGE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 14)
	p.add_child(row)
	var icon := GameIcon.new(a["icon"], GameIcon.GOLD)
	icon.custom_minimum_size = Vector2(60, 60)
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(UiKit.label(a["head"], UiKit.BODY, UiKit.SOFT))
	col.add_child(UiKit.label(a["name"], UiKit.H2, UiKit.YELLOW))
	col.add_child(UiKit.label(a["note"], UiKit.BODY))
	return p
