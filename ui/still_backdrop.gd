class_name StillBackdrop
extends TextureRect
## Uma foto do que está na tela, para uma janela grande abrir por cima sem o jogo continuar desenhando o cenário 3D
## atrás dela, que é o que mais pesa. Ponha logo antes da janela e chame `freeze` ao abrir e `thaw` ao fechar.
## A foto é copiada dentro da placa de vídeo, então não trava ao abrir.

static var _holders: Dictionary = {} ## quem pede o 3D desligado agora

var _camera: SubViewport
var _frozen: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	visible = false


func _exit_tree() -> void:
	thaw()


## Liga ou desliga o 3D da tela por conta de `who`. Só volta quando ninguém mais pede desligado.
static func hold_3d(who: Node, on: bool) -> void:
	if on:
		_holders[who.get_instance_id()] = true
	else:
		_holders.erase(who.get_instance_id())
	if who.is_inside_tree():
		who.get_tree().root.disable_3d = not _holders.is_empty()


func freeze() -> void:
	if _frozen or not is_inside_tree():
		return
	_frozen = true
	var window: Window = get_tree().root
	_camera = SubViewport.new()
	_camera.size = window.size
	_camera.disable_3d = true
	_camera.render_target_update_mode = SubViewport.UPDATE_ONCE
	var shot := TextureRect.new()
	shot.texture = window.get_texture() # o quadro anterior, ainda sem a janela
	shot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shot.size = Vector2(window.size)
	_camera.add_child(shot)
	add_child(_camera)
	texture = _camera.get_texture()
	visible = true
	await RenderingServer.frame_post_draw
	if _frozen and is_inside_tree(): # pode ter fechado neste meio-tempo
		shot.queue_free()
		hold_3d(self, true)


func thaw() -> void:
	if not _frozen:
		return
	_frozen = false
	visible = false
	texture = null
	_camera.queue_free()
	hold_3d(self, false)
