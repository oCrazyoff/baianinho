class_name UpdateNotice
extends Control
## Aviso de versão nova, por cima do menu e da sala. Só mostra e emite sinais; quem confere a
## versão e atualiza é o UpdateCheck.

signal update_requested

const REMIND_AFTER: float = 600.0 # escolheu "Depois": pergunta de novo em 10 minutos

var _title: Label
var _note: Label
var _bar: ProgressBar
var _buttons: HBoxContainer
var _update: Button
var _version: String = ""
var _snooze: float = 0.0
var _busy: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var w := UiKit.window(0.6, 16)
	add_child(w["dim"])
	(w["dim"] as Control).visible = true
	var box: VBoxContainer = w["box"]
	_title = _line(box, 30, UiKit.YELLOW)
	_note = _line(box, 19, UiKit.SOFT)
	_note.custom_minimum_size.x = 540
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 22)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	box.add_child(_bar)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 16)
	box.add_child(_buttons)
	_buttons.add_child(UiKit.paint(UiKit.button("Depois", later, Vector2(180, 64)), UiKit.GRAY))
	_update = UiKit.primary(UiKit.button("Atualizar", func() -> void: update_requested.emit(), Vector2(280, 64)))
	_buttons.add_child(_update)


func _line(box: Control, font_size: int, color: Color) -> Label:
	var l := UiKit.label("", font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	return l


func set_version(version: String) -> void:
	if version != _version:
		_version = version
		_snooze = 0.0


## Chamado a cada quadro. `allowed`: a pessoa está no menu ou na sala.
func refresh(allowed: bool, in_room: bool, progress: float, delta: float) -> void:
	_snooze = maxf(_snooze - delta, 0.0)
	visible = allowed and _version != "" and (_snooze <= 0.0 or _busy)
	if not visible:
		return
	_title.text = "Saiu a versão %s!" % _version
	_bar.visible = _busy
	_bar.value = progress
	_buttons.visible = not _busy
	if _busy:
		_note.text = "Baixando a atualização..."
	elif _note.text == "" or not _note.text.begins_with("Não deu"):
		_note.text = "Você está na %s. Seu progresso continua salvo%s." % [UpdateCheck.current(), " e você volta para esta sala" if in_room and OS.has_feature("web") else ""]


func set_busy(busy: bool) -> void:
	_busy = busy
	_note.text = ""


func show_error() -> void:
	set_busy(false)
	_note.text = "Não deu para baixar. Confira a internet e tente de novo."


func is_busy() -> bool:
	return _busy


func later() -> void:
	if not _busy:
		_snooze = REMIND_AFTER
		_note.text = ""
		visible = false
