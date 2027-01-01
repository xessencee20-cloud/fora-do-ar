extends SceneTree
## Passo 3: junta malha, texturas e esqueleto em assets/bonecos. godot --headless --path . -s res://tools/bonecos/montar.gd -- pasta
func _init() -> void:
	var o := OS.get_cmdline_user_args()[0]
	for n in ["buiu", "windust", "essency", "juju", "nynxy", "remix", "fainho"]:
		if not FileAccess.file_exists("%s/%s_novo_v.bin" % [o, n]):
			continue
		var origem := "res://assets/characters/%s.scn" % n
		if not ResourceLoader.exists(origem):
			origem = "res://assets/bonecos/%s.scn" % n
		var s: Node = (load(origem) as PackedScene).instantiate()
		var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		var le := func(k): return FileAccess.get_file_as_bytes("%s/%s_novo_%s.bin" % [o, n, k])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v3(le.call("v").to_float32_array())
		a[Mesh.ARRAY_NORMAL] = _v3(le.call("n").to_float32_array())
		a[Mesh.ARRAY_TEX_UV] = _v2(le.call("u").to_float32_array())
		a[Mesh.ARRAY_TEX_UV2] = _v2(le.call("r").to_float32_array())
		a[Mesh.ARRAY_BONES] = le.call("b").to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = le.call("w").to_float32_array()
		a[Mesh.ARRAY_INDEX] = le.call("i").to_int32_array()
		var st := SurfaceTool.new()
		st.create_from_arrays(a)
		st.generate_tangents()
		# versões mais leves da malha para quando o boneco está longe
		var im3 := ImporterMesh.new()
		im3.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		var poses := []
		for k in s.find_children("*", "Skeleton3D", true, false)[0].get_bone_count():
			poses.append(Transform3D())
		im3.generate_lods(60.0, 0.0, poses)
		print("   níveis: ", range(im3.get_surface_lod_count(0)).map(func(q): return im3.get_surface_lod_indices(0, q).size() / 3))
		var m := im3.get_mesh()
		m.resource_name = n
		mi.mesh = m
		for k in mi.get_surface_override_material_count():
			mi.set_surface_override_material(k, null)
		for k in ["cor", "relevo", "orm"]:
			var im := Image.load_from_file("%s/%s_%s.png" % [o, n, k])
			im.save_webp("res://assets/bonecos/%s_%s.webp" % [n, k], k != "relevo", 0.97) if k != "relevo" else im.save_png("res://assets/bonecos/%s_relevo.png" % n)
		DirAccess.copy_absolute("%s/%s_rosto.json" % [o, n], "res://assets/bonecos/%s_rosto.json" % n)
		var p := PackedScene.new()
		p.pack(s)
		print(n, " ", ResourceSaver.save(p, "res://assets/bonecos/%s.scn" % n, ResourceSaver.FLAG_COMPRESS))
	quit()

func _v3(f: PackedFloat32Array) -> PackedVector3Array:
	var r := PackedVector3Array()
	r.resize(f.size() / 3)
	for i in r.size():
		r[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return r

func _v2(f: PackedFloat32Array) -> PackedVector2Array:
	var r := PackedVector2Array()
	r.resize(f.size() / 2)
	for i in r.size():
		r[i] = Vector2(f[i * 2], f[i * 2 + 1])
	return r
