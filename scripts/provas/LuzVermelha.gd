class_name LuzVermelha
extends Estudio
## Luz Vermelha: noventa metros em linha reta até o Vovô, de 2 a 7 pessoas, com robôs nas vagas.
## As regras estão em RegraLuz.gd; aqui fica o campo de mentira, o que se vê e o que se ouve.
## R recomeça, P volta ao modo livre, TAB escolhe o boneco antes da largada.

const PAREDE := 25.0
const ALTO := 30.0
const FRENTE := 58.0
const TRAS := -80.0
const CERCA := 16.3
const VOVO_Z := -63.5
const TAM := 1.28 # em cima da escala do Gigante: uns 22 m

var regra := RegraLuz.new()
var vovo: Gigante
var placar: PainelProva
var participantes := 7
var semente := 0 # 0 = sorteia
var automatico := false # testes: todo mundo é robô
var _robos: Array[RoboLuz] = []
var _pronta := false
var _vista := ""
var _cine: Camera3D
var _chinelos := [] # [nó, jogador, tempo, de onde saiu, girando]
var _relogio: Array[Label3D] = []
var _t_olho := 0.0
var _alvo_olho: Jogador


func _ready() -> void:
	neblina_baixo = [Color(0.62, 0.70, 0.76), 0.0016]
	super()
	for p in Elenco.LISTA:
		if jogadores.size() >= participantes:
			break
		if not jogadores.any(func(j): return j.id_personagem == p["id"]):
			nascer(p["id"], Vector3(0, 0.05, 47), PI)
	regra.fase_mudou.connect(_fase_mudou)
	regra.cantou.connect(_cantou)
	regra.flagrado.connect(_flagrado)
	regra.acertado.connect(_acertado)
	regra.saiu.connect(_saiu)
	regra.chegou.connect(_chegou)
	regra.acabou.connect(_acabou)
	_cine = Camera3D.new()
	_cine.far = 220.0
	add_child(_cine)
	painel.ajuda = false
	painel.na_prova = true
	placar = PainelProva.new()
	placar.prova = self
	painel.get_parent().add_child(placar)
	_pronta = true
	recomecar()


# --- campo ---

func _cenario() -> void:
	_plataforma = AnimatableBody3D.new() # a Arena mexe nela; aqui fica fora do jogo
	_plataforma.collision_layer = 0
	add_child(_plataforma)
	_galpao()
	_cercas()
	_grama()
	_fundo_de_madeira()
	_equipe()
	_castigo()
	vovo = Gigante.new()
	add_child(vovo)
	vovo.scale *= TAM
	vovo.position = Vector3(0, 0.62 * vovo.scale.y * 1.4, VOVO_Z)


func _galpao() -> void:
	var meio := (FRENTE + TRAS) * 0.5
	var comp := FRENTE - TRAS
	solido(Vector3(PAREDE * 2, 0.4, comp), Vector3(0, -0.2, meio), "piso")
	var ch := get_child(get_child_count() - 1) as MeshInstance3D
	var mc := ShaderMaterial.new()
	mc.shader = load("res://shaders/campo.gdshader")
	mc.set_shader_parameter("sujeira", Textura.ler(Materiais.PASTA + "sujeira.webp"))
	mc.set_shader_parameter("largada", RegraLuz.LARGADA_Z)
	mc.set_shader_parameter("chegada", RegraLuz.CHEGADA_Z)
	mc.set_shader_parameter("meia", RegraLuz.LADO)
	ch.material_override = mc
	ch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mp := ShaderMaterial.new()
	mp.shader = load("res://shaders/pintura.gdshader")
	mp.set_shader_parameter("sujeira", Textura.ler(Materiais.PASTA + "sujeira.webp"))
	mp.set_shader_parameter("madeira", Textura.ler(Materiais.PASTA + "compensado_cor.webp"))
	for q in [[Vector3(-PAREDE, ALTO * 0.5, meio), PI * 0.5, comp], [Vector3(PAREDE, ALTO * 0.5, meio), -PI * 0.5, comp], [Vector3(0, ALTO * 0.5, TRAS), 0.0, PAREDE * 2], [Vector3(0, ALTO * 0.5, FRENTE), PI, PAREDE * 2]]:
		var m := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(q[2], ALTO)
		m.mesh = qm
		m.material_override = mp
		m.position = q[0]
		m.rotation.y = q[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		_parede_invisivel(Vector3(q[2], ALTO, 0.5), (q[0] as Vector3) - Basis(Vector3.UP, q[1]).z * 0.25, q[1])
	# teto de estúdio: treliça, caixas de luz e cabos. Não faz sombra, senão apagaria o "sol"
	var antes := get_child_count()
	solido(Vector3(PAREDE * 2, 0.3, comp), Vector3(0, ALTO + 0.15, meio), "metal_preto", Vector3.ZERO, false)
	var luz := Materiais.aceso(Color(1.0, 0.95, 0.84), 2.6)
	var z := FRENTE - 8.0
	while z > TRAS + 4.0:
		for dy in [0.0, 1.1]:
			solido(Vector3(PAREDE * 2, 0.16, 0.16), Vector3(0, ALTO - 2.6 + dy, z), "aluminio", Vector3.ZERO, false)
		for i in 20:
			solido(Vector3(0.09, 1.5, 0.09), Vector3(-PAREDE + 1.25 + i * 2.5, ALTO - 2.05, z), "aluminio", Vector3(0, 0, 0.75 if i % 2 == 0 else -0.75), false)
		for x in [-15.0, -5.0, 5.0, 15.0]:
			solido(Vector3(6.4, 0.5, 3.4), Vector3(x, ALTO - 1.35, z - 5.5), "metal_preto", Vector3.ZERO, false)
			var c := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(5.9, 0.06, 2.9)
			c.mesh = b
			c.material_override = luz
			c.position = Vector3(x, ALTO - 1.62, z - 5.5)
			add_child(c)
		z -= 11.0
	for i in range(antes, get_child_count()):
		if get_child(i) is MeshInstance3D:
			(get_child(i) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# metros pintados no chão
	for i in range(1, 9):
		for s in [-1.0, 1.0]:
			_letreiro("%d" % (i * 10), Vector3(s * 13.3, 0.015, RegraLuz.CHEGADA_Z + i * 10 + 0.95), Vector3(-PI * 0.5, 0, 0), 1.5, Color(0.80, 0.79, 0.74), true)
	_letreiro("CHEGADA", Vector3(0, 0.015, RegraLuz.CHEGADA_Z + 3.0), Vector3(-PI * 0.5, 0, 0), 2.6, Color(0.80, 0.79, 0.74), true)
	_letreiro("LARGADA", Vector3(0, 0.015, RegraLuz.LARGADA_Z - 1.9), Vector3(-PI * 0.5, 0, 0), 1.9, Color(0.80, 0.79, 0.74), true)


func _letreiro(s: String, pos: Vector3, giro: Vector3, alto: float, cor: Color, sombreado: bool) -> Label3D:
	var l := Label3D.new()
	var fv := FontVariation.new()
	fv.base_font = load("res://assets/fonts/Montserrat.ttf")
	fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 900}
	l.font = fv
	l.text = s
	l.font_size = 128
	l.outline_size = 0
	l.pixel_size = alto / 92.0
	l.double_sided = false
	l.shaded = sombreado
	l.modulate = cor
	l.position = pos
	l.rotation = giro
	l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	add_child(l)
	return l


func _multi(malha: Mesh, mat: Material, lugares: Array, cores := [], ate := 0.0, sombra := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not cores.is_empty()
	mm.mesh = malha
	mm.instance_count = lugares.size()
	for i in lugares.size():
		mm.set_instance_transform(i, lugares[i])
		if not cores.is_empty():
			mm.set_instance_color(i, cores[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.visibility_range_end = ate
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## Cerquinha branca torta dos dois lados e bandeirinhas de festa junina ao longo dela
func _cercas() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var ripas := []
	for s in [-1.0, 1.0]:
		var z := 51.0
		while z > -52.0:
			ripas.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.05, 0.05), PI * 0.5, rng.randfn(0.0, 0.035))).scaled_local(Vector3(1, rng.randf_range(0.93, 1.06), 1)), Vector3(s * CERCA, 0.52, z)))
			z -= 0.42
		for y in [0.34, 0.78]:
			solido(Vector3(0.05, 0.10, 103), Vector3(s * (CERCA + 0.05), y, -0.5), "branco", Vector3.ZERO, false)
		_parede_invisivel(Vector3(0.3, 12, 104), Vector3(s * (CERCA - 0.02), 6, -0.5), 0.0)
	var x := -CERCA
	while x <= CERCA:
		ripas.append(Transform3D(Basis.from_euler(Vector3(0, 0, rng.randfn(0.0, 0.035))), Vector3(x, 0.52, 51.2)))
		x += 0.42
	for y in [0.34, 0.78]:
		solido(Vector3(CERCA * 2, 0.10, 0.05), Vector3(0, y, 51.25), "branco", Vector3.ZERO, false)
	_parede_invisivel(Vector3(CERCA * 2, 12, 0.3), Vector3(0, 6, 51.2), 0.0)
	_parede_invisivel(Vector3(CERCA * 2, 12, 0.3), Vector3(0, 6, -52.6), 0.0)
	# ripa com ponta
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color(0.3, 1, 1))
	var per := [Vector2(-0.07, -0.55), Vector2(0.07, -0.55), Vector2(0.07, 0.42), Vector2(0, 0.55), Vector2(-0.07, 0.42)]
	for f in [1.0, -1.0]:
		st.set_normal(Vector3(0, 0, f))
		st.set_tangent(Plane(1, 0, 0, 1))
		for t in [[0, 1, 2], [0, 2, 4], [2, 3, 4]]:
			for k in (t if f < 0.0 else [t[0], t[2], t[1]]):
				st.set_uv(per[k])
				st.add_vertex(Vector3(per[k].x, per[k].y, f * 0.014))
	for i in 5:
		var a: Vector2 = per[i]
		var b: Vector2 = per[(i + 1) % 5]
		var nn := Vector3((b - a).y, -(b - a).x, 0).normalized()
		st.set_normal(nn)
		for v in [[a, 1], [b, 1], [b, -1], [a, 1], [b, -1], [a, -1]]:
			st.set_uv(v[0])
			st.add_vertex(Vector3(v[0].x, v[0].y, v[1] * 0.014))
	var mb: ShaderMaterial = Materiais.pegar("branco").duplicate()
	_multi(st.commit(), mb, ripas, [], 0.0)
	# postes e bandeirinhas
	var band := []
	var cor := []
	var pal := [Color("e2352f"), Color("f2b61c"), Color("2f7fc4"), Color("3fa34a"), Color("e86a9a"), Color("f3ede0")]
	for s in [-1.0, 1.0]:
		var pos := [50.0, 34.0, 18.0, 2.0, -14.0, -30.0, -46.0]
		for i in pos.size():
			solido(Vector3(0.14, 6.6, 0.14), Vector3(s * (CERCA + 0.35), 3.3, pos[i]), "madeira", Vector3.ZERO, false)
			if i == 0:
				continue
			for k in 25:
				var u := (k + 0.5) / 25.0
				var y := 6.4 - sin(u * PI) * 1.5
				band.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.25, 0.25), PI * 0.5 + rng.randf_range(-0.3, 0.3), cos(u * PI) * 0.28 * s)), Vector3(s * (CERCA + 0.35), y, lerpf(pos[i - 1], pos[i], u))))
				cor.append((pal[rng.randi() % 6] as Color).darkened(rng.randf_range(0.0, 0.22)).srgb_to_linear())
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	sb.set_normal(Vector3(0, 0, 1))
	for v in [Vector2(-0.24, 0), Vector2(0.24, 0), Vector2(0.24, -0.62), Vector2(-0.24, 0), Vector2(0.24, -0.62), Vector2(0, -0.42), Vector2(-0.24, 0), Vector2(0, -0.42), Vector2(-0.24, -0.62)]:
		sb.add_vertex(Vector3(v.x, v.y, 0))
	var mbd := StandardMaterial3D.new()
	mbd.vertex_color_use_as_albedo = true
	mbd.cull_mode = BaseMaterial3D.CULL_DISABLED
	mbd.roughness = 0.9
	mbd.backlight_enabled = true
	mbd.backlight = Color(0.35, 0.32, 0.28)
	_multi(sb.commit(), mbd, band, cor)


## Tufos de grama de plástico, mais densos perto da cerca
func _grama() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := i * 0.9
		var d := Vector3(cos(a), 0, sin(a))
		var lado := Vector3(-d.z, 0, d.x) * 0.014
		var p := d * 0.035
		var alt := 0.10 + 0.05 * fmod(i * 0.37, 1.0)
		for v in [[p - lado, 0.35], [p + lado, 0.35], [p + d * 0.06 + Vector3.UP * alt, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(v[1], v[1], v[1]))
			st.add_vertex(v[0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.75
	m.backlight_enabled = true
	m.backlight = Color(0.25, 0.35, 0.08)
	var malha := st.commit()
	for bz in 9:
		for s in [-1.0, 1.0]:
			var l := []
			var c := []
			for i in 2600:
				var u := rng.randf()
				var x: float = lerpf(5.5, CERCA + 1.2, sqrt(u))
				var b := Basis(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.45, 1.05)
				l.append(Transform3D(b, Vector3(s * x, 0, 51.0 - (bz + rng.randf()) * 11.4)))
				c.append(Color(0.13, 0.33, 0.045).lerp(Color(0.26, 0.42, 0.06), rng.randf()))
			_multi(malha, m, l, c, 30.0, false)


## Peça de compensado recortada. `anel` é o contorno em volta do centro; a tinta clareia para cima e para a esquerda.
func recorte(anel: PackedVector2Array, pos: Vector3, giro: Vector3, claro: String, escuro: String, traco: String, estampa := 0, corda := 0.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var alto := 0.0
	for p in anel:
		alto = maxf(alto, p.length())
	var n := anel.size()
	var aneis := [[1.0, 0.0], [0.90, 1.0], [0.55, 1.0], [0.0, 1.0]]
	var tinta := func(p: Vector2) -> float: return clampf(0.5 + (p.y * 0.8 - p.x * 0.5) / alto * 0.9, 0.0, 1.0)
	for i in n:
		var a := anel[i]
		var b := anel[(i + 1) % n]
		st.set_normal(Vector3(0, 0, 1))
		for k in 3:
			var r0: float = aneis[k][0]
			var r1: float = aneis[k + 1][0]
			var q := [[a * r0, k], [b * r0, k], [b * r1, k + 1], [a * r0, k], [b * r1, k + 1], [a * r1, k + 1]]
			for w in [0, 2, 1, 3, 5, 4]:
				var p: Vector2 = q[w][0]
				st.set_uv(Vector2(0.0 if q[w][1] == 0 else a.length() * 0.10, tinta.call(p)))
				st.add_vertex(Vector3(p.x, p.y, 0.04))
		st.set_normal(Vector3(0, 0, -1))
		for p in [a, b, Vector2.ZERO]:
			st.add_vertex(Vector3(p.x, p.y, -0.04))
		st.set_normal(Vector3(a.x + b.x, a.y + b.y, 0).normalized() * 0.99)
		for v in [[a, 1], [a, -1], [b, 1], [b, 1], [a, -1], [b, -1]]:
			st.add_vertex(Vector3(v[0].x, v[0].y, v[1] * 0.04))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/recorte.gdshader")
	m.set_shader_parameter("claro", Color(claro))
	m.set_shader_parameter("escuro", Color(escuro))
	m.set_shader_parameter("traco", Color(traco))
	m.set_shader_parameter("estampa", estampa)
	mi.material_override = m
	mi.position = pos
	mi.rotation = giro
	add_child(mi)
	if corda > 0.0:
		for s in [-1.0, 1.0]:
			var y := pos.y + corda * 0.3
			solido(Vector3(0.05, ALTO - 2.0 - y, 0.05), Vector3(pos.x + s * corda * 0.45 * cos(giro.y), (ALTO - 2.0 + y) * 0.5, pos.z - s * corda * 0.45 * sin(giro.y)), "madeira", Vector3.ZERO, false)
	return mi


## Contorno da união de bolas, visto do centro. `base`: corta reto embaixo.
static func bolas(lista: Array, base := 99.0, n := 72) -> PackedVector2Array:
	var r := PackedVector2Array()
	for i in n:
		var d := Vector2.from_angle(TAU * i / n)
		var l := 0.05
		for b: Vector3 in lista:
			var c := Vector2(b.x, b.y)
			var p := c.dot(d)
			var h := b.z * b.z - (c - d * p).length_squared()
			if h > 0.0:
				l = maxf(l, p + sqrt(h))
		if d.y < -0.01:
			l = minf(l, base / -d.y)
		r.append(d * l)
	return r


func _fundo_de_madeira() -> void:
	# sol pendurado
	var sol := PackedVector2Array()
	for i in 64:
		sol.append(Vector2.from_angle(TAU * i / 64) * (3.0 if i % 4 < 2 else 4.5 if i % 8 < 4 else 4.0))
	recorte(sol, Vector3(15.5, 20.5, -74), Vector3(0, -0.12, 0), "ffd94a", "f08a1e", "7a3206", 0, 5.0)
	recorte(bolas([Vector3(0, 0, 2.45)]), Vector3(15.5, 20.5, -73.8), Vector3(0, -0.12, 0), "fff0a0", "ffc02e", "c0560c")
	# nuvens penduradas dos dois lados
	for c in [[Vector3(-18.5, 17.5, -30), 0.35, 1.0], [Vector3(19.5, 15.5, -14), -0.5, 0.85], [Vector3(-20, 14.5, 8), 0.7, 0.8], [Vector3(19, 18.5, -46), -0.3, 1.15], [Vector3(-16.5, 22.5, -58), 0.15, 1.2], [Vector3(20.5, 16, 24), -0.9, 0.8]]:
		var k: float = c[2]
		recorte(bolas([Vector3(-2.3, -0.1, 1.3) * k, Vector3(-0.7, 0.6, 1.7) * k, Vector3(1.1, 0.35, 1.5) * k, Vector3(2.5, -0.2, 1.15) * k], 0.9 * k), c[0], Vector3(0, c[1], 0), "fffdf6", "a9c3d6", "5d7f97", 0, 4.0 * k)
	# arvorezona ao lado do Vovô
	for a in [[Vector3(17.5, 0, -66), 1.0, -0.15], [Vector3(-18.5, 0, -70), 0.82, 0.2]]:
		var e: float = a[1]
		recorte(PackedVector2Array([Vector2(-1.5, -5) * e, Vector2(1.6, -5) * e, Vector2(0.9, -1) * e, Vector2(1.0, 4.5) * e, Vector2(-0.9, 4.5) * e, Vector2(-0.8, -1) * e]), (a[0] as Vector3) + Vector3(0, 5 * e, -0.1), Vector3(0, a[2], 0), "a06a3a", "5c3417", "2a1408")
		recorte(bolas([Vector3(-3.0, -0.8, 2.6) * e, Vector3(-1.6, 1.9, 2.7) * e, Vector3(1.4, 2.4, 2.8) * e, Vector3(3.2, 0.0, 2.7) * e, Vector3(0.3, -0.9, 3.0) * e]), (a[0] as Vector3) + Vector3(0, 11.0 * e, 0.1), Vector3(0, a[2], 0), "7fc24a", "21682f", "0e3317")
		for m in [Vector2(-2.4, 1.0), Vector2(1.8, 2.3), Vector2(2.6, -0.9), Vector2(-0.4, -1.2)]:
			recorte(bolas([Vector3(0, 0, 0.5)], 99.0, 20), (a[0] as Vector3) + Vector3(m.x * e, (11.0 + m.y) * e, 0.25), Vector3(0, a[2], 0), "ff5b3c", "a8160f", "4a0705")
	# moitas rente à cerca e ao pedestal
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 22:
		var s := -1.0 if i % 2 == 0 else 1.0
		var k := rng.randf_range(0.55, 1.0)
		var p := Vector3(s * (CERCA + rng.randf_range(1.2, 2.2)), 0.72 * k, 46.0 - i * 4.6)
		if s > 0.0 and absf(p.z - RegraLuz.CASTIGO.z) < 7.0:
			continue
		recorte(bolas([Vector3(-1.3, -0.1, 0.9) * k, Vector3(-0.2, 0.45, 1.1) * k, Vector3(1.1, 0.0, 1.0) * k], 0.75 * k, 48), p, Vector3(0, -s * rng.randf_range(0.5, 1.1), 0), ["8fca4e", "6fb552", "b6cf4a"][i % 3], ["2c7434", "1f6a3e", "5f8a22"][i % 3], "10331a")
	for x in [-12.5, 12.5]:
		recorte(bolas([Vector3(-1.9, -0.1, 1.3), Vector3(-0.2, 0.7, 1.6), Vector3(1.6, 0.0, 1.4)], 1.1, 60), Vector3(x, 1.1, -54.5), Vector3(0, -signf(x) * 0.2, 0), "8fca4e", "2c7434", "10331a")
	# varal do Vovô
	for x in [-23.0, -11.5]:
		solido(Vector3(0.3, 11.5, 0.3), Vector3(x, 5.75, -60), "madeira", Vector3.ZERO, false)
	solido(Vector3(11.5, 0.06, 0.06), Vector3(-17.25, 10.9, -60), "branco", Vector3.ZERO, false)
	var cueca := PackedVector2Array([Vector2(1.45, 1.1), Vector2(-1.45, 1.1), Vector2(-1.9, -1.5), Vector2(-0.35, -1.6), Vector2(0, -0.35), Vector2(0.35, -1.6), Vector2(1.9, -1.5)])
	recorte(cueca, Vector3(-20.6, 9.8, -60), Vector3(0, 0.05, 0.04), "fbf6ea", "cfc8b6", "4a4238", 1)
	recorte(cueca, Vector3(-16.4, 9.8, -60), Vector3(0, -0.06, -0.03), "f6efdd", "cfc8b6", "4a4238", 2)
	for x in [-13.6, -12.5]:
		recorte(PackedVector2Array([Vector2(0.35, 0.9), Vector2(-0.35, 0.9), Vector2(-0.35, -0.5), Vector2(-0.1, -0.95), Vector2(0.95, -0.95), Vector2(0.9, -0.45), Vector2(0.35, -0.2)]), Vector3(x, 10.0, -60), Vector3(0, 0, 0.05), "e9e3d2", "9c9686", "3a352c")


## A equipe de filmagem foi embora e deixou tudo na beirada
func _equipe() -> void:
	for p in [[Vector3(-20.5, 0, 38), 0.3], [Vector3(-21.6, 0, 37), 1.2], [Vector3(-20.7, 0.69, 38), 0.1], [Vector3(21.5, 0, 33), 2.0], [Vector3(-22.2, 0, -8), 0.5], [Vector3(-21.0, 0, -9.5), 1.9], [Vector3(21.8, 0, -24), 0.9]]:
		peca("caixa_estrada", p[0], p[1], "")
	peca("cadeira_diretor", Vector3(-19.4, 0, 33.5), 1.9, "")
	peca("rolo", Vector3(-20.0, 0, 31.5), 0.4, "")
	peca("rolo", Vector3(20.2, 0, 36.0), 2.4, "")
	for t in [Vector3(-19.2, 0, 41), Vector3(19.4, 0, 41), Vector3(-19.5, 0, 12), Vector3(19.5, 0, -18), Vector3(-19.5, 0, -34), Vector3(19.5, 0, -40)]:
		peca("tripe", t, 0.3, "", Vector3.ZERO, 1.5)
		_canhao(t + Vector3(0, 4.25, 0), Vector3(0, 2, t.z - 8.0), false)
	for s in [-1.0, 1.0]:
		peca("pedestal", Vector3(s * 19.2, 0, -49), 0.0, "", Vector3.ZERO, 1.4)
		peca("camera", Vector3(s * 19.2, 2.2, -49), -s * 0.9, "", Vector3.ZERO, 1.4)
	# relógio gigante, pendurado ao lado do Vovô
	solido(Vector3(11.0, 4.6, 0.6), Vector3(-16.2, 16.2, -66), "metal_preto", Vector3(0, 0.16, 0), false)
	for x in [-20.5, -11.9]:
		solido(Vector3(0.07, 9.6, 0.07), Vector3(x, 23.2, -66), "metal_cinza", Vector3.ZERO, false)
	for par in [["8:88", Color(0.10, 0.012, 0.008), 0.0], ["1:30", Color(3.4, 0.22, 0.10), 0.02]]:
		_relogio.append(_letreiro(par[0], Vector3(-16.2, 16.2, -66) + Basis(Vector3.UP, 0.16) * Vector3(0, 0, 0.32 + par[2]), Vector3(0, 0.16, 0), 3.1, par[1], false))


## Quem sai vai para o castigo: um tablado com cercadinho, de frente para a pista
func _castigo() -> void:
	var c := RegraLuz.CASTIGO
	solido(Vector3(3.4, 0.7, 9.6), Vector3(c.x + 0.3, 0.35, c.z), "compensado")
	for z in [-4.7, -2.35, 0.0, 2.35, 4.7]:
		solido(Vector3(0.12, 1.0, 0.12), Vector3(c.x - 1.3, 1.1, c.z + z), "metal_vermelho", Vector3.ZERO, false)
	for y in [1.15, 1.55]:
		solido(Vector3(0.08, 0.08, 9.5), Vector3(c.x - 1.3, y, c.z), "metal_vermelho", Vector3.ZERO, false)
	_parede_invisivel(Vector3(0.2, 3, 9.6), Vector3(c.x - 1.3, 2.2, c.z), 0.0)
	solido(Vector3(0.16, 1.5, 8.4), Vector3(c.x + 2.1, 4.3, c.z), "metal_vermelho", Vector3.ZERO, false)
	for z in [-3.9, 3.9]:
		solido(Vector3(0.14, 5.0, 0.14), Vector3(c.x + 2.25, 2.5, c.z + z), "madeira", Vector3.ZERO, false)
	_letreiro("CASTIGO", Vector3(c.x + 2.0, 4.3, c.z), Vector3(0, -PI * 0.5, 0), 1.05, Color(0.95, 0.90, 0.80), true)


func _luz() -> void:
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.background_color = Color(0.55, 0.66, 0.74)
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.66, 0.78, 1.0)
	a.ambient_light_energy = 0.55
	a.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	a.tonemap_mode = Environment.TONE_MAPPER_AGX
	a.tonemap_exposure = 1.30
	a.tonemap_agx_contrast = 1.35
	a.glow_enabled = true
	a.glow_intensity = 0.45
	a.glow_bloom = 0.02
	a.glow_hdr_threshold = 1.2
	a.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	a.ssao_radius = 1.0
	a.ssao_intensity = 2.0
	a.ssao_light_affect = 0.10
	a.volumetric_fog_density = 0.0022
	a.volumetric_fog_albedo = Color(0.95, 0.93, 0.88)
	a.volumetric_fog_ambient_inject = 0.5
	a.volumetric_fog_anisotropy = 0.3
	a.volumetric_fog_length = 130.0
	a.adjustment_enabled = true
	a.adjustment_contrast = 1.05
	a.adjustment_saturation = 1.18
	ambiente = a
	var we := WorldEnvironment.new()
	we.environment = a
	add_child(we)
	var s := DirectionalLight3D.new() # o "sol": na verdade, o canhão maior do estúdio
	s.rotation_degrees = Vector3(-46, 38, 0)
	s.light_color = Color(1.0, 0.90, 0.74)
	s.light_energy = 2.0
	s.light_angular_distance = 0.8
	s.shadow_enabled = true
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = 110.0
	s.directional_shadow_split_1 = 0.08
	s.directional_shadow_split_2 = 0.20
	s.directional_shadow_split_3 = 0.45
	s.directional_shadow_blend_splits = true
	s.shadow_bias = 0.04
	s.shadow_normal_bias = 1.2
	s.light_volumetric_fog_energy = 0.6
	add_child(s)
	var r := DirectionalLight3D.new() # contraluz frio que recorta todo mundo
	r.rotation_degrees = Vector3(-28, -158, 0)
	r.light_color = Color(0.66, 0.80, 1.0)
	r.light_energy = 0.55
	r.light_specular = 0.3
	r.light_volumetric_fog_energy = 0.0
	add_child(r)


# --- partida ---

func recomecar() -> void:
	var s := semente if semente != 0 else randi() % 100000 + 1
	_robos.clear()
	for c in _chinelos:
		(c[0] as Node3D).queue_free()
	_chinelos.clear()
	for i in jogadores.size():
		var j := jogadores[i]
		if j.has_meta("fora"):
			j.remove_meta("fora")
		(j.get_meta("corpo") as Corpo).gesto = ""
		var p := Vector3((i - (jogadores.size() - 1) * 0.5) * 1.9, 0.05, RegraLuz.LARGADA_Z + 1.4)
		j.set_meta("inicio", [p, PI])
		j.renascer(p, PI)
		_robos.append(RoboLuz.new(regra, s + i * 31))
	regra.comecar(jogadores, s)
	comandar(no_comando)
	_vista = ""
	painel.visible = true
	camera.giro = 0.0
	camera.inclina = 0.13
	placar.limpar()


func comandar(i: int) -> void:
	super(i)
	if not _pronta:
		return
	for k in jogadores.size():
		var base: Callable = controles.comando if k == i and not automatico else _robos[k].comando
		jogadores[k].fonte = func(j: Jogador) -> Comando: return regra.filtrar(j, base.call(j))


func _physics_process(delta: float) -> void:
	super(delta)
	if _pronta:
		regra.passo(delta) # antes dos jogadores: o pai é calculado primeiro


func _unhandled_key_input(e: InputEvent) -> void:
	if not sozinho or not e.is_pressed() or e.is_echo():
		return
	match (e as InputEventKey).physical_keycode:
		KEY_R:
			recomecar()
		KEY_P:
			get_tree().change_scene_to_file("res://scenes/Estudio.tscn")
		KEY_TAB:
			if regra.fase in [RegraLuz.Fase.PREPARO, RegraLuz.Fase.FIM]:
				comandar((no_comando + 1) % jogadores.size())
		_:
			super(e)


# --- o que se vê e se ouve ---

func _fase_mudou(f: RegraLuz.Fase) -> void:
	match f:
		RegraLuz.Fase.PREPARO:
			vovo.curva = 0.0
			vovo.rir()
			Sons.avisar("vovo_ri")
		RegraLuz.Fase.VAI:
			vovo.contar()
		RegraLuz.Fase.ATENCAO:
			vovo.virar()
			Sons.avisar("sinal_atencao", 0.9)
		RegraLuz.Fase.PARA:
			Sons.avisar("sinal_para", 0.9)
			_t_olho = 0.0
		RegraLuz.Fase.FIM:
			vovo.curva = 0.62
			vovo.rir()


func _cantou(i: int) -> void:
	Sons.cantar(i)
	vovo.silaba(1.6 if i == 8 else 1.0)


func _flagrado(j: Jogador, motivo: String) -> void:
	if motivo == "tempo":
		vovo.virar()
	elif _chinelos.is_empty():
		Sons.avisar("vovo_ei")
	vovo.lancar()
	_alvo_olho = j
	_t_olho = -1.0
	(j.get_meta("corpo") as Corpo).rosto.sentir("susto", 1.0)
	var n := vovo.chinelo()
	add_child(n)
	n.visible = false
	_chinelos.append([n, j, 0.0, vovo.mao_direita(), false, Vector3.ZERO])
	placar.flagrou(j, motivo)


func _acertado(j: Jogador, dir: Vector3) -> void:
	var p := j.global_position + Vector3.UP * 0.8
	Sons.tocar("impacto", p, 1.3, 0.72)
	Sons.tocar("golpe", p, 0.9, 0.7)
	efeitos.pancada(p, dir, 1.0)
	efeitos.poeira(p - Vector3.UP * 0.5, 18, 2.6)
	efeitos.tremer.emit(0.75, p)
	if j == jogadores[no_comando]:
		efeitos.coice.emit(dir, 1.6)


func _saiu(j: Jogador, de: Vector3) -> void:
	efeitos.sumir(de + Vector3.UP * 0.8, Elenco.achar(j.id_personagem)["cor"])
	var c: Corpo = j.get_meta("corpo")
	c.gesto = "defeated"
	c.rosto.sentir("medo", 3.0)


func _chegou(j: Jogador, lugar: int) -> void:
	Sons.avisar("chegada", 0.9 if j == jogadores[no_comando] else 0.5)
	placar.chegou(j, lugar)
	efeitos.sumir(j.global_position + Vector3.UP * 0.9, Elenco.achar(j.id_personagem)["cor"])
	var c: Corpo = j.get_meta("corpo")
	c.gesto = ["victory", "cheering", "danca", "clapping"][mini(lugar - 1, 3)]
	c.rosto.sentir("alegre", 99.0)


func _acabou(classificacao: Array) -> void:
	Sons.avisar("chegada" if classificacao[0]["lugar"] > 0 else "vovo_ri")
	placar.fim(classificacao)


func _process(delta: float) -> void:
	if not _pronta:
		return
	var eu := jogadores[no_comando]
	painel.travado = regra.fase != RegraLuz.Fase.VAI
	if regra.fase == RegraLuz.Fase.PREPARO and regra.t_fase > regra.dura - 1.5:
		vovo.contar()
	_olhar(delta)
	_voar(delta)
	var resta := maxf(0.0, RegraLuz.LIMITE - regra.t)
	_relogio[1].text = "%d:%02d" % [ceili(resta) / 60, ceili(resta) % 60]
	_relogio[1].visible = resta > 10.0 or fmod(resta, 1.0) > 0.3
	_filmar(eu, delta)


## No vermelho o Vovô encara um por um; quando pega alguém, olha para essa pessoa
func _olhar(delta: float) -> void:
	_t_olho += delta
	var vivos := regra.vivos()
	if regra.fase == RegraLuz.Fase.FIM or regra.fase == RegraLuz.Fase.PREPARO:
		vovo.alvo_olhar = Vector3(0, 1, RegraLuz.CHEGADA_Z)
		return
	if _t_olho > 0.55 and not vivos.is_empty():
		_t_olho = 0.0
		_alvo_olho = vivos[randi() % vivos.size()]
	if is_instance_valid(_alvo_olho):
		vovo.alvo_olhar = _alvo_olho.global_position + Vector3.UP


func _voar(delta: float) -> void:
	for c in _chinelos.duplicate():
		var n: Node3D = c[0]
		c[2] += delta
		var t: float = c[2]
		var j: Jogador = c[1]
		var tam := vovo.scale.x
		if t < 0.14:
			c[3] = vovo.mao_direita()
			continue
		if t < RegraLuz.VOO:
			n.visible = true
			var u := (t - 0.14) / (RegraLuz.VOO - 0.14)
			var ate: Vector3 = j.global_position + Vector3.UP * 0.8
			n.global_position = (c[3] as Vector3).lerp(ate, u) + Vector3.UP * sin(u * PI) * 3.0
			n.scale = Vector3.ONE * lerpf(tam, tam * 0.48, u)
			c[5] = n.global_position
		else: # quica para cima e some
			var v := t - RegraLuz.VOO
			n.global_position = (c[5] as Vector3) + Vector3(1.5 * v, 9.0 * v - 11.0 * v * v, 5.0 * v)
			n.scale = Vector3.ONE * maxf(0.001, tam * 0.48 * (1.0 - smoothstep(0.55, 0.95, v)))
			if v > 0.95:
				n.queue_free()
				_chinelos.erase(c)
				continue
		n.rotation = Vector3(t * 17.0, t * 5.0, 0.4)


## Abertura: do rosto do Vovô até as costas do boneco. Quem chegou assiste da linha; quem saiu assiste ao líder.
func _filmar(eu: Jogador, delta: float) -> void:
	if regra.fase == RegraLuz.Fase.PREPARO:
		var k := smoothstep(0.24, 0.72, regra.t_fase / regra.dura)
		var de := Transform3D(Basis(), Vector3(2.5 - regra.t_fase * 0.8, 9.0, -33.0)).looking_at(Vector3(0, 14.0, VOVO_Z))
		_cine.global_transform = de.interpolate_with(camera.global_transform, k)
		_cine.fov = lerpf(56.0, camera.fov, k)
		_trocar(k < 0.999)
		painel.visible = k > 0.95
		return
	var quer := ""
	var f: Dictionary = regra.fichas[eu]
	if regra.fase == RegraLuz.Fase.FIM:
		quer = "podio"
	elif f["lugar"] > 0:
		quer = "linha"
	elif f["saiu"]:
		quer = "lider" if not regra.vivos().is_empty() else "linha"
	if quer == "" or quer == "lider":
		_trocar(false)
		if quer == "lider":
			painel.visible = false
			var v := regra.vivos()
			if not v.has(camera.alvo):
				v.sort_custom(func(a, b): return regra.progresso(a) > regra.progresso(b))
				camera.seguir(v[0])
		_vista = quer
		return
	painel.visible = false
	var de := Vector3(-1.2, 1.2, -41.8) if quer == "podio" else Vector3(9.5, 4.2, -51.0)
	var para := Vector3(2.7, 4.9, -54.0) if quer == "podio" else Vector3(-1.5, 1.0, -24.0)
	if _vista != quer:
		_vista = quer
		_cine.fov = 72.0 if quer == "podio" else 60.0
		_cine.global_position = de + (Vector3(0, 0.4, 1.6) if quer == "podio" else Vector3(0, 1.4, 0.6))
		(eu.get_meta("corpo") as Corpo).esmaecer(0.0)
	_trocar(true)
	_cine.global_position = _cine.global_position.lerp(de, 1.0 - exp(-1.6 * delta))
	_cine.look_at(para)


func _trocar(cine: bool) -> void:
	if cine != _cine.current:
		(_cine if cine else camera).make_current()
