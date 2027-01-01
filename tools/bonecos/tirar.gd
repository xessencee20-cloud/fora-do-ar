extends SceneTree
## Passo 1: tira a malha de cada boneco para arquivos simples. godot --headless --path . -s res://tools/bonecos/tirar.gd -- pasta_saida
func _init() -> void:
	var o := OS.get_cmdline_user_args()[0]
	for n in ["buiu", "windust", "essency", "juju", "nynxy", "remix", "fainho"]:
		var s: Node = (load("res://assets/characters/%s.scn" % n) as PackedScene).instantiate()
		var m: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		var a := m.mesh.surface_get_arrays(0)
		for par in [["v", a[0]], ["n", a[1]], ["u", a[4]], ["b", a[10]], ["w", a[11]], ["i", a[12]]]:
			var f := FileAccess.open("%s/%s_%s.bin" % [o, n, par[0]], FileAccess.WRITE)
			f.store_buffer(par[1].to_byte_array())
		s.free()
	quit()
