class_name Apresentador
extends Node
## O apresentador-máquina: um olho gigante nas TVs que vigia, espia a pancada, ri do tombo, se assusta, fica com tédio e dorme.
## Só desenho. Ordem de importância: aviso da prova > reação > vigília. Um aviso corta qualquer piada na hora.

# pálpebra de cima, de baixo, inclinação (brava), pupila, tremor, cor da íris
const CARA := {
	"vigia": [0.92, 0.94, 0.0, 1.0, 0.0, Color(1.0, 0.16, 0.08)],
	"espia": [1.14, 1.08, 0.0, 0.66, 0.0, Color(1.0, 0.20, 0.08)],
	"ri": [0.86, 0.16, -0.25, 1.12, 0.10, Color(1.0, 0.42, 0.10)],
	"susto": [1.30, 1.22, -0.15, 0.40, 0.05, Color(1.0, 0.16, 0.08)],
	"bravo": [0.52, 0.80, 0.85, 0.80, 0.02, Color(1.0, 0.06, 0.03)],
	"tedio": [0.42, 0.92, -0.20, 1.05, 0.0, Color(0.80, 0.16, 0.10)],
	"dorme": [0.03, 0.55, -0.10, 1.0, 0.0, Color(0.45, 0.10, 0.07)],
	# para as provas: formas bem diferentes, para não depender só da cor
	"deixa": [0.03, 0.50, 0.0, 1.0, 0.0, Color(0.25, 0.9, 0.55)],
	"atencao": [0.34, 0.34, 0.0, 0.85, 0.0, Color(1.0, 0.66, 0.10)],
	"para": [1.30, 1.25, 0.35, 0.60, 0.0, Color(1.0, 0.05, 0.02)],
}

signal mudou(cara: String)

var telas: Array[ShaderMaterial] = []
var luz: OmniLight3D
var cara := "vigia"
var aviso := "" # quando uma prova manda, nada mais mexe no rosto
var centro := Vector3(0, 3, -15)
var _v := [0.92, 0.94, 0.0, 1.0, 0.0]
var _cor := Color(1.0, 0.16, 0.08)
var _olhar := Vector2.ZERO
var _alvo := Vector3.ZERO
var _resta := 0.0
var _pisca := 3.0
var _t := 0.0
var _calmaria := 0.0
var _onda := 9.0
var _onde_onda := Vector2.ZERO
var _salto := Vector2.ZERO
var _t_salto := 0.0
var _energia := 1.3


## Uma prova assume o rosto ("deixa", "atencao", "para") ou devolve com "".
func avisar(nome: String) -> void:
	aviso = nome
	_resta = 0.0
	_pisca = 4.0
	if nome != "":
		_trocar(nome)
		_onda = 0.0
		_onde_onda = Vector2.ZERO


func reagir(nome: String, onde: Vector3, dur: float) -> void:
	if aviso != "" or not Visual.novo:
		return
	# não troca uma reação forte por uma fraca no meio
	if _resta > 0.0 and nome == "espia" and cara in ["ri", "susto"]:
		return
	_calmaria = 0.0
	_alvo = onde
	_resta = dur
	_trocar(nome)


func _trocar(nome: String) -> void:
	if nome != cara:
		cara = nome
		mudou.emit(nome)


func escutar(j: Jogador) -> void:
	j.evento.connect(_evento.bind(j))


func _evento(nome: String, d: Dictionary, j: Jogador) -> void:
	match nome:
		"empurrao_acerta":
			_onda = 0.0
			_onde_onda = Vector2(clampf(j.global_position.x * 0.5, -4, 4), 0)
			reagir("espia", d["ponto"], 0.75)
		"levou":
			if d["caiu"]:
				reagir("ri", j.global_position, 1.7)
		"arremessou":
			reagir("susto", j.global_position + Vector3.UP * 2.0, 0.7)
		"quicou":
			if d["forca"] > 0.5:
				_onda = 0.0
		"escapou":
			reagir("susto", j.global_position, 0.6)


func atualizar(delta: float, quem: Vector3) -> void:
	_t += delta
	_onda += delta
	_resta -= delta
	_calmaria += delta
	if not Visual.novo:
		_antigo(delta, quem)
		return
	if aviso == "" and _resta <= 0.0:
		_alvo = quem
		if quem.z < -7.5:
			_trocar("bravo") # chegou perto demais das TVs
			_calmaria = 0.0
		elif _calmaria > 34.0:
			_trocar("dorme")
		elif _calmaria > 20.0:
			_trocar("tedio")
		else:
			_trocar("vigia")
	var c: Array = CARA[cara]
	var k := 1.0 - exp(-(16.0 if aviso != "" or _resta > 0.0 else 5.0) * delta)
	for i in 5:
		_v[i] = lerpf(_v[i], float(c[i]), k)
	_cor = _cor.lerp(c[5], k)
	# olhar: segue, mas dá pequenos saltos como olho de verdade
	_t_salto -= delta
	if _t_salto <= 0.0:
		_t_salto = randf_range(0.6, 2.4)
		_salto = Vector2(randf_range(-0.14, 0.14), randf_range(-0.12, 0.12))
	var quer := Vector2(clampf(_alvo.x / 7.0, -1, 1), clampf((3.0 - (_alvo.z + 8.0) * 0.25) * -0.3 + _alvo.y * 0.12, -1.0, 0.7)) + _salto
	if cara == "tedio":
		quer = Vector2(sin(_t * 0.5) * 0.9, 0.35 + sin(_t * 0.31) * 0.2)
	elif cara == "atencao" or cara == "para":
		quer = Vector2(sin(_t * 1.7) * 0.8, -0.35) if cara == "para" else Vector2(0, -0.2)
	_olhar = _olhar.lerp(quer, 1.0 - exp(-(14.0 if _resta > 0.0 else 5.0) * delta))
	var ri := sin(_t * 23.0) * float(_v[4])
	_pisca -= delta
	if _pisca < -0.20:
		_pisca = randf_range(2.2, 6.0)
	var ab := 1.0
	if _pisca < 0.0 and aviso == "" and cara != "dorme":
		ab = absf(_pisca + 0.10) / 0.10
	var cima := maxf(float(_v[0]) * ab, 0.02)
	var baixo := maxf(float(_v[1]) * lerpf(ab, 1.0, 0.5), 0.02)
	if cara == "dorme": # respira dormindo
		cima += (sin(_t * 1.3) * 0.5 + 0.5) * 0.05
	for m in telas:
		m.set_shader_parameter("olhar", _olhar + Vector2(0, ri * 0.6))
		m.set_shader_parameter("palpebras", Vector4(cima, baixo, _v[2], ri))
		m.set_shader_parameter("pupila", _v[3])
		m.set_shader_parameter("cor", _cor)
		m.set_shader_parameter("onda", Vector3(_onde_onda.x, _onde_onda.y, _onda))
	if luz != null: # a parede de TVs ilumina o palco conforme a cara
		_energia = lerpf(_energia, (0.35 + cima * 1.05) * (1.0 + 1.6 * maxf(0.0, 1.0 - _onda * 3.0)), 1.0 - exp(-14.0 * delta))
		luz.light_energy = _energia
		luz.light_color = _cor.lerp(Color(1.0, 0.5, 0.35), 0.25)


func _antigo(delta: float, quem: Vector3) -> void:
	_olhar = _olhar.lerp(Vector2(clampf(quem.x / 7.0, -1, 1), clampf((3.0 - (quem.z + 8.0) * 0.25) * -0.3, -1.0, 0.6)), 1.0 - exp(-4.0 * delta))
	_pisca -= delta
	if _pisca < -0.22:
		_pisca = randf_range(2.5, 7.0)
	var ab := maxf(1.0 if _pisca > 0.0 else absf(_pisca + 0.11) / 0.11, 0.02)
	for m in telas:
		m.set_shader_parameter("olhar", _olhar)
		m.set_shader_parameter("palpebras", Vector4(ab, ab, 0, 0))
		m.set_shader_parameter("pupila", 1.0)
		m.set_shader_parameter("cor", Color(1.0, 0.16, 0.08))
		m.set_shader_parameter("onda", Vector3(0, 0, 9))
	if luz != null:
		luz.light_energy = 1.3
