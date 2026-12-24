class_name ShaderWarmup
extends Node3D
## Na Web, um shader novo no meio da partida trava o jogo por um instante. Este nó desenha
## por um segundo, escondido debaixo do chão do lobby, o que só apareceria depois: roupas do
## personagem, o efeito do taco (um shader só para os 6 poderes) e as cópias que somem quando
## alguém fica na frente da mesa (ChibiCharacter.ghost_shader). Assim eles entram na lista que o tools/web_warmup prepara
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
	preload("res://game/shaders/outline.gdshader"),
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
		# A cópia que some (bonecos meio transparentes na frente da mesa)
		var ghost: Shader = ChibiCharacter.ghost_shader(SHADERS[i])
		if ghost != SHADERS[i]:
			var gb := MeshInstance3D.new()
			gb.mesh = mesh
			var gm := ShaderMaterial.new()
			gm.shader = ghost
			gm.set_shader_parameter("ghost", 0.002)
			gb.material_override = gm
			gb.position = Vector3(0.1 * i, 0.0, 0.1)
			me.add_child(gb)
	# Relógio do Parar o Tempo e cartas do Baralho Maluco (materiais que só a partida usa)
	var table_fx := TableFX.new()
	me.add_child(table_fx)
	table_fx.clock(me.global_position)
	table_fx.card_burst(me.global_position)
	table_fx.katana(me.global_position, me.global_position + Vector3.RIGHT, 0.5)
	table_fx.zombie_hands(me.global_position)
	var fx := CuePowerFx.new(0.2)
	me.add_child(fx)
	fx.set_level(1.0, "hellfire")
	ChibiCharacter.warm_ghosts(me.get_tree(), true)
	me.get_tree().create_timer(1.0).timeout.connect(ChibiCharacter.warm_ghosts.bind(me.get_tree(), false))
	me.get_tree().create_timer(1.0).timeout.connect(me.queue_free)
