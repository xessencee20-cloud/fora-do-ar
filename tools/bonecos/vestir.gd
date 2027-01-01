extends SceneTree
## Passo 6: junta as mechas de cabelo.py numa malha com níveis de detalhe. godot --headless --path . -s res://tools/bonecos/vestir.gd -- pasta [nome...]
func _init() -> void:
	var g := OS.get_cmdline_user_args()
	var o := g[0]
	for n in (Array(g.slice(1)) if g.size() > 1 else ["buiu", "windust", "essency", "juju", "nynxy", "remix", "fainho"]):
		var le := func(k): return FileAccess.get_file_as_bytes("%s/%s_cab_%s.bin" % [o, n, k])
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = _v3(le.call("v").to_float32_array())
		a[Mesh.ARRAY_NORMAL] = _v3(le.call("n").to_float32_array())
		a[Mesh.ARRAY_TANGENT] = le.call("t").to_float32_array()
		a[Mesh.ARRAY_TEX_UV] = _v2(le.call("u").to_float32_array())
		a[Mesh.ARRAY_TEX_UV2] = _v2(le.call("r").to_float32_array())
		var c: PackedFloat32Array = le.call("c").to_float32_array()
		var cc := PackedColorArray()
		cc.resize(c.size() / 4)
		for i in cc.size():
			cc[i] = Color(c[i * 4], c[i * 4 + 1], c[i * 4 + 2], c[i * 4 + 3])
		a[Mesh.ARRAY_COLOR] = cc
		a[Mesh.ARRAY_INDEX] = le.call("i").to_int32_array()
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(60.0, 0.0, [])
		print(n, " níveis: ", range(im.get_surface_lod_count(0)).map(func(q): return im.get_surface_lod_indices(0, q).size() / 3))
		var m := im.get_mesh()
		m.resource_name = n + "_cabelo"
		ResourceSaver.save(m, "res://assets/bonecos/%s_cabelo.res" % n, ResourceSaver.FLAG_COMPRESS)
		if n in ["juju", "nynxy"]:
			_base(n)
	quit()


## Cabelo comprido: a base pintada do próprio boneco também balança. O peso vai na cor do vértice (vermelho).
func _base(n: String) -> void:
	var c := "res://assets/bonecos/%s.scn" % n
	var s: Node = (load(c) as PackedScene).instantiate()
	var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
	var a: Array = mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var cor := PackedColorArray()
	cor.resize(v.size())
	for i in v.size():
		var cab := 0.0
		for k in 4:
			if b[i * 4 + k] in [4, 5]:
				cab += w[i * 4 + k]
		var rosto := smoothstep(0.30, 0.22, absf(v[i].x)) * smoothstep(-0.02, 0.06, v[i].z)
		cor[i] = Color(pow(smoothstep(1.18, 0.78, v[i].y), 1.1) * smoothstep(0.5, 1.0, cab) * (1.0 - rosto), 0, 0)
	a[Mesh.ARRAY_COLOR] = cor
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 0.0, range(20).map(func(_q): return Transform3D()))
	var m := im.get_mesh()
	m.resource_name = n
	mi.mesh = m
	var p := PackedScene.new()
	p.pack(s)
	print(n, " base: ", ResourceSaver.save(p, c, ResourceSaver.FLAG_COMPRESS))
	s.free()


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
