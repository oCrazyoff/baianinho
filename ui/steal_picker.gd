class_name StealPicker
extends Control
## Mão Leve: as cartas do inimigo, viradas para cima, para escolher qual roubar. A Carta na Manga usa a mesma tela para
## o resto do seu baralho. Clique, toque
## ou teclas 1 a 5. Não dá para cancelar: a mão dele já foi vista. Só mostra e emite sinais.

signal chosen(card_id: String)

var _mirror: Control # o Espelho te protegeu: por que você está escolhendo
var _title: Label
var _row: HBoxContainer
var _note: Label
var _ids: Array[String] = []
var _sent: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(UiKit.VEIL, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := UiKit.panel()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 34) # a coroa e a ponta das lendárias passam do retângulo da carta
	panel.add_child(box)
	_mirror = HBoxContainer.new()
	(_mirror as HBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	_mirror.add_theme_constant_override("separation", 12)
	box.add_child(_mirror)
	_mirror.add_child(CardView.art_view("mirror", 60))
	(_mirror.get_child(0) as Control).custom_minimum_size = Vector2(60, 60)
	_mirror.add_child(UiKit.label("", UiKit.H3, UiKit.SUCCESS.lightened(0.45)))
	_title = UiKit.label("", UiKit.H2, UiKit.YELLOW)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 26)
	box.add_child(_row)
	_note = UiKit.label("", UiKit.BODY, UiKit.SOFT)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_note)


## Pode chamar de novo com a mesma mão: só refaz se algo mudou. `mirrored`: foi `victim` quem tentou roubar.
func open(victim: String, ids: Array[String], mirrored: bool = false) -> void:
	if visible and ids == _ids:
		return
	_mirror.visible = mirrored
	(_mirror.get_child(1) as Label).text = "%s tentou roubar você, e o seu Espelho virou o jogo!" % victim
	_title.text = "Agora é você que rouba uma carta de %s" % victim if mirrored else "Cartas de %s" % victim
	_note.text = "Escolha a carta que você quer roubar"
	_deal(ids)


## O resto do próprio baralho.
func open_pile(ids: Array[String]) -> void:
	if visible and ids == _ids:
		return
	_mirror.visible = false
	_title.text = "O resto do seu baralho"
	_note.text = "Escolha a carta que vai para a sua mão"
	_deal(ids)


func _deal(ids: Array[String]) -> void:
	_ids = ids.duplicate()
	_sent = false
	UiKit.clear(_row)
	for id: String in ids:
		var v := CardView.new(id, 178.0)
		v.pressed.connect(_choose.bind(id))
		_row.add_child(v)
	visible = true


func close() -> void:
	visible = false


func _choose(id: String) -> void:
	if visible and not _sent:
		_sent = true
		chosen.emit(id)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var i: int = (event as InputEventKey).keycode - KEY_1
	if i >= 0 and i < 9:
		get_viewport().set_input_as_handled()
		if i < _ids.size():
			_choose(_ids[i])
