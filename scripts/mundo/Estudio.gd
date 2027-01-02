class_name Estudio
extends Arena
## Estúdio 7: abandonado, de madrugada, e ainda gravando. Primeiro cenário com visual final.
## Frente das peças = +Z. O palco e o paredão de TVs ficam em -Z; a entrada, em +Z.

const LARG := 11.0 # metade da largura da sala
const FUNDO := -16.5
const ENTRADA := 15.5
const PALCO := 0.6

var telas: Array[ShaderMaterial] = []
var apresentador := Apresentador.new()
var _aplauso: Array = [] # materiais do letreiro de aplausos
var _t_aplauso := 0.0
var _cam_pivo: Node3D
var _cam_luz: SpotLight3D
var _piscantes := [] # [luz, força, material, energia, ritmo]
var _modelos := {}


func _init() -> void:
	apresentador.telas = telas
	apresentador.mudou.connect(func(c): _t_aplauso = 1.8 if c == "ri" else _t_aplauso)


func nascer(id: String, onde: Vector3, olhar: float) -> Jogador:
	var j := super(id, onde, olhar)
	apresentador.escutar(j)
	return j


func _ready() -> void:
	add_child(apresentador)
	super()
	for par in [[jogadores[0], Vector3(-1.1, 0.05, 7.5)], [jogadores[1], Vector3(1.1, 0.05, 7.5)]]:
		var j: Jogador = par[0]
		j.set_meta("inicio", [par[1], PI])
		j.renascer(par[1], PI)
	camera.giro = 0.0
	camera.inclina = 0.16
	camera.seguir(jogadores[no_comando])
	robo.centro = Vector3(0, 0, 4)
	var som: AudioStreamWAV = load("res://assets/sons/ambiente.wav").duplicate()
	som.loop_mode = AudioStreamWAV.LOOP_FORWARD
	som.loop_end = 44100 * 12
	var toca := AudioStreamPlayer.new()
	toca.stream = som
	toca.volume_db = -18.0
	toca.bus = "Ambiente"
	add_child(toca)
	toca.play()


# --- montagem ---

## Põe uma peça. `colide`: "caixa" usa o tamanho da malha, "" não colide, ou Vector3 com o tamanho da caixa.
func peca(nome: String, pos: Vector3, giro := 0.0, colide: Variant = "caixa", inclina := Vector3.ZERO, esc := 1.0, tintas := {}) -> Node3D:
	if not _modelos.has(nome):
		_modelos[nome] = load("res://assets/cenario/%s.glb" % nome)
	var n: Node3D = (_modelos[nome] as PackedScene).instantiate()
	n.position = pos
	n.basis = Basis(Vector3.UP, giro) * Basis.from_euler(inclina)
	n.scale = Vector3.ONE * esc
	add_child(n)
	Materiais.vestir(n)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i).resource_name
			if tintas.has(mat):
				var m: ShaderMaterial = Materiais.pegar(mat).duplicate()
				m.set_shader_parameter("tinta", Color(str(tintas[mat])))
				mi.set_surface_override_material(i, m)
		if not (colide is String and colide == ""):
			var cx := mi.get_aabb()
			var sb := StaticBody3D.new()
			sb.collision_layer = Jogador.CAMADA_MUNDO
			sb.collision_mask = 0
			var cs := CollisionShape3D.new()
			var f := BoxShape3D.new()
			f.size = cx.size if colide is String else colide
			cs.position = cx.get_center() if colide is String else Vector3(0, (colide as Vector3).y * 0.5, 0)
			cs.shape = f
			sb.add_child(cs)
			n.add_child(sb)
	return n


## Chão, parede ou rampa com material da tabela; UV em metros
func solido(tam: Vector3, pos: Vector3, mat: String, giro := Vector3.ZERO, colide := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _bloco_uv(tam)
	mi.material_override = Materiais.pegar(mat)
	mi.position = pos
	mi.rotation = giro
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC
	add_child(mi)
	if colide:
		var sb := StaticBody3D.new()
		sb.collision_layer = Jogador.CAMADA_MUNDO
		sb.collision_mask = 0
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = tam
		cs.shape = f
		sb.add_child(cs)
		mi.add_child(sb)


static func _bloco_uv(t: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0, 1, 1))
	var h := t * 0.5
	for f in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD], [Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var tu := absf(u.dot(t))
		var tv := absf(v.dot(t))
		var cant := []
		for q in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
			cant.append([n * absf(n.dot(h)) + u * q[0] * tu * 0.5 + v * q[1] * tv * 0.5, Vector2(q[0] * tu * 0.5, q[1] * tv * 0.5)])
		var ordem := [0, 1, 2, 0, 2, 3]
		if u.cross(v).dot(n) > 0.0:
			ordem = [0, 2, 1, 0, 3, 2]
		for i in ordem:
			st.set_normal(n)
			st.set_uv(cant[i][1])
			st.add_vertex(cant[i][0])
	st.generate_tangents()
	return st.commit()


func rampa(larg: float, alto: float, comp: float, topo: Vector3, giro: float, mat := "palco") -> void:
	# topo = meio da beirada de cima; desce na direção +Z girada
	var ang := atan2(alto, comp)
	var b := Basis(Vector3.UP, giro)
	var meio := topo + b * Vector3(0, -alto * 0.5, comp * 0.5) - b * (Vector3(0, cos(ang), sin(ang)) * 0.05)
	solido(Vector3(larg, 0.10, sqrt(alto * alto + comp * comp)), meio, mat, Vector3(ang, giro, 0))


func _cenario() -> void:
	_casca()
	_palco()
	_paredao()
	_sala_de_mentira()
	_bastidor()
	_teto_tecnico()
	_poeira_no_ar()
	for p in [Vector3(-2.6, 0.4, 2.2), Vector3(-1.9, 0.4, 2.5), Vector3(-2.3, 1.2, 2.3), Vector3(4.2, 0.4, -2.2)]:
		caixa(p)
	for mi in bola(Vector3(3.2, 0.4, 4.6)).get_children():
		if mi is MeshInstance3D:
			mi.material_override = Materiais.pegar("bola")
	_plataforma = AnimatableBody3D.new() # a Arena mexe nela; aqui fica fora do jogo
	_plataforma.collision_layer = 0
	add_child(_plataforma)


func _casca() -> void:
	var c := (ENTRADA + FUNDO) * 0.5
	var p := ENTRADA - FUNDO
	solido(Vector3(LARG * 2, 0.4, p), Vector3(0, -0.2, c), "piso")
	for s in [-1, 1]:
		solido(Vector3(0.4, 8, p), Vector3(s * (LARG + 0.2), 4, c), "tijolo")
		solido(Vector3(0.14, 1.1, p), Vector3(s * (LARG - 0.07), 0.55, c), "metal_portao")
		solido(Vector3(0.18, 0.09, p), Vector3(s * (LARG - 0.09), 1.13, c), "madeira", Vector3.ZERO, false)
		for i in 5:
			solido(Vector3(0.55, 8, 0.7), Vector3(s * (LARG - 0.27), 4, FUNDO + 3.2 + i * 6.4), "concreto")
	for z in [FUNDO - 0.2, ENTRADA + 0.2]:
		solido(Vector3(LARG * 2 + 0.8, 8, 0.4), Vector3(0, 4, z), "tijolo")
	solido(Vector3(LARG * 2 + 0.8, 0.3, p), Vector3(0, 8.15, c), "metal_preto")
	for i in 7:
		solido(Vector3(LARG * 2, 0.34, 0.16), Vector3(0, 7.8, FUNDO + 2.4 + i * 4.6), "ferrugem", Vector3.ZERO, false)
	peca("portao", Vector3(0, 0, ENTRADA - 0.1), PI)
	# marcas de fita no chão
	for x in [-4.0, 4.0]:
		solido(Vector3(0.07, 0.004, 15), Vector3(x, 0.003, 2.0), "metal_amarelo", Vector3.ZERO, false)
	solido(Vector3(8.0, 0.004, 0.12), Vector3(0, 0.003, 6.0), "branco", Vector3.ZERO, false)
	for p2 in [Vector3(-1.5, 0.004, 0.5), Vector3(1.8, 0.004, -3.4), Vector3(0.4, 0.004, 3.6)]:
		for g in [0.7, -0.87]:
			solido(Vector3(0.42, 0.004, 0.05), p2, "metal_vermelho", Vector3(0, g, 0), false)


func _palco() -> void:
	solido(Vector3(15, PALCO, 8.2), Vector3(0, PALCO * 0.5, -12.2), "palco")
	solido(Vector3(15.04, 0.10, 0.06), Vector3(0, PALCO - 0.05, -8.09), "aluminio", Vector3.ZERO, false)
	rampa(4.4, PALCO, 3.2, Vector3(0, PALCO, -8.1), 0.0)
	# luzes de ribalta
	for i in 10:
		var x := -6.9 + i * 1.53
		if absf(x) < 2.4:
			continue
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.055
		s.height = 0.11
		m.mesh = s
		m.material_override = Materiais.pegar("lampada") if i % 4 != 1 else Materiais.pegar("vidro_olho")
		m.position = Vector3(x, 0.30, -8.07)
		add_child(m)
	# a câmera que vigia
	peca("pedestal", Vector3(-3.3, PALCO, -10.0), 0.4, Vector3(0.7, 1.9, 0.7))
	_cam_pivo = Node3D.new()
	_cam_pivo.position = Vector3(-3.3, PALCO + 1.58, -10.0) # de lado, para não tapar a pupila do apresentador
	add_child(_cam_pivo)
	var c := peca("camera", Vector3.ZERO, 0.0, "")
	c.reparent(_cam_pivo, false)
	_cam_luz = luz_spot(Vector3.ZERO, Vector3(0, -2, 10), Color(1.0, 0.13, 0.07), 6.0, 13, 15, false, 0.9)
	_cam_luz.reparent(_cam_pivo, false)
	_cam_luz.light_specular = 0.12 # o piso brilha: sem isto vira uma mancha vermelha
	_cam_luz.position = Vector3(0, 0, 0.75)
	_cam_luz.rotation = Vector3(0, PI, 0)
	peca("no_ar", Vector3(0, 5.35, -0.9), 0.0, "", Vector3.ZERO, 1.15)
	luz_ponto(Vector3(0, 4.9, -0.2), Color(1.0, 0.16, 0.08), 1.6, 4.5)


func _paredao() -> void:
	var sh: Shader = load("res://shaders/tela.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	# estante de andaime
	for x in [-4.9, -2.45, 0.0, 2.45, 4.9]:
		solido(Vector3(0.07, 4.9, 0.07), Vector3(x, PALCO + 2.45, -15.9), "metal_cinza", Vector3.ZERO, false)
		solido(Vector3(0.07, 4.9, 0.07), Vector3(x, PALCO + 2.45, -15.0), "metal_cinza", Vector3.ZERO, false)
	var y := PALCO + 0.10
	for fila in 5:
		solido(Vector3(10.1, 0.05, 1.0), Vector3(0, y - 0.03, -15.45), "compensado_preto", Vector3.ZERO, false)
		var x := -4.95
		while x < 4.55:
			var op := [["tv_grande", 1.0, 0.82], ["tv_media", 0.78, 0.62], ["tv_grande", 1.0, 0.82], ["tv_pequena", 0.52, 0.42]]
			var e: Array = op[rng.randi() % 4]
			if x + float(e[1]) > 5.05:
				e = op[3]
			elif e[0] == "tv_pequena" and absf(x + 0.3) < 2.2:
				e = op[1] # telas grandes no meio: é onde fica a pupila
			var esc := 0.86 / float(e[2]) if e[0] != "tv_pequena" else 1.0
			var l: float = float(e[1]) * esc
			_tv(sh, rng, e[0], Vector3(x + l * 0.5, y, -15.2 + rng.randf_range(-0.05, 0.05)), rng.randf_range(-0.06, 0.06), esc, 1 if rng.randf() < 0.12 and absf(x) > 2.8 else 0)
			if e[0] == "tv_pequena":
				_tv(sh, rng, e[0], Vector3(x + l * 0.5, y + 0.43, -15.2), rng.randf_range(-0.12, 0.12), esc, 0 if rng.randf() < 0.85 else 2)
			x += l + 0.03
		y += 0.93
	solido(Vector3(15, 5.6, 1.6), Vector3(0, 3.2, -15.6), "metal_preto", Vector3.ZERO, true)
	get_child(get_child_count() - 1).visible = false # só a colisão da estante
	# letreiro de lâmpadas em cima de tudo
	var s := "FORA DO AR"
	var xl := -4.75
	for i in s.length():
		if s[i] == " ":
			xl += 0.55
			continue
		var l := peca("letra_" + s[i], Vector3(xl + 0.5, y + 0.02, -15.25), 0.0, "", Vector3(0, 0, -0.16 if i == 8 else 0.0))
		if i in [3, 8]:
			_piscar_letra(l, rng)
		xl += 1.10
	for x in [-3.2, 0.0, 3.2]:
		luz_ponto(Vector3(x, y + 0.5, -14.2), Color(1.0, 0.70, 0.34), 1.5, 4.5)
	apresentador.luz = luz_ponto(Vector3(0, 3.0, -12.6), Color(1.0, 0.25, 0.14), 1.3, 8.5)
	# TVs soltas pelo estúdio
	_tv(sh, rng, "tv_media", Vector3(-6.6, PALCO, -10.4), 0.55, 1.0, 1)
	_tv(sh, rng, "tv_grande", Vector3(6.5, PALCO, -11.2), -0.5, 1.0, 2)
	_tv(sh, rng, "tv_pequena", Vector3(6.35, PALCO + 0.84, -11.2), -0.3, 1.0, 1)
	_tv(sh, rng, "tv_grande", Vector3(-9.7, 0.0, 0.1), 1.25, 1.0, 1)
	for x in [-9.1, 9.1]:
		peca("cortina", Vector3(x, 0.55, -15.7), 0.0, "", Vector3.ZERO, 1.25)
	peca("cortina", Vector3(-10.5, 0.0, -11.5), PI * 0.5, "", Vector3.ZERO, 1.2)


func _tv(sh: Shader, rng: RandomNumberGenerator, nome: String, pos: Vector3, giro: float, esc: float, modo: int) -> void:
	var n := peca(nome, pos, giro, "" if pos.z < -14.0 else "caixa", Vector3.ZERO, esc)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("modo", modo)
	m.set_shader_parameter("semente", rng.randf() * 50.0)
	m.set_shader_parameter("centro", Vector2(0, PALCO + 2.35))
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "tela":
				mi.set_surface_override_material(i, m)
	if modo == 0:
		telas.append(m)
	elif pos.z > -14.0:
		luz_ponto(pos + Basis(Vector3.UP, giro) * Vector3(0, 0.5, 0.8), Color(0.55, 0.72, 1.0), 0.8, 2.6)


func _sala_de_mentira() -> void:
	var z := -4.6
	peca("painel_janela", Vector3(-8.9, 0, z))
	peca("painel_liso", Vector3(-5.9, 0, z + 0.02), 0.0, "caixa", Vector3(-0.03, 0, 0))
	peca("sofa", Vector3(-8.3, 0, -2.6), 0.12)
	peca("abajur", Vector3(-9.9, 0, -3.3), 0.0, Vector3(0.3, 1.5, 0.3))
	luz_ponto(Vector3(-9.9, 1.5, -3.3), Color(1.0, 0.66, 0.34), 2.6, 5.5, true)
	peca("planta", Vector3(-6.5, 0, -3.5), 0.4, Vector3(0.4, 0.8, 0.4), Vector3.ZERO, 1.25)
	peca("painel_porta", Vector3(-8.4, 0, 5.2), PI * 0.86, "")
	for s in [-1, 1]:
		_parede_invisivel(Vector3(1.0, 3, 0.15), Vector3(-8.4, 1.5, 5.2) + Basis(Vector3.UP, PI * 0.86) * Vector3(s * 1.0, 0, 0), PI * 0.86)
	# atrás da janela, um fundo pintado iluminado
	luz_ponto(Vector3(-8.9, 1.7, -5.6), Color(0.45, 0.62, 1.0), 1.8, 3.0)


func _parede_invisivel(t: Vector3, p: Vector3, giro: float) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Jogador.CAMADA_MUNDO
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = t
	cs.shape = f
	sb.add_child(cs)
	sb.position = p
	sb.rotation.y = giro
	add_child(sb)


func _bastidor() -> void:
	var a := peca("arquibancada", Vector3(7.7, 0, 7.5), -PI * 0.5, "")
	for i in 3:
		_parede_invisivel(Vector3(4, 0.35 * (i + 1), 0.92), a.position + Basis(Vector3.UP, -PI * 0.5) * Vector3(0, 0.175 * (i + 1), -i * 0.9), -PI * 0.5)
	peca("painel_escuro", Vector3(9.2, 0, -3.4), -0.9)
	peca("painel_escuro", Vector3(10.1, 0, -1.2), -1.45)
	peca("painel_liso", Vector3(5.6, 0, 0.6), -0.5, "caixa", Vector3.ZERO, 0.8, {"papel": "d9b48c"})
	peca("painel_janela", Vector3(-3.4, 0, -1.7), 0.35, "", Vector3.ZERO, 0.8, {"papel": "c98d8d"})
	for par in [[Vector3(2.4, 0.8, 0.2), Vector3(0, 0.4, 0)], [Vector3(0.64, 2.4, 0.2), Vector3(-0.88, 1.2, 0)], [Vector3(0.64, 2.4, 0.2), Vector3(0.88, 1.2, 0)]]:
		_parede_invisivel(par[0], Vector3(-3.4, 0, -1.7) + Basis(Vector3.UP, 0.35) * (par[1] as Vector3), 0.35)
	peca("caixa_estrada", Vector3(8.6, 0, -6.0), 0.2)
	peca("caixa_estrada", Vector3(8.5, 0.69, -6.05), 0.05)
	peca("caixa_estrada", Vector3(9.9, 0, -5.2), 1.3)
	peca("caixa_estrada", Vector3(1.9, 0, 1.0), -0.35)
	peca("caixa_estrada", Vector3(-9.4, 0, 9.6), 1.2)
	peca("caixa_estrada", Vector3(-9.2, 0, 11.2), 0.1)
	peca("caixa_estrada", Vector3(-9.3, 0.69, 11.2), 0.3)
	peca("cadeira_diretor", Vector3(4.9, 0, 4.7), PI - 0.5, Vector3(0.6, 0.9, 0.5))
	for t in [[Vector3(6.9, 0, 3.0), 0.3], [Vector3(-5.3, 0, 1.3), 1.0], [Vector3(-6.4, PALCO, -8.9), 0.2], [Vector3(6.2, PALCO, -9.0), 0.8]]:
		peca("tripe", t[0], t[1], Vector3(0.25, 2.4, 0.25))
		var alvo := Vector3(0, 1.0, -2.0)
		var p: Vector3 = (t[0] as Vector3) + Vector3(0, 2.86, 0)
		_canhao(p, alvo, false)
	_parede_do_tempo()
	_marcas()
	_sobras_da_festa()
	_letreiro_aplausos()
	peca("rolo", Vector3(3.6, 0, 7.4), 0.4, "")
	peca("rolo", Vector3(-4.9, 0, -6.6), 2.0, "")
	peca("rolo", Vector3(-7.0, 0, 8.5), 4.0, "")
	peca("microfone", Vector3(-4.4, 3.3, -7.3), PI + 0.5, "")
	# um canhão que despencou e ainda solta faísca
	var q := peca("refletor", Vector3(4.6, 0.30, -5.3), 0.9, "", Vector3(1.2, 0, 0.5), 1.15)
	_faiscas(q.position + Vector3(0, 0.1, 0))


## Pintura gasta no piso: o selo marca o meio da disputa, as setas apontam o palco
func _marcas() -> void:
	for m in [["selo", Vector3(0, 0, 2.2), 4.6, 0.0], ["seta", Vector3(0, 0, -3.4), 1.25, 0.0], ["risco", Vector3(1.6, 0, 3.8), 5.0, 0.6], ["risco", Vector3(-3.0, 0, 5.4), 5.0, 2.2], ["risco", Vector3(-0.6, 0, -1.2), 4.5, 4.0], ["risco", Vector3(5.6, 0, -2.4), 4.5, 1.4], ["risco", Vector3(-0.4, 0, 10.4), 5.0, 3.0]]:
		var d := Decal.new()
		d.texture_albedo = Textura.ler(Materiais.PASTA + "marca_%s.png" % m[0])
		d.size = Vector3(m[2], 0.30, m[2])
		d.position = (m[1] as Vector3) + Vector3(0, 0.02, 0)
		d.rotation.y = m[3]
		d.upper_fade = 0.0
		d.lower_fade = 0.0
		d.cull_mask = 1 # não pinta os bonecos
		d.normal_fade = 0.6
		d.modulate = Color(0.74, 0.74, 0.74) if m[0] == "selo" else Color(0.8, 0.8, 0.8)
		add_child(d)


## O programa acabou e ninguém varreu: confete velho nos cantos
func _sobras_da_festa() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.035)
	q.orientation = PlaneMesh.FACE_Y
	mm.mesh = q
	mm.instance_count = 520
	for i in mm.instance_count:
		var x := rng.randfn(0.0, 1.0) * 3.2
		var z := rng.randf_range(-7.6, 13.5)
		if i % 2 == 0: # junta perto das paredes
			x = (LARG - absf(rng.randfn(0.0, 0.9)) - 0.25) * (1.0 if rng.randf() < 0.5 else -1.0)
		var b := Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25)))
		mm.set_instance_transform(i, Transform3D(b, Vector3(clampf(x, -LARG + 0.3, LARG - 0.3), 0.012, z)))
		mm.set_instance_color(i, (Efeitos.CORES[rng.randi() % 5] as Color).darkened(rng.randf_range(0.35, 0.6)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visibility_range_end = 16.0
	add_child(n)


## Letreiro em cima da arquibancada: acende quando o apresentador ri de um tombo
func _letreiro_aplausos() -> void:
	var base := Node3D.new()
	base.position = Vector3(LARG - 0.20, 3.35, 7.5)
	base.rotation.y = -PI * 0.5
	add_child(base)
	var cx := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(3.3, 0.72, 0.16)
	cx.mesh = b
	cx.material_override = Materiais.pegar("plastico_preto")
	base.add_child(cx)
	var tx := Label3D.new()
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Montserrat.ttf")
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	tx.font = fv
	tx.text = "APLAUSOS"
	tx.font_size = 96
	tx.outline_size = 0
	tx.pixel_size = 0.0049
	tx.double_sided = false
	tx.position.z = 0.09
	base.add_child(tx)
	_aplauso = [tx, luz_ponto(Vector3(LARG - 1.3, 3.1, 7.5), Color(1.0, 0.78, 0.45), 0.0, 5.0)]


## Cenário da previsão do tempo, com sol e nuvem de madeira pendurados
func _parede_do_tempo() -> void:
	luz_spot(Vector3(4.6, 4.6, 3.4), Vector3(5.7, 1.2, 0.5), Color(1.0, 0.86, 0.66), 9.0, 8, 34, false, 0.3)
	luz_spot(Vector3(4.2, 6.0, 9.0), Vector3(8.6, 0.8, 7.4), Color(1.0, 0.74, 0.48), 12.0, 10, 38, false, 0.5)
	luz_spot(Vector3(-7.2, 5.2, 1.4), Vector3(-7.6, 0.9, -3.6), Color(1.0, 0.80, 0.58), 15.0, 10, 36, true, 0.5)


func _canhao(pos: Vector3, alvo: Vector3, aceso: bool) -> Node3D:
	var r := peca("refletor", pos, 0.0, "")
	var d := alvo - pos
	r.rotation.y = atan2(d.x, d.z)
	# o corpo do canhão já aponta para a frente; inclina o conjunto todo em torno do gancho
	r.rotate_object_local(Vector3.RIGHT, clampf(atan2(-d.y, Vector2(d.x, d.z).length()), 0.0, 1.2) * 0.9)
	if not aceso:
		for mi: MeshInstance3D in r.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name == "vidro_luz":
					mi.set_surface_override_material(i, Materiais.pegar("ceramica"))
	return r


func _teto_tecnico() -> void:
	for z in [-7.6, -1.0, 5.6]:
		for x in [-7.5, -4.5, -1.5, 1.5, 4.5, 7.5]:
			peca("trelica", Vector3(x, 6.1, z), 0.0, "")
		for x in [-8.8, -3.0, 3.0, 8.8]:
			solido(Vector3(0.03, 1.8, 0.03), Vector3(x, 7.1, z), "metal_cinza", Vector3.ZERO, false)
	for x in [-9.1, 9.1]:
		for i in 9:
			peca("duto", Vector3(x, 6.9, FUNDO + 2.2 + i * 3.0), PI * 0.5, "")
	# canhões: [posição, alvo, aceso, cor, energia, sombra, neblina]
	var quente := Color(1.0, 0.80, 0.56)
	var frio := Color(0.52, 0.72, 1.0)
	for c in [
		[Vector3(-2.2, 5.95, -1.0), Vector3(-0.6, 0, -4.6), true, quente, 19.0, true, 1.6],
		[Vector3(2.4, 5.95, 5.6), Vector3(0.4, 0, 2.2), true, quente, 19.5, true, 1.3],
		[Vector3(-4.6, 5.95, 5.6), Vector3(-6.6, 0, 1.4), true, Color(1.0, 0.72, 0.44), 17.0, false, 0.6],
		[Vector3(5.6, 5.95, -1.0), Vector3(6.4, 0, 3.6), true, frio, 18.0, false, 0.7],
		[Vector3(-5.2, 5.95, -7.6), Vector3(-2.0, PALCO, -11.6), true, quente, 22.0, true, 0.8],
		[Vector3(5.2, 5.95, -7.6), Vector3(2.0, PALCO, -11.6), true, frio, 22.0, true, 0.8],
		[Vector3(0.9, 5.95, -1.0), Vector3(0.9, 0, 0.5), false, quente, 0.0, false, 0.0],
		[Vector3(-7.4, 5.95, -1.0), Vector3(-7.6, 0, -3.0), false, quente, 0.0, false, 0.0],
		[Vector3(7.7, 5.95, 5.6), Vector3(7.7, 0, 6.4), false, quente, 0.0, false, 0.0],
		[Vector3(-1.4, 5.95, 5.6), Vector3(-1.4, 0, 7.0), false, quente, 0.0, false, 0.0],
	]:
		_canhao(c[0], c[1], c[2])
		if c[2]:
			var d: Vector3 = ((c[1] as Vector3) - (c[0] as Vector3)).normalized()
			luz_spot((c[0] as Vector3) + Vector3(0, -0.42, 0) + d * 0.25, c[1], c[3], c[4], 13, 36, c[5], c[6])
	# contraluz azul vindo de trás do público: recorta os bonecos
	luz_spot(Vector3(0, 7.2, 13.5), Vector3(0, 0.6, 1.0), Color(0.46, 0.60, 1.0), 6.0, 24, 44, false, 0.25)
	luz_spot(Vector3(0, 6.8, -6.9), Vector3(0, 0.6, 2.5), Color(1.0, 0.50, 0.36), 4.0, 15, 46, false, 0.15)


func luz_spot(pos: Vector3, alvo: Vector3, cor: Color, e: float, alcance: float, ang: float, sombra: bool, neblina: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	add_child(l)
	l.look_at_from_position(pos, alvo, Vector3.UP if absf((alvo - pos).normalized().y) < 0.99 else Vector3.RIGHT)
	l.light_color = cor
	l.light_energy = e
	l.spot_range = alcance
	l.spot_angle = ang
	l.spot_angle_attenuation = 0.7
	l.spot_attenuation = 0.9
	l.light_volumetric_fog_energy = neblina
	l.light_size = 0.08 if sombra else 0.0
	l.shadow_enabled = sombra
	l.shadow_blur = 1.6
	l.shadow_bias = 0.025
	l.shadow_normal_bias = 0.35
	l.set_meta("sombra", sombra)
	return l


func luz_ponto(pos: Vector3, cor: Color, e: float, alcance: float, sombra := false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = cor
	l.light_energy = e
	l.omni_range = alcance
	l.omni_attenuation = 1.2
	l.shadow_enabled = sombra
	l.light_specular = 0.6
	l.light_volumetric_fog_energy = 0.7
	add_child(l)
	return l


func _piscar_letra(l: Node3D, rng: RandomNumberGenerator) -> void:
	for mi: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(i).resource_name == "lampada":
				var m: StandardMaterial3D = Materiais.pegar("lampada").duplicate()
				mi.set_surface_override_material(i, m)
				_piscantes.append([m, 5.0, rng.randf() * 9.0])


func _faiscas(onde: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.amount = 26
	c.lifetime = 0.7
	c.explosiveness = 0.85
	c.position = onde
	var b := BoxMesh.new()
	b.size = Vector3(0.012, 0.07, 0.012)
	c.mesh = b
	c.material_override = Materiais.aceso(Color(1.0, 0.72, 0.3), 12.0)
	c.direction = Vector3(-0.3, 1, 0.4)
	c.spread = 50.0
	c.initial_velocity_min = 1.5
	c.initial_velocity_max = 4.5
	c.gravity = Vector3(0, -12, 0)
	c.particle_flag_align_y = true
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	var l := luz_ponto(onde + Vector3(0, 0.3, 0), Color(1.0, 0.75, 0.4), 0.0, 3.0)
	_piscantes.append([l, 3.0, 2.0])


func _poeira_no_ar() -> void:
	var c := CPUParticles3D.new()
	c.amount = 260
	c.lifetime = 14.0
	c.preprocess = 14.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(9, 2.6, 12)
	c.position = Vector3(0, 2.9, -1)
	var q := QuadMesh.new()
	q.size = Vector2(0.018, 0.018)
	c.mesh = q
	var m := Efeitos._mat_fumaca(Color(1, 0.95, 0.85, 0.55))
	m.proximity_fade_enabled = false
	c.material_override = m
	c.direction = Vector3(1, 0.1, 0.3)
	c.spread = 180.0
	c.gravity = Vector3.ZERO
	c.initial_velocity_min = 0.02
	c.initial_velocity_max = 0.12
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)


func caixa(pos: Vector3) -> Objeto:
	var o := super(pos)
	for f in o.get_children():
		if f is MeshInstance3D:
			f.queue_free()
	var m := peca("caixote", Vector3.ZERO, 0.0, "")
	m.reparent(o, false)
	return o


# --- luz geral ---

func _luz() -> void:
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.01, 0.012, 0.02)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.40, 0.47, 0.66)
	a.ambient_light_energy = 0.75
	a.tonemap_mode = Environment.TONE_MAPPER_AGX
	a.tonemap_exposure = 1.45
	a.tonemap_agx_contrast = 1.35
	a.glow_enabled = true
	a.glow_intensity = 0.55
	a.glow_bloom = 0.04
	a.glow_hdr_threshold = 1.1
	a.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	a.ssao_radius = 0.9
	a.ssao_intensity = 2.2
	a.ssao_light_affect = 0.12
	a.volumetric_fog_density = 0.016
	a.volumetric_fog_albedo = Color(0.82, 0.86, 0.95)
	a.volumetric_fog_ambient_inject = 0.12
	a.volumetric_fog_anisotropy = 0.55
	a.volumetric_fog_length = 34.0
	a.adjustment_enabled = true
	a.adjustment_contrast = 1.06
	a.adjustment_saturation = 1.14
	ambiente = a
	var we := WorldEnvironment.new()
	we.environment = a
	add_child(we)
	# reflexo e luz rebatida: uma foto da sala, tirada uma vez só
	for z in [-9.0, 5.0]:
		var s := ReflectionProbe.new()
		s.size = Vector3(LARG * 2 + 1, 9, 18)
		s.position = Vector3(0, 4.2, z)
		s.origin_offset = Vector3(0, -1.9, 0)
		s.box_projection = true
		s.interior = true
		s.ambient_mode = ReflectionProbe.AMBIENT_ENVIRONMENT
		s.update_mode = ReflectionProbe.UPDATE_ONCE
		s.max_distance = 40.0
		s.blend_distance = 3.0
		add_child(s)


func _process(delta: float) -> void:
	var j := jogadores[no_comando]
	var alvo := j.global_position
	apresentador.atualizar(delta, alvo)
	if not _aplauso.is_empty():
		_t_aplauso -= delta
		var ac := 1.0 if _t_aplauso > 0.0 and fmod(_t_aplauso, 0.60) > 0.18 else 0.0
		(_aplauso[0] as Label3D).modulate = Color(5.0, 3.6, 1.7) if ac > 0.0 else Color(0.20, 0.15, 0.09)
		(_aplauso[1] as OmniLight3D).light_energy = ac * 2.2
	# a câmera segue quem está jogando
	var d := alvo + Vector3.UP - _cam_pivo.global_position
	_cam_pivo.rotation.y = lerp_angle(_cam_pivo.rotation.y, atan2(d.x, d.z), 1.0 - exp(-2.5 * delta))
	_cam_pivo.rotation.x = lerpf(_cam_pivo.rotation.x, clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.3, 0.6), 1.0 - exp(-2.5 * delta))
	var t := Time.get_ticks_msec() * 0.001
	for p in _piscantes:
		var v := 1.0 if sin(t * 2.3 + p[2]) + sin(t * 7.1 + p[2] * 3.0) + sin(t * 31.0) * 0.6 > 0.2 else 0.06
		if p[0] is Light3D:
			(p[0] as Light3D).light_energy = p[1] * (1.0 if v > 0.5 and fmod(t, 1.4) < 0.25 else 0.0)
		else:
			(p[0] as StandardMaterial3D).emission_energy_multiplier = p[1] * v
