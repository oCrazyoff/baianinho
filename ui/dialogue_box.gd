class_name DialogueBox
extends Control
## Conversa no estilo RPG: os dois personagens em cima da caixa e o texto saindo letra por
## letra, com um som curto de fala. Clique, toque, Espaço ou Enter: escreve mais rápido e,
## com a fala completa, passa para a próxima. Só mostra e emite `finished`.
## Uma fala com terceiro item, [quem, texto, cena], troca o desenho de trás (CutsceneView).

signal finished

const SPEED: float = 34.0 # letras por segundo
const FAST: float = 5.0 # quantas vezes mais rápido depois do clique
const PAUSES: Dictionary = {".": 0.22, "!": 0.22, "?": 0.22, ",": 0.1, ":": 0.12}
const SYLLABLE: float = 0.095 # segundos entre duas sílabas da voz, no ritmo 1
const ACCENTS: Dictionary = {"á": "a", "à": "a", "â": "a", "ã": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ü": "u", "y": "i"}
const FACE: int = 250
const BOX_H: float = 184.0
const BOX_W: float = 1080.0
const SCENE_BOX_H: float = 132.0 # legenda mais baixa, para não tapar a cena

var audio: GameAudio
var cutscene: CutsceneView # opcional: sem ela, só a conversa
var _lines: Array = []
var _at: int = 0
var _profile: PlayerProfile
var _faces: Array[Control] = [] # você à esquerda, o outro à direita
var _right_id: String = ""
var _shade: ColorRect
var _box: PanelContainer
var _box_h: float = BOX_H
var _name_box: PanelContainer
var _name: Label
var _text: Label
var _next: Label
var _wait: float = 0.0
var _fast: bool = false
var _time: float = 0.0
var _voice: Array = []
var _spoke: float = 0.0 # quando saiu a última sílaba


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func _ready() -> void:
	var shade := ColorRect.new()
	_shade = shade
	shade.color = Color(UiKit.VEIL, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	for side: int in 2:
		var spot := Control.new()
		spot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		spot.size = Vector2(FACE, FACE)
		spot.position = Vector2(-BOX_W * 0.5 + 40.0 if side == 0 else BOX_W * 0.5 - 40.0 - FACE, -BOX_H - 24.0 - FACE)
		spot.pivot_offset = Vector2(FACE * 0.5, FACE)
		spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(spot)
		_faces.append(spot)
	var box := UiKit.panel(UiKit.PANEL, 14, 26)
	_box = box
	(box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UiKit.EDGE.lightened(0.45)
	(box.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(3)
	box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_left = -BOX_W * 0.5
	box.offset_right = BOX_W * 0.5
	box.offset_top = -BOX_H - 24.0
	box.offset_bottom = -24.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	_text = UiKit.text("", UiKit.H2, BOX_W - 60.0)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING # a palavra já nasce na linha certa
	box.add_child(_text)
	_name_box = UiKit.panel(UiKit.PANEL, 14, 8)
	_name_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name_box)
	_name = UiKit.label("", UiKit.H3, UiKit.YELLOW)
	_name_box.add_child(_name)
	_next = UiKit.label("▼", UiKit.H2, UiKit.YELLOW)
	_next.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	add_child(_next)
	var skip := UiKit.paint(UiKit.button("Pular", skip_all, Vector2(110, 48)), UiKit.GRAY)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.focus_mode = Control.FOCUS_NONE
	skip.offset_left = -134
	skip.offset_right = -24
	skip.offset_top = 20
	skip.offset_bottom = 68
	add_child(skip)


## `lines`: falas [quem, texto], como em Story. `rival` é quem aparece à direita desde o começo.
func open(lines: Array, rival: String, profile: PlayerProfile) -> void:
	_lines = lines
	_profile = profile
	_right_id = rival
	_set_face(0, Story.YOU)
	_set_face(1, rival)
	_wear_scene("", true)
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	_show_line(0)


func skip_all() -> void:
	if visible:
		visible = false
		if cutscene != null:
			cutscene.close()
		finished.emit()


## Mostra a cena `id` atrás da conversa ("" = volta para a mesa). Com o desenho pronto, quem fala
## já está nele: os retratos saem e a caixa vira uma legenda.
func _wear_scene(id: String, at_once: bool = false) -> void:
	if cutscene == null:
		return
	cutscene.show_scene(id)
	var drawn: bool = id != "" and CutsceneView.has_art(id)
	for f: Control in _faces:
		f.visible = not drawn
	_box_h = SCENE_BOX_H if drawn else BOX_H
	_box.offset_top = -_box_h - 24.0
	var dark: float = 0.0 if id != "" else 1.0
	if at_once:
		_shade.modulate.a = dark
	else:
		create_tween().tween_property(_shade, "modulate:a", dark, 0.4)


func _set_right(id: String) -> void:
	if id != _right_id:
		_right_id = id
		_set_face(1, id)


func _set_face(side: int, id: String) -> void:
	UiKit.clear(_faces[side])
	if id == "":
		return # narração: ninguém do outro lado
	var path: String = "res://assets/story/%s.png" % id
	if ResourceLoader.exists(path):
		var r := TextureRect.new()
		r.texture = load(path)
		r.size = Vector2(FACE, FACE)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_faces[side].add_child(r)
		return
	var p := Portrait.new(FACE)
	_faces[side].add_child(p)
	p.set_look(_profile.look() if id == Story.YOU else Story.look_of(id, _profile.character))


func _show_line(i: int) -> void:
	_at = i
	_fast = false
	_wait = 0.15
	if (_lines[i] as Array).size() > 2:
		_wear_scene(_lines[i][2], i == 0)
	var who: String = _lines[i][0]
	_voice = Story.voice_of(who)
	_spoke = 0.0
	_text.text = _lines[i][1]
	_text.visible_characters = 0
	if who != "" and who != Story.YOU:
		_set_right(who)
	_name_box.visible = who != ""
	if who != "":
		_name.text = _profile.name if who == Story.YOU else String(Story.PEOPLE[who]["name"])
		_name_box.reset_size()
		var left: bool = who == Story.YOU
		_name_box.position = Vector2(size.x * 0.5 + (-BOX_W * 0.5 + 24.0 if left else BOX_W * 0.5 - 24.0 - _name_box.size.x), size.y - _box_h - 48.0)
	for side: int in 2:
		var on: bool = who == (Story.YOU if side == 0 else _right_id)
		var tw := create_tween().set_parallel()
		tw.tween_property(_faces[side], "modulate", Color.WHITE if on else Color(0.38, 0.36, 0.48), 0.15)
		tw.tween_property(_faces[side], "scale", Vector2.ONE * (1.06 if on else 0.94), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _is_done() -> bool:
	return _text.visible_characters >= _text.text.length()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_next.visible = _is_done()
	_next.position = Vector2(size.x * 0.5 + BOX_W * 0.5 - 52.0, size.y - 72.0 + sin(_time * 6.0) * 4.0)
	_wait -= delta * (FAST if _fast else 1.0)
	while _wait <= 0.0 and not _is_done():
		var c: String = _text.text[_text.visible_characters]
		_text.visible_characters += 1
		_wait += (1.0 / SPEED + float(PAUSES.get(c, 0.0))) / float(_voice[2])
		_speak(_text.visible_characters - 1)


## A voz segue o texto: cada vogal escrita toca a mesma vogal na voz de quem fala. Encontros de
## vogais e o texto acelerado viram uma sílaba só.
func _speak(at: int) -> void:
	var vowel: int = vowel_at(_text.text, at)
	if audio == null or vowel < 0 or _time - _spoke < SYLLABLE / float(_voice[2]):
		return
	_spoke = _time
	audio.talk(_voice, vowel, tune_at(_text.text, at))


## Lugar em GameAudio.VOWELS da letra `at`, ou -1 se não for vogal.
static func vowel_at(text: String, at: int) -> int:
	var c: String = text[at].to_lower()
	return GameAudio.VOWELS.find(ACCENTS.get(c, c))


## Melodia da frase: desce aos poucos e termina mais grave; na pergunta, o fim sobe.
static func tune_at(text: String, at: int) -> float:
	var from: int = at
	while from > 0 and not text[from - 1] in ".!?":
		from -= 1
	var to: int = at
	while to < text.length() - 1 and not text[to] in ".!?":
		to += 1
	var k: float = float(at - from) / maxf(float(to - from), 1.0)
	if text[to] == "?" and to - at <= 7:
		return 1.18
	return lerpf(1.07, 0.93, k) + (0.05 if text[to] == "!" else 0.0)


func _advance() -> void:
	if not _is_done():
		_fast = true
	elif _at + 1 < _lines.size():
		_show_line(_at + 1)
	else:
		skip_all()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _unhandled_key_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_pressed() and not event.is_echo() and (event as InputEventKey).keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_advance()
