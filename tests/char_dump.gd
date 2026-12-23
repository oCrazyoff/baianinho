extends SceneTree
## Lista malhas, triângulos e ossos dos personagens (ferramenta de estudo).
func _init() -> void:
	for f: String in ["character-male-a", "character-female-b"]:
		var s: Node = (load("res://assets/characters/mini/%s.glb" % f) as PackedScene).instantiate()
		print("== ", f)
		_walk(s, "")
	quit()

func _walk(n: Node, ind: String) -> void:
	var extra := ""
	if n is MeshInstance3D:
		var m: Mesh = (n as MeshInstance3D).mesh
		var tris := 0
		for i in m.get_surface_count():
			var a: Array = m.surface_get_arrays(i)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		var aabb: AABB = m.get_aabb()
		extra = " tris=%d blend=%d aabb=%s" % [tris, m.get_blend_shape_count(), str(aabb)]
	if n is Skeleton3D:
		var sk := n as Skeleton3D
		var names: Array = []
		for b in sk.get_bone_count():
			names.append("%s<%s %s" % [sk.get_bone_name(b), sk.get_bone_name(sk.get_bone_parent(b)) if sk.get_bone_parent(b) >= 0 else "-", str(sk.get_bone_global_rest(b).origin.snapped(Vector3.ONE*0.01))])
		extra = " bones: " + ", ".join(names)
	if n is AnimationPlayer:
		extra = " anims: " + ", ".join((n as AnimationPlayer).get_animation_list())
	print(ind, n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children():
		_walk(c, ind + "  ")
