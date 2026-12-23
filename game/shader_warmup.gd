class_name ShaderWarmup
extends Node3D
## Na Web, um shader novo no meio da partida trava o jogo por um instante. Este nó desenha
## por um segundo, escondido debaixo do chão do lobby, o que só apareceria depois: roupas do
## personagem e o efeito do taco (um shader só para os 6 poderes). Assim eles entram na lista que o tools/web_warmup prepara
## na tela de carregamento. Efeito com shader novo que não aparece no lobby entra aqui.

const SHADERS: Array[Shader] = [
	preload("res://game/shaders/kit_recolor.gdshader"),
	preload("res://game/shaders/void_skin.gdshader"),
	preload("res://game/shaders/accretion_disk.gdshader"),
	preload("res://game/shaders/tilt_arrows.gdshader"),
	preload("res://game/shaders/black_hole.gdshader"),
	preload("res://game/shaders/cue_skin.gdshader"),
	preload("res://game/shaders/neon_city.gdshader"),
	preload("res://game/shaders/rain.gdshader"),
]


## `camera` precisa estar olhando o lobby; `floor_y` é a altura do chão.
static func run(camera: Camera3D, floor_y: float) -> void:
	var from: Vector3 = camera.global_position
	var ray: Vector3 = camera.project_ray_normal(camera.get_viewport().get_visible_rect().size * Vector2(0.5, 0.8))
	if ray.y >= -0.01:
		return
	var me := ShaderWarmup.new()
	camera.get_parent().add_child(me)
	me.global_position = from + ray * ((from.y - floor_y + 0.4) / -ray.y)
	for i: int in SHADERS.size():
		var box := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE * 0.05
		box.mesh = mesh
		var m := ShaderMaterial.new()
		m.shader = SHADERS[i]
		box.material_override = m
		box.position.x = 0.1 * i
		me.add_child(box)
	var fx := CuePowerFx.new(0.2)
	me.add_child(fx)
	fx.set_level(1.0, "hellfire")
	me.get_tree().create_timer(1.0).timeout.connect(me.queue_free)
