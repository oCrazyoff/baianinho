class_name ShopPreview
extends SubViewportContainer
## Prévia grande de um item da loja: gira sozinha e, arrastando, para onde a pessoa quiser.

const SPEED: Dictionary = {ShopCatalog.CUE: 0.7, ShopCatalog.PART: 0.6, ShopCatalog.TABLE: 0.25}

var _stage: ShopStage
var _item: Dictionary = {}
var _angle: float = 0.0
var _rest: float = 0.0 # parada depois de arrastar


func _init(area: Vector2) -> void:
	custom_minimum_size = area
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage = ShopStage.new(Vector2i(area))
	add_child(_stage)


func show_item(it: Dictionary, look: Dictionary) -> void:
	_item = it
	_angle = ShopCatalog.view_of(it)
	_rest = 0.8
	_stage.show_item(it, look)
	_stage.frame_part(it, true)


func cheer() -> void:
	_stage.cheer()


func _process(delta: float) -> void:
	var on: bool = is_visible_in_tree() and not _item.is_empty()
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	_rest -= delta
	if _rest <= 0.0:
		_angle += delta * float(SPEED[_item["type"]])
	_stage.turn_to(_angle)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		_angle += (event as InputEventMouseMotion).relative.x * (-0.01 if _item.get("type", "") == ShopCatalog.TABLE else 0.01)
		_rest = 2.0
		accept_event()
