class_name PlayNotice
extends Control
## Aviso grande de carta ou poder: quem usou, a carta e em quem caiu, com os rostos. Quando
## uma carta é bloqueada ou devolvida, a animação mostra: ela vai até o alvo, bate no Escudo ou
## no Espelho e, com o Espelho, volta para quem jogou. Vermelho = pegou em você; verde = você se
## livrou. Não segura o clique: dá para mirar com ele na tela.
##
## Jogada: {"id", "by", "to", "how", "hit", "count", "extra", "extra_on", "taken"}, como em
## `MatchState.last_play`. "extra_on" diz em quem caiu cada carta do Baralho Maluco e, em "how",
## "stolen" é a carta escolhida com a Mão Leve.

signal finished
## Abriu na tela: é a hora das animações da jogada.
signal opened(play: Dictionary)

enum Tone { NEUTRAL, BAD, GOOD }

const FACE: float = 96.0
const EXTRA_CARD: float = 92.0 # as do Baralho Maluco
const CARD: float = 104.0
const GAP: float = 118.0 # entre a carta parada no meio e cada rosto
const GUARD: float = 108.0 # o Escudo ou o Espelho, na frente do rosto
const LANE_H: float = 164.0
const HOLD: float = 1.7
const HOLD_GUARD: float = 3.2 # bloqueio e devolução: mais coisa para entender
const MIN_SEEN: float = 1.0 # interrompido antes disso, o aviso volta depois

## O que as cartas de atrapalhar fazem com quem levou.
const LANDED: Dictionary = {
	"black_hole": "%s, as bolas são puxadas para o meio.",
	"blocked_pocket": "%s, uma caçapa fica fechada.",
	"bribed_referee": "%s, errar vira falta.",
	"explosive_ball": "%s, tem uma bola armada: não toque nela.",
	"hiccup": "%s, a força sai diferente da escolhida.",
	"inverted_cue": "%s, a mira anda ao contrário.",
	"shaky_hand": "%s, a mira balança.",
	"one_eye": "%s, metade da tela some.",
	"sticky_ball": "%s, a branca gruda na primeira bola.",
}

var _panel: PanelContainer
var _box: StyleBoxFlat
var _title: Label
var _note: Label
var _lane: Control
var _faces: Array[_Face] = []
var _card: Control
var _guard: Control
var _extras: HBoxContainer
var _flash: Panel
var _tween: Tween
var _flash_tween: Tween
var _shown_at: int = 0
var _now: Dictionary = {} # o aviso na tela: {"play", "players", "me"}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_PAUSABLE
	visible = false


func _ready() -> void:
	_flash = Panel.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.modulate.a = 0.0
	add_child(_flash)
	_panel = UiKit.panel(UiKit.PANEL_DARK, 18, 16)
	_box = _panel.get_theme_stylebox("panel") as StyleBoxFlat
	_box.set_border_width_all(4)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	_title = UiKit.label("", UiKit.H1)
	_title.add_theme_font_override("font", UiKit.font(800))
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_title)
	_lane = Control.new()
	_lane.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_lane.draw.connect(_draw_lane)
	col.add_child(_lane)
	for i: int in 2:
		var f := _Face.new()
		_lane.add_child(f)
		_faces.append(f)
	_extras = HBoxContainer.new()
	_extras.alignment = BoxContainer.ALIGNMENT_CENTER
	_extras.add_theme_constant_override("separation", 22)
	col.add_child(_extras)
	_note = UiKit.label("", UiKit.H3)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_note)
	_let_through(self)


func _let_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in c.get_children():
		if child is Control:
			_let_through(child as Control)


# --- o que dizer ------------------------------------------------------------------

## O texto do aviso para quem é o jogador `me` (-1 = dois no mesmo aparelho: ninguém é "você").
## {"title", "note", "tone"}
static func describe(p: Dictionary, names: Array[String], me: int) -> Dictionary:
	var card: CardData = CardLibrary.get_card(String(p["id"]))
	var by: int = int(p["by"])
	var to: int = int(p.get("to", -1))
	var how: String = p.get("how", "")
	var you_by: bool = by == me
	var you_to: bool = to == me and to >= 0
	var who: String = names[by]
	var whom: String = "você" if you_to else names[to] if to >= 0 else ""
	var back: String = "você" if you_by else who
	var out: Dictionary = {"title": "", "note": "", "tone": Tone.NEUTRAL}
	match how:
		"blocked":
			out["title"] = "O Escudo de Giz te protegeu!" if you_to else "%s bloqueou a carta!" % whom
			out["note"] = "O Escudo de Giz parou %s, de %s." % [card.title, who]
			if you_by:
				out["note"] = "%s tinha um Escudo de Giz: %s não fez efeito." % [whom, card.title]
			elif you_to:
				out["note"] = "%s %s, e não conseguiu." % [who, _tried(card)]
				if int(p.get("count", 0)) > 0:
					out["note"] += "\nVocê ficou com %d de giz." % int(p["count"])
			out["tone"] = Tone.GOOD if you_to else Tone.BAD if you_by else Tone.NEUTRAL
		"reflected":
			out["title"] = "O Espelho te protegeu!" if you_to else "%s inverteu a jogada!" % whom
			if card.effect is StealEffect and bool(p.get("hit", true)) and (you_to or you_by):
				out["note"] = "%s tentou roubar uma carta sua. Agora é você que rouba!" % who if you_to else "%s tinha um Espelho: agora quem perde uma carta é você." % whom
			else:
				# Primeiro o que houve, embaixo no que deu: a mesa muda longe daqui, e o aviso é quem explica
				out["note"] = "%s %s, e a carta voltou.\n" % [who, _tried(card)] if you_to else "%s voltou no Espelho.\n" % card.title
				out["note"] += _result(card, p, back, you_by)
			out["tone"] = Tone.GOOD if you_to else Tone.BAD if you_by else Tone.NEUTRAL
		"stolen":
			out["title"] = "Você roubou uma carta!" if you_by else "%s roubou uma carta!" % who
			out["note"] = "%s era de %s e agora é %s." % [card.title, "você" if you_to else whom, "sua" if you_by else "de " + who]
			out["tone"] = Tone.BAD if you_to else Tone.GOOD if you_by else Tone.NEUTRAL
		_:
			var what: String = "usou o poder" if CardLibrary.is_power(card.id) else "usou"
			out["title"] = "%s %s" % ["Você" if you_by else who, what]
			if to >= 0:
				out["title"] += " em %s!" % whom
				out["tone"] = Tone.BAD if you_to else Tone.NEUTRAL
				if you_to:
					out["note"] = "%s pegou em você." % card.title
				else:
					out["note"] = "%s pegou em %s." % [card.title, whom]
				if int(p.get("count", -1)) >= 0:
					out["note"] = _result(card, p, whom, you_to)
			else:
				out["title"] += " " + card.title if not CardLibrary.is_power(card.id) else ": " + card.title
	var taken: Array[String] = _titles(p.get("taken", []))
	if not taken.is_empty():
		var thief: int = to if how == "reflected" else by
		var loser: int = by if how == "reflected" else to
		out["note"] = "%s %s de %s: %s." % ["Você levou" if thief == me else names[thief] + " levou", "uma carta" if taken.size() == 1 else "%d cartas" % taken.size(),
			"você" if loser == me else names[loser], ", ".join(taken)]
		if how == "" and you_to:
			out["title"] = "%s roubou a sua carta!" % who if taken.size() == 1 else "%s roubou as suas cartas!" % who
	return out


## No que a carta deu em `who`, que levou o efeito (`you`: é quem está lendo).
static func _result(card: CardData, p: Dictionary, who: String, you: bool) -> String:
	var hit: bool = bool(p.get("hit", true))
	var count: int = int(p.get("count", -1))
	var name: String = "Você" if you else who
	if card.effect is ReviveEffect:
		if not hit:
			return "%s não tinha bola encaçapada para voltar." % name
		if count > 0:
			var whose: String = ("sua" if count == 1 else "suas") if you else "de " + who
			return "%d %s %s %s para a mesa." % [count, "bola" if count == 1 else "bolas", whose, "voltou" if count == 1 else "voltaram"]
	elif card.effect is TaxEffect:
		if not hit:
			return "%s não tinha giz para perder." % name
		if count > 0:
			return "%s perdeu %d de giz." % [name, count]
	elif card.effect is StealEffect:
		if not hit:
			return "%s não tinha carta para perder." % name
	elif not hit:
		return "Não teve efeito em %s." % who
	elif LANDED.has(card.id):
		return LANDED[card.id] % ("Na sua próxima tacada" if you else "Na próxima tacada de " + who)
	return "Quem pegou o efeito foi %s." % who


## O que tentaram fazer com você.
static func _tried(card: CardData) -> String:
	if card.effect is StealEffect:
		return "tentou roubar uma carta sua"
	if card.effect is TaxEffect:
		return "tentou tirar o seu giz"
	return "jogou %s em você" % card.title


static func _titles(ids: Array) -> Array[String]:
	var out: Array[String] = []
	for id: Variant in ids:
		out.append(CardLibrary.get_card(String(id)).title)
	return out


# --- na tela ----------------------------------------------------------------------

## `players`: [{"name", "look", "side"}] de todos, na ordem da mesa.
func open(play: Dictionary, players: Array[Dictionary], me: int) -> void:
	_stop()
	_now = {"play": play, "players": players, "me": me}
	_shown_at = Time.get_ticks_msec()
	var names: Array[String] = []
	for p: Dictionary in players:
		names.append(p["name"])
	var words: Dictionary = describe(play, names, me)
	var how: String = play.get("how", "")
	var by: int = int(play["by"])
	var to: int = int(play.get("to", -1))
	var color: Color = [UiKit.ORANGE, UiKit.ERROR, UiKit.SUCCESS][words["tone"]]
	_box.border_color = color
	_box.bg_color = UiKit.PANEL.lerp(color, 0.0 if words["tone"] == Tone.NEUTRAL else 0.14)
	_title.text = words["title"]
	_title.add_theme_font_size_override("font_size", UiKit.H1 if _title.text.length() <= 30 else UiKit.H2)
	_title.add_theme_color_override("font_color", UiKit.YELLOW if words["tone"] == Tone.NEUTRAL else color.lightened(0.45))
	_note.text = words["note"]
	_note.visible = _note.text != ""
	_build_extras(play, names, me)
	_build_lane(play, players, me, by, to)
	_panel.reset_size()
	_panel.position = Vector2((size.x - _panel.size.x) * 0.5, clampf((size.y - _panel.size.y) * 0.5 - 24.0, 100.0, 220.0))
	_panel.pivot_offset = _panel.size * 0.5
	visible = true
	_panel.scale = Vector2.ONE * 0.6
	_panel.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_panel, "modulate:a", 1.0, 0.12)
	_tween.parallel().tween_property(_panel, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if to >= 0:
		_animate_lane(play, how, words["tone"])
	_tween.tween_interval((HOLD_GUARD if how in ["blocked", "reflected"] else HOLD) + 0.4 * (play.get("extra", []) as Array).size())
	_tween.tween_property(_panel, "modulate:a", 0.0, 0.25)
	_tween.tween_callback(close)
	if words["tone"] == Tone.BAD and how == "stolen":
		_flash_edges()
	opened.emit(play)


## Baralho Maluco: as cartas que saíram, com o nome de quem pegou cada uma.
func _build_extras(play: Dictionary, names: Array[String], me: int) -> void:
	UiKit.clear(_extras)
	var extra: Array = play.get("extra", [])
	var on: Array = play.get("extra_on", [])
	_extras.visible = not extra.is_empty()
	for i: int in extra.size():
		var card: CardData = CardLibrary.get_card(String(extra[i]))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		_extras.add_child(col)
		var view := CardView.new(card.id, EXTRA_CARD, false) # sempre no formato de carta, com a cor da raridade
		view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(view)
		var who: int = int(on[i]) if i < on.size() else -1
		var l := UiKit.label("em todos" if who < 0 else "em você" if who == me else "em " + names[who], UiKit.BODY,
			UiKit.ERROR.lightened(0.35) if who == me and card.is_attack() else UiKit.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	_let_through(_extras)


## Rosto de quem usou, a carta no meio e, se caiu em alguém, o rosto dele do outro lado.
func _build_lane(play: Dictionary, players: Array[Dictionary], me: int, by: int, to: int) -> void:
	var duo: bool = to >= 0
	# Baralho Maluco sem alvo: o título já diz quem usou, e a lista sozinha não tapa a mira
	_lane.visible = duo or (play.get("extra", []) as Array).is_empty()
	_lane.custom_minimum_size = Vector2(FACE * 2.0 + GAP * 2.0 + CARD if duo else FACE + GAP + CARD, LANE_H)
	_faces[0].setup(players[by], by == me)
	_faces[0].position = Vector2.ZERO
	_faces[1].visible = duo
	if duo:
		_faces[1].setup(players[to], to == me)
		_faces[1].position = Vector2(_lane.custom_minimum_size.x - FACE, 0)
	for old: Control in [_card, _guard]:
		if old != null:
			old.queue_free()
	_guard = null
	_card = CardView.new(play["id"], CARD)
	_lane.add_child(_card)
	_card.size = _card.custom_minimum_size
	_card.position = _card_spot(0.5)
	_card.pivot_offset = _card.size * 0.5
	_card.focus_mode = Control.FOCUS_NONE
	var how: String = play.get("how", "")
	if how in ["blocked", "reflected"]:
		_guard = CardView.art_view("chalk_shield" if how == "blocked" else "mirror", GUARD)
		_lane.add_child(_guard)
		_guard.size = Vector2(GUARD, GUARD)
		_guard.pivot_offset = _guard.size * 0.5
		_guard.position = Vector2(_faces[1].position.x - 74.0, -4.0)
		_guard.scale = Vector2.ZERO
	_let_through(_lane)
	_lane.queue_redraw()


## Lugar da carta no caminho: 0 = em quem usou, 1 = em quem ia levar.
func _card_spot(k: float) -> Vector2:
	var w: float = _lane.custom_minimum_size.x
	if not _faces[1].visible:
		return Vector2(w - CARD, 0.0)
	return Vector2(lerpf(FACE + 4.0, w - FACE - CARD - 4.0, k), 0.0)


func _animate_lane(play: Dictionary, how: String, tone: int) -> void:
	var from: Control = _faces[0]
	var target: Control = _faces[1]
	_card.position = _card_spot(0.0)
	var goal: float = 0.72 if how in ["blocked", "reflected"] else 0.5
	_tween.tween_property(_card, "position", _card_spot(goal), 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	match how:
		"blocked":
			_tween.parallel().tween_property(_guard, "scale", Vector2.ONE, 0.25).set_delay(0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			_tween.tween_callback(_clash.bind(tone))
			_tween.tween_property(_card, "position", _card_spot(0.5) + Vector2(0, 8), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			_tween.parallel().tween_property(_card, "rotation", deg_to_rad(-14.0), 0.22)
			_tween.parallel().tween_property(_card, "modulate", Color(0.45, 0.45, 0.5), 0.22)
			_tween.tween_callback(_faces[1].mark.bind("Protegido!", UiKit.SUCCESS))
		"reflected":
			_tween.parallel().tween_property(_guard, "scale", Vector2.ONE, 0.25).set_delay(0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			_tween.tween_callback(_clash.bind(tone))
			_tween.tween_callback(_faces[1].mark.bind("Protegido!", UiKit.SUCCESS))
			_tween.tween_interval(0.35)
			_tween.tween_property(_card, "position", _card_spot(0.0), 0.45).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
			if bool(play.get("hit", true)):
				_tween.tween_callback(_hit.bind(from, tone == Tone.BAD))
		"stolen":
			# A carta sai de quem perdeu e vai para quem roubou
			_card.position = _card_spot(1.0)
			_tween.kill()
			_tween = create_tween()
			_tween.tween_property(_panel, "modulate:a", 1.0, 0.12)
			_tween.parallel().tween_property(_panel, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
			_tween.tween_property(_card, "position", _card_spot(0.0), 0.6).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
			_tween.tween_callback(_faces[1].mark.bind("Perdeu", UiKit.ERROR))
		_:
			_tween.tween_callback(_hit.bind(target, tone == Tone.BAD))


## O efeito pegou em alguém: o rosto treme e ganha a marca. Em você, a borda da tela pisca.
func _hit(face: _Face, me: bool) -> void:
	face.mark("Pegou", UiKit.ERROR)
	face.shake()
	if me:
		_flash_edges()


## A carta bateu na defesa: ela cresce, solta um anel de luz e, se foi você que se livrou, a borda da
## tela pisca em verde.
func _clash(tone: int) -> void:
	_guard.create_tween().tween_property(_guard, "scale", Vector2.ONE, 0.45).from(Vector2.ONE * 1.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	var ring := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = UiKit.SUCCESS.lightened(0.5)
	sb.set_border_width_all(8)
	sb.set_corner_radius_all(int(GUARD))
	ring.add_theme_stylebox_override("panel", sb)
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.size = _guard.size
	ring.position = _guard.position
	ring.pivot_offset = ring.size * 0.5
	_lane.add_child(ring)
	var tw := ring.create_tween().set_parallel()
	tw.tween_property(ring, "scale", Vector2.ONE * 2.6, 0.55).from(Vector2.ONE * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(ring.queue_free)
	if tone == Tone.GOOD:
		_flash_edges(UiKit.SUCCESS)


func _flash_edges(color: Color = UiKit.ERROR) -> void:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = Color(color, 0.75)
	sb.set_border_width_all(26)
	sb.border_blend = true
	_flash.add_theme_stylebox_override("panel", sb)
	_flash.modulate.a = 1.0
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_IN)


## A seta do caminho, por baixo da carta. Com o Espelho, ela aponta de volta.
func _draw_lane() -> void:
	if _now.is_empty() or not _faces[1].visible:
		return
	var back: bool = _now["play"].get("how", "") in ["reflected", "stolen"]
	var y: float = FACE * 0.5
	var a := Vector2(FACE + 8.0, y)
	var b := Vector2(_lane.size.x - FACE - 8.0, y)
	var color: Color = Color(_box.border_color, 0.8)
	_lane.draw_line(a, b, color, 6.0, true)
	var tip: Vector2 = a if back else b
	var way: float = -1.0 if back else 1.0
	_lane.draw_colored_polygon(PackedVector2Array([tip + Vector2(6.0 * way, 0), tip + Vector2(-16.0 * way, -14), tip + Vector2(-16.0 * way, 14)]), _box.border_color)


## Outra coisa precisa da tela. Devolve o aviso, se ainda não deu tempo de ler, para mostrar depois.
func interrupt() -> Dictionary:
	if not visible:
		return {}
	var unread: Dictionary = _now if Time.get_ticks_msec() - _shown_at < MIN_SEEN * 1000.0 else {}
	_stop()
	return unread


func _stop() -> void:
	if _tween:
		_tween.kill()
		_tween = null
	if _flash_tween:
		_flash_tween.kill()
		_flash_tween = null
	_flash.modulate.a = 0.0
	visible = false


func close() -> void:
	if visible:
		_stop()
		finished.emit()


## Rosto com o nome embaixo e, depois da batida, a marca do que aconteceu.
class _Face extends Control:
	var _portrait: Portrait
	var _name: Label
	var _mark: PanelContainer
	var _look: Dictionary = {}
	var _ring: Color = UiKit.ORANGE

	func _init() -> void:
		size = Vector2(FACE, LANE_H)
		custom_minimum_size = size

	func _ready() -> void:
		_portrait = Portrait.new(int(FACE))
		_portrait.size = Vector2(FACE, FACE)
		add_child(_portrait)
		_name = UiKit.label("", UiKit.H3)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.clip_text = true
		_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_name.position = Vector2(-24, FACE + 20.0)
		_name.size = Vector2(FACE + 48.0, 28)
		add_child(_name)

	func setup(player: Dictionary, me: bool) -> void:
		if _mark != null:
			_mark.queue_free()
			_mark = null
		position.y = 0.0
		_ring = UiKit.ORANGE if int(player["side"]) == 0 else UiKit.BLUE.lightened(0.2)
		_name.text = "Você" if me else String(player["name"])
		_name.add_theme_color_override("font_color", UiKit.YELLOW if me else UiKit.TEXT)
		if player["look"] != _look:
			_look = player["look"]
			_portrait.set_look(_look)
		queue_redraw()

	func mark(text: String, color: Color) -> void:
		_mark = PanelContainer.new()
		var sb := UiKit.flat(color.darkened(0.3), 9)
		sb.content_margin_left = 9
		sb.content_margin_right = 9
		sb.content_margin_top = 1
		sb.content_margin_bottom = 2
		_mark.add_theme_stylebox_override("panel", sb)
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mark.add_child(UiKit.label(text, UiKit.BODY))
		add_child(_mark)
		_mark.reset_size()
		_mark.position = Vector2((FACE - _mark.size.x) * 0.5, FACE - 8.0)
		_mark.pivot_offset = _mark.size * 0.5
		_mark.scale = Vector2.ONE * 1.6
		_mark.create_tween().tween_property(_mark, "scale", Vector2.ONE, 0.18)
		_ring = color
		queue_redraw()

	func shake() -> void:
		var x: float = position.x
		var tw := create_tween()
		for step: float in [9.0, -8.0, 6.0, -4.0, 0.0]:
			tw.tween_property(self, "position:x", x + step, 0.05)

	func _draw() -> void:
		draw_style_box(_ring_box(), Rect2(-3, -3, FACE + 6, FACE + 6))

	func _ring_box() -> StyleBoxFlat:
		var sb := UiKit.flat(UiKit.PANEL_LIGHT, 16)
		sb.border_color = _ring
		sb.set_border_width_all(4)
		return sb
