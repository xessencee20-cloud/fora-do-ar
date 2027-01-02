extends Node
## Toca os sons curtos no lugar certo, com um pouco de variação para não cansar.

const PASTA := "res://assets/sons/"
var _banco := {}
var _fila: Array[AudioStreamPlayer3D] = []
var _vez := 0
var _aviso: AudioStreamPlayer # sinais da prova: sem distância, e um corta o outro


func _ready() -> void:
	for n in ["prepara", "golpe", "pulo", "jato", "pouso", "quique", "pegar", "arremesso", "sumiu", "pronto", "escapou", "madeira", "sinal_vai", "sinal_atencao", "sinal_para", "flagrado", "chegada", "derrapa"]:
		_banco[n] = [load(PASTA + n + ".wav")]
	_banco["impacto"] = [0, 1, 2].map(func(i): return load(PASTA + "impacto_%d.wav" % i))
	_banco["passo"] = [0, 1, 2, 3].map(func(i): return load(PASTA + "passo_%d.wav" % i))
	_aviso = AudioStreamPlayer.new()
	add_child(_aviso)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 45.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_fila.append(p)


func tocar(nome: String, onde: Vector3, volume := 1.0, tom := 1.0) -> void:
	var p := _fila[_vez]
	_vez = (_vez + 1) % _fila.size()
	p.stream = (_banco[nome] as Array).pick_random()
	p.global_position = onde
	p.volume_db = linear_to_db(clampf(volume, 0.01, 2.0))
	p.pitch_scale = tom * randf_range(0.94, 1.06)
	p.play()


func avisar(nome: String, volume := 1.0) -> void:
	_aviso.stream = (_banco[nome] as Array)[0]
	_aviso.volume_db = linear_to_db(volume)
	_aviso.play()


func motor() -> AudioStreamWAV:
	var s: AudioStreamWAV = load(PASTA + "motor.wav").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = 44100
	return s
