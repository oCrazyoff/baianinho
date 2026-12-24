class_name Portrait
extends SubViewportContainer
## Retrato 3D do rosto de um personagem (mundo próprio, fundo transparente).

var _viewport: SubViewport
var _char: ChibiCharacter
var _size: int = 96
var _full_body: bool = false
## Corpo inteiro parado (de frente), leve como o rosto: vários na mesma tela.
var _still: bool = false
## Rosto pequeno se atualiza 15 vezes por segundo: cada retrato é uma cena 3D a mais.
const FACE_STEP: float = 1.0 / 15.0
var step: float = FACE_STEP ## de quanto em quanto tempo se refaz
var _wait: float = randf() * FACE_STEP
## Corpo inteiro que a pessoa gira arrastando (Personalizar, pedido do dono): começa de frente,
## fica onde ela deixou e não gira sozinho. Dois cliques voltam para a frente.
var drag_to_turn: bool = false:
	set(v):
		drag_to_turn = v
		mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = Control.CURSOR_DRAG if v else Control.CURSOR_ARROW


func _init(p_size: int = 96, p_full_body: bool = false, p_still: bool = false) -> void:
	_still = p_still
	_full_body = p_full_body
	_size = p_size
	custom_minimum_size = Vector2(p_size, p_size)
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.size = Vector2i(_size, _size)
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if _full_body and not _still else SubViewport.UPDATE_ONCE
	add_child(_viewport)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 0.6, 3.1) if _full_body else Vector3(0, 0.9, 1.7)
	_viewport.add_child(cam)
	cam.look_at(Vector3(0, 0.55, 0) if _full_body else Vector3(0, 0.82, 0))
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-30, 25, 0)
	_viewport.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.9)
	env.environment.ambient_light_energy = 0.7
	_viewport.add_child(env)
	_char = ChibiCharacter.new({})
	_viewport.add_child(_char)


## A imagem do rosto, para mostrar em outro lugar sem montar outra cena 3D.
func face_texture() -> Texture2D:
	return _viewport.get_texture()


## Corpo inteiro gira devagar, para ver o personagem de todos os lados.
func _process(delta: float) -> void:
	if _full_body and not _still:
		if is_visible_in_tree() and not drag_to_turn:
			_char.rotate_y(delta * 0.6)
	else:
		_wait -= delta
		if _wait <= 0.0 and is_visible_in_tree():
			_wait = step
			_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _gui_input(event: InputEvent) -> void:
	if not drag_to_turn or _char == null:
		return
	var m := event as InputEventMouseMotion
	if m != null and m.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_char.rotation.y += m.relative.x * 0.012
		accept_event()
	var b := event as InputEventMouseButton
	if b != null and b.double_click:
		create_tween().tween_property(_char, "rotation:y", 0.0, 0.25)
		accept_event()


func set_look(look: Dictionary) -> void:
	if _char == null:
		await ready
	_char.look = look
	_char.carry_cue = _full_body and not _still and (look.get("outfit", {}) as Dictionary).has("cue")
	_char.rebuild()
