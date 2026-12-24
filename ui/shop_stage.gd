class_name ShopStage
extends SubViewport
## Palco 3D da loja: mostra um taco, uma peça vestida no personagem ou uma mesa. Serve para a
## prévia grande (ui/shop_preview.gd) e para as fotos dos cartões (ui/shop_thumbs.gd).

## Para onde a câmera olha e de que distância, conforme o lugar da peça no corpo.
const FRAMING: Dictionary = {
	"hat": [0.88, 1.75], "face": [0.82, 1.45], "neck": [0.6, 1.75], "torso": [0.34, 1.75],
}
const WHOLE_BODY: Array = [0.55, 2.7]
## Foto de um personagem pronto (corpo e cabeça no Personalizar): o item leva "look" e "frame".
const LOOK := "look"
const TABLE_SPOT := Vector3(0.0, 2.1, 3.1)

var _camera: Camera3D
var _char: ChibiCharacter
var _table: TableView
var _cue_holder: Node3D
var _cue: Node3D
var _type: String = ""
var _turn: float = 0.0


func _init(area: Vector2i) -> void:
	size = area
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	_camera = Camera3D.new()
	_camera.fov = 30
	add_child(_camera)
	for l: Array in [[Vector3(-38, 28, 0), 1.0, Color(1.0, 0.96, 0.9)], [Vector3(-15, -140, 0), 0.45, Color(0.7, 0.6, 1.0)]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = l[0]
		light.light_energy = l[1]
		light.light_color = l[2]
		add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.75, 0.9)
	env.environment.ambient_light_energy = 0.7
	add_child(env)


## `look`: em quem vestir a peça.
func show_item(it: Dictionary, look: Dictionary) -> void:
	_type = it["type"]
	if _char != null:
		_char.visible = _type in [ShopCatalog.PART, LOOK]
	if _table != null:
		_table.visible = _type == ShopCatalog.TABLE
	if _cue_holder != null:
		_cue_holder.visible = _type == ShopCatalog.CUE
	match _type:
		ShopCatalog.CUE:
			_show_cue(it["id"])
		ShopCatalog.TABLE:
			_show_table(it["id"])
		LOOK:
			_show_look(it["look"], String(it.get("only", "")))
		_:
			_show_part(it, look)
	turn_to(0.0)


func _show_cue(id: String) -> void:
	if _cue_holder == null:
		# O cabo, que é onde está o desenho, vem para perto da câmera; a ponta vai para o fundo
		_cue_holder = Node3D.new()
		add_child(_cue_holder)
		var butt := Vector3(0.15, -0.13, 0.25)
		var axis: Vector3 = (butt - Vector3(-0.6, 0.52, -0.75)).normalized()
		var x: Vector3 = axis.cross(Vector3.BACK).normalized()
		_cue_holder.transform = Transform3D(Basis(x, axis, x.cross(axis)), butt - axis * TableView.CUE_LENGTH * 0.5)
	if _cue != null:
		_cue.queue_free()
	_cue = CueModels.build(id, TableView.CUE_LENGTH)
	_cue_holder.add_child(_cue)


func _show_part(it: Dictionary, look: Dictionary) -> void:
	var l: Dictionary = look.duplicate(true)
	var outfit: Dictionary = l.get("outfit", {})
	outfit[ShopCatalog.slot_of(it)] = it["id"]
	l["outfit"] = outfit
	if _char == null:
		_char = ChibiCharacter.new(l)
		add_child(_char)
	else:
		_char.look = l
		_char.rebuild()


func _show_look(l: Dictionary, only: String = "") -> void:
	if _char == null:
		_char = ChibiCharacter.new(l)
		add_child(_char)
	else:
		_char.look = l
		_char.rebuild()
	if only != "":
		_show_only(only)


## Só a cabeça ("head") ou só o corpo ("body") na foto, para a grade não confundir um com o
## outro (pedido do dono). As peças (óculos, correntes) ficam de fora: são escolhidas em Acessórios.
func _show_only(part: String) -> void:
	var sk: Skeleton3D = _char.get("_skeleton")
	if sk == null:
		return
	for n: Node in sk.get_children():
		if n is MeshInstance3D:
			(n as Node3D).visible = (String(n.name) == "head-mesh") == (part == "head")
		elif n is BoneAttachment3D:
			(n as Node3D).visible = false


func _show_table(id: String) -> void:
	if _table == null:
		_table = TableView.new()
		add_child(_table)
		_table.sync_balls(MatchState.create([{"name": "", "side": 0, "is_bot": false, "difficulty": 0}]).balls)
	_table.dress(Color.WHITE, id)


## Gira o que está no palco (radianos).
func turn_to(angle: float) -> void:
	_turn = angle
	match _type:
		ShopCatalog.CUE:
			_look(Vector3(0.0, 0.0, 0.95), Vector3(-0.02, 0.0, 0.0))
			_cue.rotation.y = angle
		ShopCatalog.TABLE:
			_look(TABLE_SPOT.rotated(Vector3.UP, 0.5 + angle), Vector3(0, -0.12, 0))
		_:
			_char.rotation.y = angle


func frame_part(it: Dictionary, close: bool) -> void:
	if it["type"] in [ShopCatalog.PART, LOOK]:
		var f: Array = FRAMING.get(it.get("frame", ShopCatalog.slot_of(it)), WHOLE_BODY) if close else WHOLE_BODY
		_look(Vector3(0, float(f[0]) + 0.05, float(f[1])), Vector3(0, float(f[0]), 0))


func _look(from: Vector3, to: Vector3) -> void:
	_camera.position = from
	if _camera.is_inside_tree():
		_camera.look_at(to)


## O personagem comemora a compra.
func cheer() -> void:
	if _type == ShopCatalog.PART and _char != null:
		_char.react("Jump")
