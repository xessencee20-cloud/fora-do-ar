extends Node
## Fotos do Vovô: costas contando, virada, procurando, rindo, lançando. tools/gigante.sh
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var w := WorldEnvironment.new()
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.45, 0.62, 0.80)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.75, 0.84, 1.0)
	a.ambient_light_energy = 0.55
	a.tonemap_mode = Environment.TONE_MAPPER_AGX
	a.tonemap_exposure = 1.2
	a.ssao_enabled = true
	w.environment = a
	add_child(w)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-42, 35, 0)
	s.light_energy = 1.9
	s.light_color = Color(1.0, 0.93, 0.80)
	s.shadow_enabled = true
	add_child(s)
	var v := Gigante.new()
	add_child(v)
	v.alvo_olhar = Vector3(6, 0, 40)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.current = true
	var n := 0
	for p in [["conta", 0.0], ["conta", 2.3], ["cintura", 0.0], ["cintura", 0.75], ["ri", -0.5], ["lanca", 0.3]]:
		match p[0]:
			"conta": v.contar()
			"cintura": v.virar()
			"ri": v.rir()
			"lanca":
				v.virar()
		for i in 90:
			v._process(1.0 / 60.0)
		if p[0] == "lanca":
			v.lancar()
			for i in 11:
				v._process(1.0 / 60.0)
		cam.look_at_from_position(Vector3(sin(p[1]) * 28.0, 9.5, cos(p[1]) * 28.0), Vector3(0, 8.4, 0))
		v.set_process(false)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://fotos/vovo_%d.png" % n)
		v.set_process(true)
		n += 1
	get_tree().quit()
