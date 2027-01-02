extends Node
## Toca os sons curtos no lugar certo, com um pouco de variação para não cansar.
## A mistura passa por três canais (efeitos, avisos, ambiente) e um limitador: por mais coisa que aconteça junto, não estoura.

const PASTA := "res://assets/sons/"
const ARQUIVO := "user://ajustes.cfg"
const CANAIS := {"Efeitos": -9.0, "Avisos": -12.0, "Ambiente": -6.0} # dB de cada canal
const JUNTOS := 2 # no máximo dois sons iguais no mesmo instante
var _banco := {}
var _fila: Array[AudioStreamPlayer3D] = []
var _vez := 0
var _aviso: AudioStreamPlayer # sinais da prova: sem distância, e um corta o outro
var _voz: Array[AudioStreamPlayer] = []
var _ultimos := {} # nome -> instantes em que tocou
var volume := 7 # 0 a 10
var mudo := false
var mostra := 0.0 # por quanto tempo o painel ainda mostra o volume
var _sobe := 0.0 # entrada macia ao abrir uma cena


func _ready() -> void:
	for n in ["prepara", "golpe", "pulo", "jato", "pouso", "quique", "pegar", "arremesso", "sumiu", "pronto", "escapou", "madeira", "sinal_vai", "sinal_atencao", "sinal_para", "flagrado", "chegada", "derrapa", "vovo_ri", "vovo_ei"]:
		_banco[n] = [load(PASTA + n + ".wav")]
	_banco["canto"] = range(9).map(func(i): return load(PASTA + "canto_%d.wav" % i))
	_banco["impacto"] = [0, 1, 2].map(func(i): return load(PASTA + "impacto_%d.wav" % i))
	_banco["passo"] = [0, 1, 2, 3].map(func(i): return load(PASTA + "passo_%d.wav" % i))
	for c in CANAIS:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, c)
		AudioServer.set_bus_send(i, "Master")
		AudioServer.set_bus_volume_db(i, CANAIS[c])
	var cp := AudioEffectCompressor.new() # muita pancada junta abaixa sozinha em vez de somar
	cp.threshold = -20.0
	cp.ratio = 3.0
	cp.attack_us = 800.0
	cp.release_ms = 160.0
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Efeitos"), cp)
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -3.0
	AudioServer.add_bus_effect(0, lim, 0)
	_aviso = AudioStreamPlayer.new()
	_aviso.bus = "Avisos"
	add_child(_aviso)
	for i in 3: # uma sílaba ainda ecoa quando a outra entra
		var v := AudioStreamPlayer.new()
		v.bus = "Avisos"
		add_child(v)
		_voz.append(v)
	for i in 28:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efeitos"
		p.unit_size = 5.0
		p.max_db = 0.0 # perto do ouvido não fica mais alto do que foi gravado
		p.max_distance = 45.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_fila.append(p)
	var c := ConfigFile.new()
	if c.load(ARQUIVO) == OK:
		volume = clampi(int(c.get_value("som", "volume", volume)), 0, 10)
		mudo = bool(c.get_value("som", "mudo", false))
	_acertar()


func _process(delta: float) -> void:
	mostra = maxf(0.0, mostra - delta)
	if _sobe > 0.0:
		_sobe = maxf(0.0, _sobe - delta)
		_acertar()


## Chamado quando uma cena abre: o som entra aos poucos em 1,2 s.
func entrar() -> void:
	_ultimos.clear()
	_sobe = 1.2
	_acertar()


func _acertar() -> void:
	var v := pow(volume / 10.0, 1.7) * (1.0 - _sobe / 1.2)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(0, mudo or volume == 0)


## Teclas − e + mudam, M silencia. Guardado para a próxima vez.
func mudar_volume(quanto: int) -> void:
	if quanto == 0:
		mudo = not mudo
	else:
		mudo = false
		volume = clampi(volume + quanto, 0, 10)
	mostra = 1.6
	_acertar()
	var c := ConfigFile.new()
	c.load(ARQUIVO)
	c.set_value("som", "volume", volume)
	c.set_value("som", "mudo", mudo)
	c.save(ARQUIVO)


func tocar(nome: String, onde: Vector3, forca := 1.0, tom := 1.0) -> void:
	var agora := Time.get_ticks_msec()
	var u: Array = _ultimos.get(nome, [])
	u = u.filter(func(t): return agora - t < 70)
	if u.size() >= JUNTOS:
		return
	u.append(agora)
	_ultimos[nome] = u
	var p := _fila[_vez]
	_vez = (_vez + 1) % _fila.size()
	p.stream = (_banco[nome] as Array).pick_random()
	p.global_position = onde
	p.volume_db = linear_to_db(clampf(forca, 0.01, 1.4))
	p.pitch_scale = tom * randf_range(0.94, 1.06)
	p.play()


func avisar(nome: String, forca := 1.0, tom := 1.0) -> void:
	_aviso.stream = (_banco[nome] as Array)[0]
	_aviso.volume_db = linear_to_db(forca)
	_aviso.pitch_scale = tom
	_aviso.play()


## Sílaba da cantiga do Vovô
func cantar(i: int) -> void:
	var v := _voz[i % 3]
	v.stream = (_banco["canto"] as Array)[i]
	v.volume_db = -1.0
	v.play()


func motor() -> AudioStreamWAV:
	var s: AudioStreamWAV = load(PASTA + "motor.wav").duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = 44100
	return s
