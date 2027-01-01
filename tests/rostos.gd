extends Node
## Folha de expressões: cada linha um boneco, cada coluna uma emoção. Uso: tools/rostos.sh [nome...]
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = PackedStringArray(Elenco.LISTA.map(func(p): return p["id"]))
	var ar := Arena.new()
	ar.sozinho = false
	add_child(ar)
	ar.painel.visible = false
	var cam := Camera3D.new()
	cam.fov = 17
	add_child(cam)
	for id in ids:
		var j := ar.nascer(id, Vector3.ZERO, 0.0)
		for k in ar.jogadores:
			k.set_physics_process(false)
			k.global_position = Vector3.ZERO if k == j else Vector3(40, -3, 40)
			k.pos_antes = k.global_position
		var c: Corpo = j.get_meta("corpo")
		cam.look_at_from_position(Vector3(0.35, 1.3, 3.0), Vector3(0, 1.16, 0))
		cam.current = true
		var n := 0
		for e in ["calmo", "forca", "grito", "alegre", "susto", "medo", "tonto", "bravo", "ufa", "pisca"]:
			c.rosto.sentir("calmo" if e == "pisca" else e, 99.0)
			c.rosto._t = 50.0
			for i in 30:
				c.rosto.atualizar(0.016, 0.0)
			if e == "pisca":
				c.rosto._t = -0.065
			for i in 2:
				await get_tree().process_frame
				if e == "pisca":
					c.rosto._t = -0.065
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://fotos/rosto_%s_%d.png" % [id, n])
			n += 1
	get_tree().quit()
