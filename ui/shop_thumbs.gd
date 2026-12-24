class_name ShopThumbs
extends Node
## Fotos dos itens da loja, tiradas do próprio modelo 3D: uma por vez, para não travar, e
## guardadas enquanto o jogo está aberto.

const AREA := Vector2i(288, 224)

static var _photos: Dictionary = {} # id -> Texture2D

var _queue: Array[Array] = [] # [item, TextureRect]
var _busy: bool = false


## Põe a foto do item em `into`, agora ou quando ficar pronta.
func fill(it: Dictionary, into: TextureRect) -> void:
	if _photos.has(it["id"]):
		into.texture = _photos[it["id"]]
		return
	_queue.append([it, into])
	if not _busy:
		_shoot_all()


## Esquece os pedidos de cartões que saíram da tela.
func cancel() -> void:
	_queue.clear()


func _shoot_all() -> void:
	_busy = true
	var stage := ShopStage.new(AREA)
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(stage)
	while not _queue.is_empty():
		var it: Dictionary = _queue[0][0]
		var into: Variant = _queue.pop_front()[1]
		if not _photos.has(it["id"]):
			stage.show_item(it, CharacterPresets.get_look(0))
			stage.frame_part(it, true)
			stage.turn_to((0.35 if it["type"] == ShopCatalog.PART else (0.2 if it["type"] == ShopStage.LOOK else 0.0)) + ShopCatalog.view_of(it))
			for i: int in 2: # o personagem assume a pose
				await get_tree().process_frame
			stage.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			var photo: Image = stage.get_texture().get_image()
			if photo == null:
				continue # sem tela (testes)
			_photos[it["id"]] = ImageTexture.create_from_image(photo)
		if is_instance_valid(into):
			var rect: TextureRect = into
			rect.texture = _photos[it["id"]]
			rect.self_modulate.a = 0.0
			rect.create_tween().tween_property(rect, "self_modulate:a", 1.0, 0.2)
	stage.queue_free()
	_busy = false
