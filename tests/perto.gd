extends Node
## Close dos bonecos em volta, para julgar textura e material. Uso: godot ... res://tests/Perto.tscn -- buiu juju
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var ids := OS.get_cmdline_user_args()
	var ar := Arena.new()
	ar.sozinho = false
	add_child(ar)
	ar.painel.visible = false
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	for id in ids:
		for j in ar.jogadores:
			j.global_position = Vector3(40, -3, 40)
		var j: Jogador = null
		for k in ar.jogadores:
			if k.id_personagem == id:
				j = k
		if j == null:
			j = ar.nascer(id, Vector3.ZERO, 0)
		for k in ar.jogadores:
			k.set_physics_process(false)
			k.pos_antes = Vector3(40, -3, 40) if k != j else Vector3.ZERO
			k.global_position = k.pos_antes
			k.frente = 0
			k.frente_antes = 0
		var n := 0
		for a in [0.0, 0.8, 1.57, 2.6]:
			cam.look_at_from_position(Vector3(sin(a) * 3.0, 1.35, cos(a) * 3.0), Vector3(0, 0.92, 0))
			cam.current = true
			for i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://fotos/perto_%s_%d.png" % [id, n])
			n += 1
	get_tree().quit()
