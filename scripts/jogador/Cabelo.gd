class_name Cabelo
extends MeshInstance3D
## Mechas em 3D com balanço próprio. Só desenho: a cabeça puxa, as pontas vêm depois, passam do ponto e assentam.
## Oito molas por boneco (4 lados × meio e ponta). A conta é a exata do oscilador, então 30, 60 ou 120 quadros dão o mesmo balanço.

const ZONAS := [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)]
# tons: escuro, médio, claro · hz e freio da mola · vento: quanto fica para trás na corrida · limite em metros · peso: quanto cai quando a cabeça vira
const CURTO := {"hz": 3.1, "freio": 0.20, "vento": 0.0075, "puxa": 0.55, "limite": 0.060, "peso": 0.0, "longo": false}
const LONGO := {"hz": 1.75, "freio": 0.26, "vento": 0.030, "puxa": 0.80, "limite": 0.30, "peso": 0.22, "longo": true}
const FICHA := {
	"buiu": ["140d09", "2a2019", "51453c", CURTO, {}],
	"windust": ["1c120d", "3a2a22", "675950", CURTO, {"hz": 3.6, "limite": 0.040, "puxa": 0.40}], # penteado para trás: mais preso
	"essency": ["0d0a07", "2a2220", "4b4341", CURTO, {"hz": 3.9, "freio": 0.15, "puxa": 0.50}], # cacho: mola curta
	"juju": ["1d1512", "362a26", "6a5c56", LONGO, {}], # liso e pesado
	"nynxy": ["6f2414", "b9532b", "de8a58", LONGO, {"hz": 2.15, "freio": 0.18, "limite": 0.26}], # ondulado: quica mais
	"remix": ["0e0c07", "2a221c", "5a4c44", CURTO, {"hz": 4.2, "limite": 0.045, "puxa": 0.45}],
	"fainho": ["150f0a", "3f2f28", "6e5c52", CURTO, {"hz": 2.7, "freio": 0.15, "limite": 0.070}], # cacho grande
}

var mat: ShaderMaterial
var p := {} # parâmetros da mola
var deslocamento := PackedVector3Array() # o que vai para o shader, no espaço da cabeça
var _outros: Array[ShaderMaterial] = [] # o corpo também balança onde é cabelo comprido
var _pontos := [] # meio e ponta de cada lado, em repouso
var _anc := PackedVector3Array()
var _vanc := PackedVector3Array()
var _x := PackedVector3Array()
var _v := PackedVector3Array()
var _zerar := true


static func criar(id: String, rosto: ShaderMaterial) -> Cabelo:
	var caminho := "res://assets/bonecos/%s_cabelo.res" % id
	if not ResourceLoader.exists(caminho):
		return null
	var c := Cabelo.new()
	var f: Array = FICHA[id]
	c.p = (f[3] as Dictionary).duplicate()
	c.p.merge(f[4], true)
	c.mesh = load(caminho)
	c.mat = ShaderMaterial.new()
	c.mat.shader = load("res://shaders/cabelo.gdshader")
	c.mat.set_shader_parameter("fios", Textura.ler("res://assets/bonecos/fios.png"))
	c.mat.set_shader_parameter("escuro", Color(str(f[0])))
	c.mat.set_shader_parameter("medio", Color(str(f[1])))
	c.mat.set_shader_parameter("claro", Color(str(f[2])))
	c.material_override = c.mat
	c._outros = [c.mat, rosto]
	for m in c._outros:
		m.set_shader_parameter("longo", 1.0 if c.p["longo"] else 0.0)
	c.layers = 3
	c.extra_cull_margin = 0.5
	var alto := Vector2(0.98, 0.74) if c.p["longo"] else Vector2(1.34, 1.42)
	for k in 2:
		for z in ZONAS:
			c._pontos.append(Vector3(0, alto.x if k == 0 else alto.y, 0) + z * (0.30 if c.p["longo"] else 0.22))
	c._anc.resize(8)
	c._vanc.resize(8)
	c._x.resize(8)
	c._v.resize(8)
	c.deslocamento.resize(8)
	return c


func reiniciar() -> void:
	_zerar = true


## Sem balanço: a base volta ao lugar (comparação antes e depois)
func parar() -> void:
	if _zerar:
		return
	_zerar = true
	deslocamento.fill(Vector3.ZERO)
	for m in _outros:
		m.set_shader_parameter("mola", deslocamento)


## `cab`: leva da cabeça em repouso para o mundo, na pose deste quadro. Chamar uma vez por quadro, depois da pose.
func atualizar(delta: float, cab: Transform3D, no_modelo: Transform3D) -> void:
	transform = no_modelo
	if delta <= 0.00001:
		return
	var b := cab.basis
	var inv := b.inverse()
	var lim: float = p["limite"]
	var w: float = TAU * float(p["hz"])
	# para onde o peso puxa quando a cabeça não está em pé
	var cai := (Vector3.DOWN + b.y.normalized()) * float(p["peso"])
	if _zerar or delta > 0.12 or (cab * (_pontos[0] as Vector3)).distance_to(_anc[0]) > 1.6:
		for i in 8:
			_anc[i] = cab * (_pontos[i] as Vector3)
			_vanc[i] = Vector3.ZERO
			_x[i] = cai
			_v[i] = Vector3.ZERO
		_zerar = false
	for i in 8:
		var ponta := i >= 4
		var a := cab * (_pontos[i] as Vector3)
		var va := (a - _anc[i]) / delta
		var dv := (va - _vanc[i]).limit_length(9.0)
		_anc[i] = a
		_vanc[i] = va
		# a ponta é mais solta e mais atrasada que o meio
		var wi := w * (0.78 if ponta else 1.0)
		var fr: float = float(p["freio"]) * (0.85 if ponta else 1.15)
		var alvo := cai * (1.0 if ponta else 0.55) - va * float(p["vento"]) * (1.0 if ponta else 0.55)
		if ponta:
			alvo += _x[i - 4] * 0.35
		var x := _x[i] - alvo
		var v := _v[i] - dv * float(p["puxa"])
		var wd := wi * sqrt(1.0 - fr * fr)
		var e := exp(-fr * wi * delta)
		var co := cos(wd * delta)
		var se := sin(wd * delta)
		var q := (v + x * fr * wi) / wd
		var nx := (x * co + q * se) * e
		_v[i] = (q * co - x * se) * wd * e - nx * fr * wi
		_x[i] = alvo + nx
		var l := _x[i].length()
		var maximo := lim * (1.0 if ponta else 0.6)
		if l > maximo: # limite macio: perto dele a mola endurece
			var d := _x[i] / l
			_x[i] = d * maximo
			_v[i] -= d * maxf(_v[i].dot(d), 0.0)
		var o := inv * _x[i]
		# não entra na cabeça nem nas costas
		var z: Vector3 = ZONAS[i % 4]
		var dentro := o.dot(z)
		var chao := -0.022 if p["longo"] else -0.012
		if dentro < chao:
			o += z * (chao - dentro)
		deslocamento[i] = o
	for m in _outros:
		m.set_shader_parameter("mola", deslocamento)
