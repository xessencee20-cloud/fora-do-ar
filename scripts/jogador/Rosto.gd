class_name Rosto
extends RefCounted
## Material do boneco e expressão. Só desenho: recebe o que aconteceu e mexe pálpebra, olhar, sobrancelha e boca.
## As medidas de cada rosto vêm de assets/bonecos/<nome>_rosto.json (tools/bonecos/medir_rosto.py).

# pálpebra, arregala, sobrancelha (altura, brava), sorriso, boca (abertura, largura)
const EMOCAO := {
	"calmo": [0.06, 0.0, 0.0, 0.0, 0.10, 0.0, 1.0],
	"foco": [0.20, 0.0, -0.25, 0.45, 0.0, 0.0, 1.0],
	"forca": [0.34, 0.0, -0.55, 1.0, -0.35, 0.30, 0.95],
	"grito": [0.10, 0.35, -0.20, 1.0, 0.25, 1.05, 0.95],
	"alegre": [0.20, 0.0, 0.55, -0.2, 1.0, 0.70, 1.0],
	"susto": [0.0, 1.0, 1.0, -0.5, -0.45, 1.05, 0.62],
	"medo": [0.0, 0.75, 0.9, -0.9, -0.9, 0.55, 1.05],
	"tonto": [0.42, 0.0, 0.35, -0.7, -0.35, 0.34, 0.60],
	"bravo": [0.26, 0.0, -0.6, 1.1, -0.8, 0.0, 1.0],
	"ops": [0.0, 0.6, 0.8, -0.3, -0.25, 0.16, 0.55],
	"ufa": [0.55, 0.0, 0.3, -0.5, 0.25, 0.28, 0.55],
}
# Jeito de cada um quando nada acontece: [pálpebra, sobrancelha esquerda, direita, sorriso, segundos entre piscadas, quanto olha em volta]
# São escolhas de animação, não descrição das pessoas.
const JEITO := {
	"buiu": [0.05, 0.0, 0.25, 0.35, 3.2, 1.0],
	"windust": [0.16, 0.50, -0.10, 0.10, 4.2, 0.6],
	"essency": [0.10, 0.10, 0.10, 0.25, 3.8, 0.7],
	"juju": [0.0, 0.15, 0.15, 0.30, 2.4, 1.1],
	"nynxy": [0.04, 0.30, 0.0, 0.55, 2.8, 1.3],
	"remix": [0.22, -0.15, 0.30, 0.0, 3.6, 0.8],
	"fainho": [0.12, 0.10, 0.10, 0.30, 3.4, 0.5],
}

static var _shader: Shader
var mat: ShaderMaterial
var falando := false
var emocao := "calmo"
var vivo := true # falso: rosto parado como era antes, só piscando
var _jeito: Array
var _t := randf_range(0.5, 4.0)
var _roda := 0.0
var _resta := 0.0
var _v := PackedFloat32Array([0.06, 0, 0, 0, 0.1, 0, 1]) # como está agora
var _olhar := Vector2.ZERO
var _alvo := Vector2.ZERO
var _t_olhar := 0.0
var _foco_ext := Vector2.ZERO
var _foco_t := 0.0
var _s := randf() * 50.0


static func criar(id: String) -> Rosto:
	if _shader == null:
		_shader = load("res://shaders/boneco.gdshader")
	var r := Rosto.new()
	r._jeito = JEITO[id]
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("cor", Textura.ler("res://assets/bonecos/%s_cor.webp" % id))
	m.set_shader_parameter("relevo", Textura.ler("res://assets/bonecos/%s_relevo.png" % id))
	m.set_shader_parameter("orm", Textura.ler("res://assets/bonecos/%s_orm.webp" % id))
	var d: Dictionary = (load("res://assets/bonecos/%s_rosto.json" % id) as JSON).data
	for k in ["e", "d"]:
		var o: Array = d["olho_" + k]
		m.set_shader_parameter("olho_" + k, Vector4(o[0], o[1], o[2], o[3]))
		var p: Array = d["palpebra_" + k]
		var cima := Color(str(p[0]))
		var baixo := Color(str(p[1]))
		if cima.get_luminance() < baixo.get_luminance() * 0.78: # ali tinha armação de óculos ou sombra
			cima = baixo.darkened(0.14)
		m.set_shader_parameter("palp_%s1" % k, cima)
		m.set_shader_parameter("palp_%s2" % k, baixo)
	var b: Array = d["boca_c"]
	m.set_shader_parameter("boca", Vector3(b[0], b[1], b[2]))
	for k in ["quadril", "quadril_inv", "cabeca", "cabeca_inv"]:
		m.set_shader_parameter(k, Transform3D.IDENTITY)
	r.mat = m
	return r


## Mostra uma emoção por um tempo; depois volta ao que o corpo está fazendo.
func sentir(nome: String, dur := 0.6) -> void:
	emocao = nome
	_resta = dur


## Emoção de fundo, que não interrompe uma reação em andamento
func humor(nome: String) -> void:
	if _resta <= 0.0:
		emocao = nome


## x para a esquerda do boneco, y para cima, -1 a 1
func olhar_para(onde: Vector2, dur := 0.5) -> void:
	_foco_ext = onde.limit_length(1.0)
	_foco_t = dur


func atualizar(delta: float, andou: float) -> void:
	_s += delta
	_resta -= delta
	_foco_t -= delta
	# piscada: fecha em 60 ms, abre em 110 ms
	_t -= delta
	if _t < -0.17:
		_t = 0.20 if randf() < 0.18 else float(_jeito[4]) * randf_range(0.55, 1.5)
	var pisca := 0.0
	if _t < 0.0:
		pisca = smoothstep(0.0, 0.06, -_t) * (1.0 - smoothstep(0.07, 0.17, -_t))
	_roda = fmod(_roda + andou / 0.13, TAU)
	mat.set_shader_parameter("rolar", _roda)
	if not vivo:
		mat.set_shader_parameter("fecha", Vector2.ONE * (1.0 if _t < -0.02 and _t > -0.13 else 0.0))
		for k in ["olhar", "sobranc"]:
			mat.set_shader_parameter(k, Vector4.ZERO)
		mat.set_shader_parameter("arregala", 0.0)
		mat.set_shader_parameter("sorriso", 0.0)
		mat.set_shader_parameter("abre", Vector2(0.0, 1.0))
		return
	var e: Array = EMOCAO[emocao]
	var calmo := emocao == "calmo"
	var f := 1.0 - exp(-(26.0 if _resta > 0.0 else 11.0) * delta)
	for i in 7:
		_v[i] = lerpf(_v[i], float(e[i]), f)
	# olhar: salta de um ponto para outro e para, como olho de verdade
	_t_olhar -= delta
	if _t_olhar <= 0.0:
		_t_olhar = randf_range(0.5, 2.2)
		_alvo = Vector2(randf_range(-0.75, 0.75), randf_range(-0.35, 0.35)) * float(_jeito[5]) if randf() < 0.6 else Vector2.ZERO
	var quer := _foco_ext if _foco_t > 0.0 else (_alvo if calmo else Vector2.ZERO)
	_olhar = _olhar.lerp(quer, 1.0 - exp(-32.0 * delta))
	var o := Vector4(_olhar.x, -_olhar.y, _olhar.x, -_olhar.y)
	if emocao == "tonto": # cada olho roda para um lado
		var g := _s * 7.0
		o = Vector4(cos(g), sin(g), cos(-g + 2.0), sin(-g + 2.0)) * 0.8
	var bj := 1.0 if calmo or emocao == "foco" else 0.25
	var fe := maxf(_v[0] + float(_jeito[0]) * bj, 0.0)
	fe = maxf(fe, pisca)
	mat.set_shader_parameter("fecha", Vector2(fe, fe))
	mat.set_shader_parameter("olhar", o)
	mat.set_shader_parameter("arregala", _v[1])
	mat.set_shader_parameter("sobranc", Vector4(_v[2] + float(_jeito[1]) * bj - pisca * 0.2, _v[3], _v[2] + float(_jeito[2]) * bj - pisca * 0.2, _v[3]))
	mat.set_shader_parameter("sorriso", _v[4] + float(_jeito[3]) * bj)
	var ab := _v[5]
	if falando:
		ab = maxf(ab, 0.25 + 0.35 * sin(_s * 17.0) + 0.2 * sin(_s * 29.0 + 1.3))
	elif emocao == "grito" or emocao == "medo":
		ab *= 1.0 + 0.10 * sin(_s * 41.0)
	mat.set_shader_parameter("abre", Vector2(maxf(ab, 0.0), _v[6]))
