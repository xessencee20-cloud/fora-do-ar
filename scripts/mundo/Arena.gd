class_name Arena
extends Node3D
## Cenário cinza para acertar o boneco antes de fazer qualquer prova.
## Todo caminho tem rampa: o que um faz a pé, o outro faz de cadeira.

const QUEDA := -7.0

var jogadores: Array[Jogador] = []
var controles: Controles
var camera: CameraJogo
var efeitos: Efeitos
var painel: Painel
var robo := Robo.new()
var no_comando := 0
var sozinho := true # falso nos testes e nas fotos
var _plataforma: AnimatableBody3D
var _t := 0.0
var _objetos := []
var ambiente: Environment
var neblina_baixo := [Color(0.05, 0.055, 0.075), 0.012] # no nível baixo, a neblina simples faz o papel da outra


func _ready() -> void:
	Sons.entrar()
	_luz()
	_cenario()
	efeitos = Efeitos.new()
	add_child(efeitos)
	camera = CameraJogo.new()
	add_child(camera)
	camera.current = true
	efeitos.tremer.connect(camera.tremer)
	efeitos.coice.connect(camera.coice)
	controles = Controles.new()
	controles.camera = camera
	add_child(controles)
	nascer("buiu", Vector3(-1.2, 0.05, 2.0), 0.0)
	nascer("essency", Vector3(1.2, 0.05, 2.0), 0.0)
	robo.centro = Vector3(0, 0, 0)
	var tela := CanvasLayer.new()
	add_child(tela)
	painel = Painel.new()
	tela.add_child(painel)
	comandar(0)
	if sozinho:
		Qualidade.carregar()
		Qualidade.aplicar(Qualidade.atual, self, false)
	if sozinho and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func nascer(id: String, onde: Vector3, olhar: float) -> Jogador:
	var j := Jogador.new()
	j.id_personagem = id
	j.name = id
	add_child(j)
	j.global_position = onde
	j.frente = olhar
	var c := Corpo.new()
	j.add_child(c)
	c.montar(j)
	j.set_meta("corpo", c)
	j.set_meta("inicio", [onde, olhar])
	efeitos.escutar(j)
	Qualidade.vestir(c)
	jogadores.append(j)
	camera.todos = jogadores
	return j


func comandar(i: int) -> void:
	no_comando = i
	for k in jogadores.size():
		jogadores[k].fonte = controles.comando if k == i else robo.comando
		(jogadores[k].get_meta("corpo") as Corpo).esmaecer(0.0)
	robo.inimigo = jogadores[i]
	camera.seguir(jogadores[i])
	painel.jogador = jogadores[i]


func _unhandled_key_input(e: InputEvent) -> void:
	if not sozinho or not e.is_pressed() or e.is_echo():
		return
	match (e as InputEventKey).physical_keycode:
		KEY_TAB:
			comandar((no_comando + 1) % jogadores.size())
		KEY_R:
			robo.modo = ((robo.modo + 1) % 3) as Robo.Modo
			painel.modo_robo = ["PARADO", "PASSEIA", "BRIGA"][robo.modo]
		KEY_F1, KEY_F2, KEY_F3:
			Qualidade.aplicar((e as InputEventKey).physical_keycode - KEY_F1 as Qualidade.Nivel, self)
		KEY_P: # primeira prova, em teste
			get_tree().change_scene_to_file("res://scenes/provas/LuzVermelha.tscn")
		KEY_V: # compara o acabamento novo com o antigo na mesma partida
			Visual.novo = not Visual.novo
		KEY_MINUS, KEY_KP_SUBTRACT:
			Sons.mudar_volume(-1)
		KEY_EQUAL, KEY_KP_ADD:
			Sons.mudar_volume(1)
		KEY_M:
			Sons.mudar_volume(0)
		KEY_H:
			painel.ajuda = not painel.ajuda


func _physics_process(delta: float) -> void:
	_t += delta
	_plataforma.position = Vector3(18.5 + sin(_t * 0.7) * 4.0, -0.25, -4.0)
	for j in jogadores:
		if j.global_position.y < QUEDA and not j.has_meta("fora"):
			j.set_meta("fora", true)
			efeitos.sumir(j.global_position + Vector3.UP * 3.0, Elenco.achar(j.id_personagem)["cor"])
			get_tree().create_timer(1.1).timeout.connect(_voltar.bind(j))
	for o in _objetos:
		if (o[0] as Objeto).global_position.y < QUEDA * 2.0 and (o[0] as Objeto).dono == null:
			(o[0] as Objeto).linear_velocity = Vector3.ZERO
			(o[0] as Objeto).angular_velocity = Vector3.ZERO
			(o[0] as Objeto).global_position = o[1] + Vector3.UP * 2.0


func _voltar(j: Jogador) -> void:
	j.remove_meta("fora")
	j.renascer(j.get_meta("inicio")[0] + Vector3.UP * 0.6, j.get_meta("inicio")[1])


# --- cenário ---

const GRADE := """
shader_type spatial;
uniform vec3 cor : source_color = vec3(0.5);
uniform float linha = 0.25;
varying vec3 mundo;
varying vec3 normal_m;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_m = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float grade(vec2 p, float passo, float largura) {
	vec2 q = p / passo;
	vec2 d = fwidth(q);
	vec2 g = abs(fract(q - 0.5) - 0.5);
	vec2 l = smoothstep(vec2(largura) + d, vec2(largura) - d * 0.2, g);
	return max(l.x, l.y) * clamp(1.2 - max(d.x, d.y) * 3.0, 0.0, 1.0);
}
void fragment() {
	vec3 a = abs(normal_m);
	vec2 p = a.y > max(a.x, a.z) ? mundo.xz : (a.x > a.z ? mundo.zy : mundo.xy);
	float g = max(grade(p, 1.0, 0.012), grade(p, 5.0, 0.006) * 1.6);
	vec2 c = floor(p);
	float xad = mod(c.x + c.y, 2.0) * 0.045;
	ALBEDO = cor * (0.97 + xad) * (1.0 - g * linha);
	ROUGHNESS = 0.72 - xad;
	SPECULAR = 0.35;
}
"""
static var _sh: Shader


static func material(cor: Color, linha := 0.35) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = GRADE
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("linha", linha)
	return m


func bloco(tam: Vector3, pos: Vector3, cor: Color, giro := Vector3.ZERO, corpo: PhysicsBody3D = null) -> PhysicsBody3D:
	if corpo == null:
		corpo = StaticBody3D.new()
		corpo.collision_layer = Jogador.CAMADA_MUNDO
		corpo.collision_mask = 0
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.material_override = material(cor)
	corpo.add_child(mi)
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = tam
	cs.shape = f
	corpo.add_child(cs)
	corpo.position = pos
	corpo.rotation = giro
	add_child(corpo)
	return corpo


func _cenario() -> void:
	var claro := Color(0.60, 0.61, 0.63)
	var medio := Color(0.42, 0.43, 0.46)
	var laranja := Color(0.95, 0.48, 0.14)
	bloco(Vector3(26, 1, 26), Vector3(0, -0.5, 0), claro)
	# faixa de perigo na beirada
	for s in [-1, 1]:
		bloco(Vector3(26, 0.02, 0.35), Vector3(0, 0.005, s * 12.82), laranja)
		bloco(Vector3(0.35, 0.02, 25.3), Vector3(s * 12.82, 0.005, 0), laranja)
	# plataforma alta com rampa: rodas e pés usam o mesmo caminho
	bloco(Vector3(6, 1.5, 5), Vector3(-8.5, 0.75, -8.5), medio)
	var ang := atan2(1.5, 5.5)
	bloco(Vector3(3.0, 0.3, sqrt(5.5 * 5.5 + 1.5 * 1.5)), Vector3(-8.5, 0.75 - 0.15 * cos(ang), -3.25 - 0.15 * sin(ang)), medio, Vector3(ang, 0, 0))
	# canto fechado, para testar a câmera
	bloco(Vector3(7, 3.2, 0.4), Vector3(7.5, 1.6, 9.5), medio)
	bloco(Vector3(0.4, 3.2, 5.5), Vector3(10.8, 1.6, 6.55), medio)
	# túnel baixo: só passa agachado (vão de 1,30 m)
	bloco(Vector3(2.6, 0.35, 4.5), Vector3(-7.5, 1.475, 6.5), laranja)
	bloco(Vector3(0.3, 1.5, 4.5), Vector3(-8.95, 0.75, 6.5), medio)
	bloco(Vector3(0.3, 1.5, 4.5), Vector3(-6.05, 0.75, 6.5), medio)
	# blocos de pulo: 0,5 / 1,0 m
	bloco(Vector3(1.8, 0.5, 1.8), Vector3(4.0, 0.25, -5.0), medio)
	bloco(Vector3(1.8, 1.0, 1.8), Vector3(6.2, 0.5, -7.0), medio)
	# ilha do outro lado, com plataforma que vai e vem
	bloco(Vector3(7, 1, 8), Vector3(28.5, -0.5, -4), claro)
	_plataforma = AnimatableBody3D.new()
	_plataforma.collision_layer = Jogador.CAMADA_MUNDO
	_plataforma.collision_mask = 0
	_plataforma.sync_to_physics = true
	bloco(Vector3(3.4, 0.5, 3.4), Vector3(18.5, -0.25, -4), laranja, Vector3.ZERO, _plataforma)
	# coisas para agarrar
	for p in [Vector3(3.5, 0.4, 5.0), Vector3(4.4, 0.4, 5.4), Vector3(3.9, 1.2, 5.2), Vector3(-3.5, 0.4, -2.5)]:
		caixa(p)
	for p in [Vector3(-2.5, 0.4, 7.5), Vector3(8.0, 0.4, 0.5)]:
		bola(p)


func _registrar(o: Objeto, pos: Vector3) -> Objeto:
	o.position = pos
	o.bateu.connect(func(f, q): Sons.tocar("madeira", q, f))
	add_child(o)
	_objetos.append([o, pos])
	return o


func caixa(pos: Vector3) -> Objeto:
	var o := Objeto.new()
	o.mass = 4.0
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE * 0.74
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.72, 0.52, 0.30)
	m.roughness = 0.75
	mi.material_override = m
	o.add_child(mi)
	var mb := StandardMaterial3D.new()
	mb.albedo_color = Color(0.42, 0.28, 0.15)
	mb.roughness = 0.8
	for s in [-1, 1]:
		for e in [Vector3(0.78, 0.10, 0.78)]:
			var t := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = e
			t.mesh = bm
			t.material_override = mb
			t.position.y = s * 0.33
			o.add_child(t)
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3.ONE * 0.76
	cs.shape = f
	o.add_child(cs)
	return _registrar(o, pos)


func bola(pos: Vector3) -> Objeto:
	var o := Objeto.new()
	o.mass = 2.0
	o.angular_damp = 0.8
	var mf := PhysicsMaterial.new()
	mf.bounce = 0.6
	o.physics_material_override = mf
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.40
	s.height = 0.80
	mi.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.90, 0.22, 0.25)
	m.roughness = 0.35
	mi.material_override = m
	o.add_child(mi)
	var cs := CollisionShape3D.new()
	var f := SphereShape3D.new()
	f.radius = 0.40
	cs.shape = f
	o.add_child(cs)
	return _registrar(o, pos)


func _luz() -> void:
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.10, 0.115, 0.145)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.74, 0.78, 0.86)
	a.ambient_light_energy = 0.55
	a.tonemap_mode = Environment.TONE_MAPPER_AGX
	a.tonemap_exposure = 1.15
	a.ssao_enabled = true
	a.ssao_radius = 0.8
	a.ssao_intensity = 2.0
	a.glow_enabled = true
	a.glow_intensity = 0.35
	a.fog_enabled = true
	a.fog_light_color = Color(0.10, 0.115, 0.145)
	a.fog_density = 0.0
	a.fog_height = -2.0
	a.fog_height_density = 0.35
	var we := WorldEnvironment.new()
	we.environment = a
	ambiente = a
	add_child(we)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-55, 35, 0)
	s.light_color = Color(1.0, 0.94, 0.84)
	s.light_energy = 1.7
	s.light_angular_distance = 1.5
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 45.0
	s.shadow_blur = 1.2
	s.shadow_bias = 0.03
	s.shadow_normal_bias = 0.6
	add_child(s)
	var r := DirectionalLight3D.new()
	r.rotation_degrees = Vector3(-25, -130, 0)
	r.light_color = Color(0.55, 0.72, 1.0)
	r.light_energy = 0.55
	add_child(r)
