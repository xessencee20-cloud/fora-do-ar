class_name Efeitos
extends Node3D
## Partículas e sons de cada coisa que o boneco faz. Um por partida; escuta todos os jogadores.

signal tremer(forca: float, onde: Vector3)

const CORES := [Color("ffcf3f"), Color("ff5d73"), Color("45c8ff"), Color("7ddb5a"), Color("b184ff")]

var _motores := {}


func escutar(j: Jogador) -> void:
	j.evento.connect(_evento.bind(j))
	if (j.get_meta("corpo") as Corpo).cadeira:
		var m := AudioStreamPlayer3D.new()
		m.stream = Sons.motor()
		m.unit_size = 4.0
		m.volume_db = -60.0
		add_child(m)
		m.play()
		_motores[j] = m


func _process(delta: float) -> void:
	for j in _motores:
		var m: AudioStreamPlayer3D = _motores[j]
		if not is_instance_valid(j):
			continue
		var v := Vector3((j as Jogador).velocity.x, 0, (j as Jogador).velocity.z).length()
		var anda: bool = (j as Jogador).estado == Jogador.Estado.LIVRE and v > 0.2
		m.global_position = (j as Jogador).global_position
		m.volume_db = lerpf(m.volume_db, linear_to_db(0.10 + v * 0.03) if anda else -50.0, 1.0 - exp(-10.0 * delta))
		m.pitch_scale = lerpf(m.pitch_scale, 0.8 + v * 0.13, 1.0 - exp(-8.0 * delta))


func _evento(nome: String, d: Dictionary, j: Jogador) -> void:
	var p := j.global_position
	var corpo: Corpo = j.get_meta("corpo")
	match nome:
		"passo":
			Sons.tocar("passo", p, d["forca"])
			if d["forca"] > 0.8:
				poeira(p, 3, 0.5)
		"pulo":
			if corpo.cadeira:
				Sons.tocar("jato", p, 0.9)
				jato(j)
			else:
				Sons.tocar("pulo", p, 0.8)
			poeira(p, 7, 1.0)
		"pouso":
			Sons.tocar("pouso", p, d["forca"])
			poeira(p, int(4 + 12 * float(d["forca"])), 0.8 + float(d["forca"]))
		"empurrao_prepara":
			Sons.tocar("prepara", p, 0.8)
		"empurrao_golpe":
			Sons.tocar("golpe", p, 0.9)
			poeira(p, 5, 1.2)
		"empurrao_acerta":
			var f: float = clampf((float(d["forca"]) - 6.0) / 4.0, 0.3, 1.0)
			Sons.tocar("impacto", d["ponto"], 0.8 + f * 0.6, 1.1 - f * 0.2)
			pancada(d["ponto"], d["dir"], f)
			tremer.emit(0.28 + f * 0.30, d["ponto"])
		"levou":
			if d["caiu"]:
				tremer.emit(0.2, p)
		"quicou":
			Sons.tocar("quique", d["ponto"], d["forca"])
			poeira(d["ponto"], int(4 + 10 * float(d["forca"])), 1.3)
		"pegou":
			Sons.tocar("pegar", p + Vector3.UP, 1.0)
		"pegar_tenta":
			Sons.tocar("prepara", p, 0.5, 1.3)
		"arremessou":
			Sons.tocar("arremesso", p + Vector3.UP, 1.1)
			tremer.emit(0.15, p)
		"escapou":
			Sons.tocar("escapou", p, 1.0)
			poeira(p, 10, 1.5)
		"renasceu":
			Sons.tocar("sumiu", p, 0.5, 1.5)
			poeira(p, 14, 1.6)


func _solta(onde: Vector3, n: int, vida: float, malha: Mesh, mat: Material) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = maxi(n, 1)
	c.lifetime = vida
	c.mesh = malha
	c.material_override = mat
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_position = onde
	c.emitting = true
	get_tree().create_timer(vida + 0.3).timeout.connect(c.queue_free)
	return c


static func _curva(a: float, b: float, c: float) -> Curve:
	var k := Curve.new()
	k.add_point(Vector2(0, a))
	k.add_point(Vector2(0.25, b))
	k.add_point(Vector2(1, c))
	return k


static var _fofo: GradientTexture2D


static func _mat_fumaca(cor: Color) -> StandardMaterial3D:
	if _fofo == null:
		_fofo = GradientTexture2D.new()
		_fofo.fill = GradientTexture2D.FILL_RADIAL
		_fofo.fill_from = Vector2(0.5, 0.5)
		_fofo.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.8))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_fofo.gradient = g
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = _fofo
	m.albedo_color = cor
	m.vertex_color_use_as_albedo = true
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.25
	return m


func poeira(onde: Vector3, n: int, forca: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.62, 0.62)
	var c := _solta(onde + Vector3.UP * 0.26, n, 0.55, q, _mat_fumaca(Color(0.80, 0.76, 0.70, 0.34)))
	c.direction = Vector3.UP
	c.spread = 82.0
	c.initial_velocity_min = 0.5 * forca
	c.initial_velocity_max = 1.7 * forca
	c.gravity = Vector3(0, 0.5, 0)
	c.damping_min = 2.0
	c.damping_max = 3.5
	c.scale_amount_min = 0.6
	c.scale_amount_max = 1.2
	c.scale_amount_curve = _curva(0.3, 1.0, 0.0)


func pancada(onde: Vector3, dir: Vector3, f: float) -> void:
	# Anel que abre na direção da pancada
	var anel := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.40
	tm.outer_radius = 0.50
	tm.rings = 40
	anel.mesh = tm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.93, 0.72, 0.95)
	anel.material_override = m
	anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(anel)
	anel.global_position = onde
	anel.basis = Basis(Gestos._arco(Vector3.UP, dir))
	anel.scale = Vector3(0.3, 0.3, 0.3)
	var tw := anel.create_tween().set_parallel()
	tw.tween_property(anel, "scale", Vector3(1.9, 0.5, 1.9) * (0.6 + 0.6 * f), 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(anel.queue_free)
	# Clarão curto no ponto do impacto
	var q := QuadMesh.new()
	q.size = Vector2.ONE * (0.7 + 0.5 * f)
	var mc := _mat_fumaca(Color(1.0, 0.86, 0.45, 1.0))
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mc.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var cl := MeshInstance3D.new()
	cl.mesh = q
	cl.material_override = mc
	cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cl)
	cl.global_position = onde
	var t2 := cl.create_tween()
	t2.tween_property(mc, "albedo_color:a", 0.0, 0.13)
	t2.tween_callback(cl.queue_free)
	# Riscos
	var b := BoxMesh.new()
	b.size = Vector3(0.035, 0.24, 0.035)
	var mr := StandardMaterial3D.new()
	mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mr.albedo_color = Color(1.0, 0.82, 0.30)
	var c := _solta(onde, int(8 + 10 * f), 0.28, b, mr)
	c.direction = dir + Vector3.UP * 0.35
	c.spread = 62.0
	c.initial_velocity_min = 4.0
	c.initial_velocity_max = 9.0
	c.gravity = Vector3(0, -6, 0)
	c.particle_flag_align_y = true
	c.scale_amount_curve = _curva(1.0, 1.0, 0.0)
	poeira(onde - Vector3.UP * 0.3, 5, 1.2)


func jato(j: Jogador) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.30)
	var mat := _mat_fumaca(Color(0.45, 0.85, 1.0, 0.95))
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for lado in [-0.26, 0.26]:
		var d := Vector3(lado, 0.10, -0.12).rotated(Vector3.UP, j.frente)
		var c := _solta(j.global_position + d, 22, 0.30, q, mat)
		c.explosiveness = 0.2
		c.local_coords = false
		c.direction = Vector3.DOWN
		c.spread = 14.0
		c.initial_velocity_min = 2.5
		c.initial_velocity_max = 5.0
		c.gravity = Vector3.ZERO
		c.scale_amount_curve = _curva(0.8, 1.0, 0.0)
		# acompanha a cadeira enquanto sobe
		var tw := c.create_tween()
		tw.tween_method(func(_x): if is_instance_valid(j): c.global_position = j.global_position + Vector3(lado, 0.10, -0.12).rotated(Vector3.UP, j.frente), 0.0, 1.0, 0.45)


## Saída da prova: nada de sangue, só confete e fumaça
func sumir(onde: Vector3, cor: Color) -> void:
	Sons.tocar("sumiu", onde, 1.3)
	tremer.emit(0.3, onde)
	var b := QuadMesh.new()
	b.size = Vector2(0.11, 0.17)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.5
	var c := _solta(onde, 90, 2.0, b, m)
	c.direction = Vector3.UP
	c.spread = 42.0
	c.initial_velocity_min = 5.0
	c.initial_velocity_max = 13.0
	c.gravity = Vector3(0, -9, 0)
	c.damping_min = 1.0
	c.damping_max = 3.0
	c.angle_max = 360.0
	c.angular_velocity_min = -500.0
	c.angular_velocity_max = 500.0
	c.particle_flag_rotate_y = true
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.5, 0.7, 0.85])
	g.colors = PackedColorArray([cor, CORES[0], CORES[1], CORES[2], CORES[3]])
	c.color_initial_ramp = g
	poeira(onde, 26, 3.0)
