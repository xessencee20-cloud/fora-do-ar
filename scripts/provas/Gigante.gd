class_name Gigante
extends Node3D
## O Vovô: canta de costas com as mãos nos olhos, vira de uma vez, procura quem se mexeu e joga o chinelo.
## Só desenho e pose. Quem decide a fase e quem foi pego é a regra da prova.

const ESC := 1.85
const TIPO := {"pele": 0, "camisa": 1, "jeans": 2, "couro": 3, "metal": 4, "cueca": 5, "remendo": 6, "chinelo": 7, "tira": 8, "boca": 9, "olho": 10}
const BR := 1.75 # braço
const AB := 2.05 # antebraço até a palma
# onde as mãos ficam em cada pose, no espaço do tronco (x para fora)
const MAO := {
	"conta": Vector3(0.72, 7.72, 2.05), "cintura": Vector3(2.55, 3.15, 1.25), "ri": Vector3(1.25, 3.9, 2.75),
	"arma": Vector3(2.7, 8.6, -1.2), "lanca": Vector3(1.4, 6.3, 3.3),
}

var giro: Node3D # o corpo todo, sobre o disco
var tronco: Node3D
var cabeca: Node3D
var barba: Node3D
var pose := "conta"
var de_costas := true
var cantando := 0.0 # pulinho a cada sílaba
var alvo_olhar := Vector3.ZERO
var curva := 0.0 # quanto se debruça para ver quem chegou
var _curva := 0.0
var _bracos := {} # lado -> [ombro, cotovelo, posição da mão agora]
var _palp := {}
var _sobr := {}
var _olhos: Array[ShaderMaterial] = []
var _chinelo_malhas: Array = []
var _m_giro := Mola.new(1.75, 0.42)
var _m_barba_x := Mola.new(1.1, 0.16)
var _m_barba_z := Mola.new(0.95, 0.15)
var _m_corpo := Mola.new(2.2, 0.22)
var _ant_giro := 0.0
var _v_ant := 0.0
var _fecha := 1.0
var _brava := 0.0
var _cab := Vector2.ZERO
var _t := 0.0
var _lanca := -1.0
var _faroes: Array[SpotLight3D] = []


func _ready() -> void:
	scale = Vector3.ONE * ESC
	giro = _no(self, Vector3.ZERO)
	tronco = _no(giro, Vector3(0, 2.5, 0))
	cabeca = _no(tronco, Vector3(0, 3.7, 0))
	barba = _no(cabeca, Vector3(0, 0.55, 1.0))
	var pais := {"base": giro, "tronco": tronco, "cabeca": cabeca, "barba": barba}
	for l in [["e", 1.0], ["d", -1.0]]:
		var s: float = l[1]
		var ombro := _no(tronco, Vector3(s * 2.25, 3.05, 0))
		var cot := _no(ombro, Vector3(0, -BR, 0))
		pais["braco_" + l[0]] = ombro
		pais["antebraco_" + l[0]] = cot
		_bracos[l[0]] = [ombro, cot, MAO["conta"] * Vector3(s, 1, 1)]
		pais["olho_" + l[0]] = _no(cabeca, Vector3(s * 0.66, 1.56, 1.30))
		_palp[l[0]] = _no(cabeca, Vector3(s * 0.66, 1.56, 1.30))
		pais["palpebra_" + l[0]] = _palp[l[0]]
		_sobr[l[0]] = _no(cabeca, Vector3(s * 0.66, 1.92, 1.60))
		pais["sobrancelha_" + l[0]] = _sobr[l[0]]
	var cena: Node = (load("res://assets/gigante/vovo.glb") as PackedScene).instantiate()
	var pelo := ShaderMaterial.new()
	pelo.shader = load("res://shaders/cabelo.gdshader")
	pelo.set_shader_parameter("fios", Textura.ler("res://assets/bonecos/fios.png"))
	pelo.set_shader_parameter("escuro", Color("6e6a66"))
	pelo.set_shader_parameter("medio", Color("b9b4ac"))
	pelo.set_shader_parameter("claro", Color("f1ede4"))
	for mi: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var nome := str(mi.name).replace("_0", "").rsplit("-", true, 1)[0] if not "-" in str(mi.name) else str(mi.name).rsplit("-", true, 1)[0]
		var mat := mi.mesh.surface_get_material(0).resource_name
		var novo := MeshInstance3D.new()
		novo.mesh = mi.mesh
		if mat == "barba":
			novo.material_override = pelo
		else:
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/gigante.gdshader")
			m.set_shader_parameter("tipo", TIPO[mat])
			m.set_shader_parameter("origem", {"tronco": Vector3(0, 2.5, 0), "cabeca": Vector3(0, 6.2, 0)}.get(nome, Vector3.ZERO))
			novo.material_override = m
			if nome in ["tronco", "base"]: # barrigudo
				novo.scale = Vector3(1.10, 1.0, 1.16)
			if mat == "olho":
				_olhos.append(m)
		if nome == "chinelo":
			_chinelo_malhas.append([mi.mesh, novo.material_override])
			novo.free()
			continue
		assert(pais.has(nome), "peça sem lugar: " + nome)
		(pais[nome] as Node3D).add_child(novo)
	cena.free()
	# disco giratório de caixinha de música
	for par in [[4.0, 0.62, -0.62, 1], [4.12, 0.10, -0.30, 2], [3.6, 0.20, -0.16, 0]]:
		var d := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = par[0]
		c.bottom_radius = float(par[0]) + 0.15
		c.height = par[1]
		c.radial_segments = 48
		d.mesh = c
		d.position.y = par[2]
		d.material_override = _mat_disco(par[3])
		add_child(d)
	for s in [1.0, -1.0]: # faróis dos olhos
		var l := SpotLight3D.new()
		l.position = Vector3(s * 0.66, 1.56, 1.9)
		l.rotation = Vector3(0, PI, 0)
		l.light_color = Color(1.0, 0.16, 0.08)
		l.light_energy = 0.0
		l.light_specular = 0.0
		l.spot_range = 130.0
		l.spot_angle = 6.0
		l.spot_attenuation = 0.35
		l.light_volumetric_fog_energy = 0.12
		cabeca.add_child(l)
		_faroes.append(l)
		var c := MeshInstance3D.new() # o facho, que aparece em qualquer qualidade
		var cm := CylinderMesh.new()
		cm.top_radius = 0.16
		cm.bottom_radius = 3.2
		cm.height = 42.0
		cm.cap_top = false
		cm.cap_bottom = false
		cm.radial_segments = 32
		c.mesh = cm
		c.material_override = _mat_facho()
		c.rotation.x = -PI * 0.5
		c.position = Vector3(s * 0.66, 1.56, 1.7 + 21.0)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabeca.add_child(c)
		var br := MeshInstance3D.new() # brilho no olho: é o que se vê lá da largada
		var qm := QuadMesh.new()
		qm.size = Vector2(1.5, 1.5)
		br.mesh = qm
		br.material_override = _mat_brilho()
		br.position = Vector3(s * 0.66, 1.56, 2.15)
		br.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cabeca.add_child(br)
	_m_giro.x = PI
	_ant_giro = PI
	giro.rotation.y = PI


func _no(pai: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = p
	pai.add_child(n)
	return n


func contar() -> void:
	de_costas = true
	pose = "conta"


func virar() -> void:
	de_costas = false
	pose = "cintura"


func rir() -> void:
	de_costas = false
	pose = "ri"


func silaba(forca := 1.0) -> void:
	_m_corpo.bater(-1.1 * forca)
	cantando = 1.0


## Arremesso do chinelo: devolve de onde ele sai
func lancar() -> void:
	_lanca = 0.0


func mao_direita() -> Vector3:
	return (_bracos["d"][1] as Node3D).to_global(Vector3(0, -AB, 0))


func olhos() -> Vector3:
	return cabeca.to_global(Vector3(0, 1.56, 1.6))


func chinelo() -> Node3D:
	var n := Node3D.new()
	for par in _chinelo_malhas:
		var mi := MeshInstance3D.new()
		mi.mesh = par[0]
		mi.material_override = par[1]
		n.add_child(mi)
	return n


func _process(delta: float) -> void:
	_t += delta
	var g := _m_giro.passo(PI if de_costas else 0.0, delta)
	giro.rotation.y = g
	var vg := (g - _ant_giro) / maxf(delta, 0.0001)
	var ag := (vg - _v_ant) * 1.0
	_ant_giro = g
	_v_ant = vg
	# a barba fica para trás na virada e passa do ponto
	_m_barba_z.bater(-ag * 0.55)
	_m_barba_x.bater(absf(ag) * 0.10)
	barba.rotation = Vector3(clampf(_m_barba_x.passo(0.0, delta), -0.25, 0.45), 0, clampf(_m_barba_z.passo(0.0, delta), -0.55, 0.55))
	# corpo: respira, pula no canto, amassa
	var q := _m_corpo.passo(0.0, delta)
	var resp := sin(_t * 1.5) * 0.008
	giro.scale = Vector3(1.0 - q * 0.45 - resp, 1.0 + q + resp, 1.0 - q * 0.45 - resp)
	var rindo := pose == "ri"
	tronco.rotation = Vector3(0.10 if pose == "conta" else 0.0, 0, 0) + (Vector3(absf(sin(_t * 9.0)) * -0.05, 0, sin(_t * 4.5) * 0.03) if rindo else Vector3(0, 0, sin(_t * 2.2) * 0.02 if pose == "conta" else 0.0))
	_curva = lerpf(_curva, curva, 1.0 - exp(-3.0 * delta))
	tronco.rotation.x += _curva
	tronco.position.z = -_curva * 1.3
	# cabeça procura
	var quer := Vector2.ZERO
	if pose == "conta":
		quer = Vector2(0.0, 0.16)
	elif rindo:
		quer = Vector2(0.10 * sin(_t * 1.3), -_curva * 0.35)
	else:
		var l := tronco.global_transform.affine_inverse() * alvo_olhar - cabeca.position - Vector3(0, 1.5, 0)
		quer = Vector2(clampf(atan2(l.x, l.z), -0.9, 0.9), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.2, 0.55))
	_cab = _cab.lerp(quer, 1.0 - exp(-7.0 * delta))
	cabeca.rotation = Vector3(_cab.y * 0.75, _cab.x * 0.75, sin(_t * 9.0) * 0.04 if rindo else 0.0)
	# olhos
	var fe := 1.0 if pose == "conta" else 0.55 if rindo else 0.18
	_fecha = lerpf(_fecha, fe, 1.0 - exp(-14.0 * delta))
	_brava = lerpf(_brava, 1.0 if not de_costas and not rindo else 0.0, 1.0 - exp(-10.0 * delta))
	for k in _palp:
		var s := 1.0 if k == "e" else -1.0
		(_palp[k] as Node3D).rotation = Vector3(lerpf(-1.25, 0.62, _fecha), 0, s * 0.10 * _brava)
		(_sobr[k] as Node3D).rotation.z = s * lerpf(0.12, -0.34, _brava)
		(_sobr[k] as Node3D).position.y = lerpf(2.02, 1.86, _brava) + (0.06 * absf(sin(_t * 9.0)) if rindo else 0.0)
	for m in _olhos:
		m.set_shader_parameter("olhar", Vector2(_cab.x * 0.5, -_cab.y * 0.5))
		m.set_shader_parameter("aceso", _brava)
	_facho.set_shader_parameter("forca", smoothstep(0.7, 1.0, _brava) * 0.42)
	_brilho.set_shader_parameter("forca", smoothstep(0.6, 1.0, _brava) * (1.0 + 0.25 * sin(_t * 11.0)))
	for l in _faroes:
		l.light_energy = lerpf(l.light_energy, 5.0 if _brava > 0.8 else 0.0, 1.0 - exp(-10.0 * delta))
	# braços
	if _lanca >= 0.0:
		_lanca += delta
		if _lanca > 0.75:
			_lanca = -1.0
	for k in _bracos:
		var s := 1.0 if k == "e" else -1.0
		var p := pose
		var vel := 9.0
		if k == "d" and _lanca >= 0.0:
			p = "arma" if _lanca < 0.22 else "lanca"
			vel = 22.0
		var m: Vector3 = (MAO[p] as Vector3) * Vector3(s, 1, 1)
		if rindo:
			m.y += sin(_t * 9.0 + s) * 0.25
		var b: Array = _bracos[k]
		b[2] = (b[2] as Vector3).lerp(m, 1.0 - exp(-vel * delta))
		_braco(b, s)


## Dois ossos até a mão, cotovelo para fora
func _braco(b: Array, s: float) -> void:
	var ombro: Node3D = b[0]
	var cot: Node3D = b[1]
	var d: Vector3 = (b[2] as Vector3) - Vector3(0, 2.5, 0) - ombro.position
	var dist := clampf(d.length(), 0.6, BR + AB - 0.05)
	var dir := d.normalized()
	var polo := Vector3(s * 1.0, -0.55, -0.25)
	polo = (polo - dir * polo.dot(dir)).normalized()
	var a := (BR * BR + dist * dist - AB * AB) / (2.0 * dist)
	var c := dir * a + polo * sqrt(maxf(0.0, BR * BR - a * a))
	ombro.basis = _osso(c.normalized(), polo)
	cot.basis = ombro.basis.inverse() * _osso((dir * dist - c).normalized(), polo)


var _facho: ShaderMaterial
var _brilho: ShaderMaterial


func _mat_brilho() -> ShaderMaterial:
	if _brilho == null:
		_brilho = ShaderMaterial.new()
		_brilho.shader = Shader.new()
		_brilho.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float forca = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float risca = exp(-abs(q.y) * 26.0) * exp(-abs(q.x) * 3.0);
	ALBEDO = vec3(1.0, 0.035, 0.012) * 2.2;
	ALPHA = clamp(forca * (exp(-r * r * 11.0) * 0.75 + risca * 0.6) * smoothstep(1.0, 0.7, r), 0.0, 1.0);
}
"""
	return _brilho


func _mat_facho() -> ShaderMaterial:
	if _facho == null:
		_facho = ShaderMaterial.new()
		_facho.shader = Shader.new()
		_facho.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float forca = 0.0;
varying float k;
void vertex() { k = UV.y * 2.0; }
void fragment() {
	float b = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = vec3(1.0, 0.16, 0.07);
	ALPHA = forca * mix(0.16, 1.0, b * b) * (1.0 - smoothstep(0.0, 1.0, k)) * (0.5 + 1.2 * exp(-k * 9.0)) * smoothstep(0.0, 0.05, k);
}
"""
	return _facho


## Pedestal de caixinha de música: listras de circo, friso dourado e tampo de tábua
static func _mat_disco(tipo: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
uniform int tipo = 0;
varying vec3 p;
varying float topo;
void vertex() { p = VERTEX; topo = NORMAL.y; }
float h(float x) { return fract(sin(x * 91.7) * 4375.5); }
void fragment() {
	float a = atan(p.x, p.z) / TAU;
	vec3 tab = mix(vec3(0.30, 0.145, 0.055), vec3(0.44, 0.24, 0.10), h(floor(p.x * 2.6))) * (0.85 + 0.2 * h(floor(p.z * 40.0) + floor(p.x * 2.6) * 7.0));
	tab *= smoothstep(0.0, 0.05, abs(fract(p.x * 2.6) - 0.0)) * 0.9 + 0.1;
	vec3 lis = step(0.5, fract(a * 20.0)) > 0.5 ? vec3(0.50, 0.018, 0.018) : vec3(0.74, 0.66, 0.50);
	ALBEDO = topo > 0.5 ? tab : tipo == 2 ? vec3(0.80, 0.50, 0.14) : tipo == 0 ? vec3(0.28, 0.012, 0.014) : lis;
	METALLIC = tipo == 2 && topo < 0.5 ? 0.8 : 0.0;
	ROUGHNESS = tipo == 2 ? 0.35 : 0.65;
}
"""
	m.set_shader_parameter("tipo", tipo)
	return m


static func _osso(dir: Vector3, lado: Vector3) -> Basis:
	var y := -dir
	var z := y.cross(lado).normalized()
	if z.length() < 0.5:
		z = Vector3.BACK
	if z.z < 0.0:
		z = -z
	return Basis(y.cross(z), y, z).orthonormalized()
