extends SceneTree
## Ferramenta: extrai o esqueleto e as animações usadas dos pacotes
## Universal Animation Library 1 e 2 (Quaternius, CC0) e salva arquivos pequenos
## para o jogo. Os .glb originais não vão para o repositório.
##
## Como usar:
##  1. Baixe "Universal Animation Library[Standard]" e "Universal Animation Library 2[Standard]"
##     (https://quaternius.itch.io/universal-animation-library e ...-2, grátis, CC0).
##  2. Copie UAL1_Standard.glb e UAL2_Standard.glb (pasta Unreal-Godot) para assets/characters/.
##  3. Rode: Godot --headless --path . --import ; Godot --headless --path . --script res://tools/bake_character_rig.gd
##  4. Apague os .glb de assets/characters/.

const SOURCES: Array[String] = ["res://assets/characters/UAL1_Standard.glb", "res://assets/characters/UAL2_Standard.glb"]
const KEEP: Array[String] = [
	"Idle", "Idle_Talking", "Dance", "Jump", "Walk", "Jog_Fwd", "Hit_Chest", "Interact", "Death01", "Push",
	"Idle_FoldArms", "Idle_No", "Yes", "Idle_TalkingPhone", "Idle_Rail", "Idle_Rail_Call", "Consume", "Hit_Knockback",
]
const OUT_LIB := "res://assets/characters/ual_animations.res"
const OUT_RIG := "res://assets/characters/ual_rig.tscn"


func _init() -> void:
	var lib := AnimationLibrary.new()
	var saved_rig := false
	for path: String in SOURCES:
		if not ResourceLoader.exists(path):
			printerr("faltando ", path)
			continue
		var root: Node = (load(path) as PackedScene).instantiate()
		var ap: AnimationPlayer = root.get_node("AnimationPlayer")
		for anim_name: StringName in ap.get_animation_list():
			if String(anim_name) in KEEP and not lib.has_animation(anim_name):
				var a: Animation = ap.get_animation(anim_name).duplicate(true)
				# Tira trilhas de dedos (as mãos são simples) para o arquivo ficar menor
				for t: int in range(a.get_track_count() - 1, -1, -1):
					var bone: String = String(a.track_get_path(t).get_concatenated_subnames())
					if bone.contains("index") or bone.contains("middle") or bone.contains("pinky") or bone.contains("ring_") or bone.contains("thumb"):
						a.remove_track(t)
				a.loop_mode = Animation.LOOP_LINEAR if String(anim_name).begins_with("Idle") or anim_name in [&"Walk", &"Jog_Fwd", &"Dance"] else Animation.LOOP_NONE
				lib.add_animation(anim_name, a)
				print("animação ", anim_name, " ", a.length)
		if not saved_rig:
			var skel: Skeleton3D = root.get_node("Armature/Skeleton3D")
			var out := Skeleton3D.new()
			out.name = "Skeleton3D"
			for i: int in skel.get_bone_count():
				out.add_bone(skel.get_bone_name(i))
			for i: int in skel.get_bone_count():
				out.set_bone_parent(i, skel.get_bone_parent(i))
				out.set_bone_rest(i, skel.get_bone_rest(i))
				out.set_bone_pose(i, skel.get_bone_rest(i))
			var ps := PackedScene.new()
			ps.pack(out)
			ResourceSaver.save(ps, OUT_RIG)
			saved_rig = true
		root.free()
	ResourceSaver.save(lib, OUT_LIB, ResourceSaver.FLAG_COMPRESS)
	print("ok: ", lib.get_animation_list().size(), " animações")
	quit()
