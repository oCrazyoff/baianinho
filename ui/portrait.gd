class_name Portrait
extends SubViewportContainer
## Retrato 3D do rosto de um personagem (mundo próprio, fundo transparente).

var _viewport: SubViewport
var _char: ChibiCharacter
var _size: int = 96
var _full_body: bool = false


func _init(p_size: int = 96, p_full_body: bool = false) -> void:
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
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.position = Vector3(0, 0.58, 2.9) if _full_body else Vector3(0, 0.9, 1.05)
	_viewport.add_child(cam)
	cam.look_at(Vector3(0, 0.54, 0) if _full_body else Vector3(0, 0.84, 0))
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


func set_look(look: Dictionary) -> void:
	if _char == null:
		await ready
	_char.look = look
	_char.rebuild()
