extends SceneTree
## Passo 4: tira a malha dos bonecos para tools/bonecos/cabelo.py. godot --headless --path . -s res://tools/bonecos/extrair.gd -- pasta
func _init() -> void:
	var o := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(o)
	for n in ["buiu", "windust", "essency", "juju", "nynxy", "remix", "fainho"]:
		var s: Node = (load("res://assets/bonecos/%s.scn" % n) as PackedScene).instantiate()
		var a: Array = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)
		for k in [["v", Mesh.ARRAY_VERTEX], ["n", Mesh.ARRAY_NORMAL], ["u", Mesh.ARRAY_TEX_UV], ["b", Mesh.ARRAY_BONES], ["w", Mesh.ARRAY_WEIGHTS], ["i", Mesh.ARRAY_INDEX]]:
			FileAccess.open("%s/%s_%s.bin" % [o, n, k[0]], FileAccess.WRITE).store_buffer(a[k[1]].to_byte_array())
		s.free()
	quit()
