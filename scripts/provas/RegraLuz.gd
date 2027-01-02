class_name RegraLuz
extends RefCounted
## Regras da Luz Vermelha, sem nada de desenho. Roda em quem manda na partida.
## Avance quando o olho dormir, pare quando ele abrir, e empurre os amigos antes do aviso.
## Cinco travessias entre a entrada e o palco, terminando no palco.

signal fase_mudou(fase: Fase)
signal flagrado(j: Jogador, motivo: String, de: Vector3)
signal passou(j: Jogador, perna: int)
signal chegou(j: Jogador, lugar: int)
signal acabou(classificacao: Array)

enum Fase { PREPARO, VAI, ATENCAO, PARA, FIM }

# Números para ajustar jogando
const PREPARO := 3.5
const AVISO := 0.9 # sempre igual: aviso justo nunca encurta
const VAI := Vector2(2.0, 4.0)
const PARA := Vector2(1.2, 2.0)
const LIMITE := 120.0
const ULTIMOS := 20.0 # depois que o primeiro chega
const TOLERANCIA := 0.10 # começo do PARA em que ainda não vale
const ZONA := 0.25 # direcional abaixo disto é ruído do controle
const PASSOS_MEXER := 4 # precisa segurar por 4 passos (67 ms)
const PERNAS := 5 # ímpar: termina sempre no palco
const ENTRADA_Z := 11.2
const PALCO_Z := -6.2
const PISTA := ENTRADA_Z - PALCO_Z
const TRECHO := PISTA / 4.0 # distância entre pontos seguros
const RECUO := 2.5 # quem é pego perde pelo menos isto

var fase := Fase.PREPARO
var t_fase := 0.0
var dura := PREPARO
var t := 0.0
var t_final := -1.0 # contagem depois do primeiro a chegar
var fichas := {} # Jogador -> dados da prova
var ordem: Array[Jogador] = []
var _rng := RandomNumberGenerator.new()
var _ocupados: Array[Vector3] = []


func comecar(jogadores: Array[Jogador], semente: int) -> void:
	_rng.seed = semente
	ordem = jogadores.duplicate()
	fichas.clear()
	for j in ordem:
		fichas[j] = {"perna": 0, "melhor": 0.0, "pego": false, "mexe": 0, "antes": 0, "trava": 0, "lugar": 0, "flagras": 0, "tempo": 0.0}
	t = 0.0
	t_final = -1.0
	_ocupados.clear()
	_entrar(Fase.PREPARO, PREPARO)


func _entrar(f: Fase, tempo: float) -> void:
	fase = f
	t_fase = 0.0
	dura = tempo
	for j in fichas:
		fichas[j]["pego"] = false
		fichas[j]["mexe"] = 0
	fase_mudou.emit(f)


## Um passo da física. Vem antes dos comandos do mesmo passo: a fase nova já vale para eles.
func passo(delta: float) -> void:
	if fase == Fase.FIM or ordem.is_empty():
		return
	_ocupados.clear()
	t_fase += delta
	if fase != Fase.PREPARO:
		t += delta
		if t_final > 0.0:
			t_final -= delta
	if t_fase >= dura:
		match fase:
			Fase.PREPARO, Fase.PARA:
				_entrar(Fase.VAI, _rng.randf_range(VAI.x, VAI.y))
			Fase.VAI:
				_entrar(Fase.ATENCAO, AVISO)
			Fase.ATENCAO:
				_entrar(Fase.PARA, _rng.randf_range(PARA.x, PARA.y))
	if fase == Fase.VAI or fase == Fase.ATENCAO:
		_conferir_linhas()
	var faltam := ordem.filter(func(j): return fichas[j]["lugar"] == 0).size()
	if faltam == 0 or t >= LIMITE or (t_final != -1.0 and t_final <= 0.0):
		_entrar(Fase.FIM, INF)
		acabou.emit(classificacao())


## Quem passou da linha. Só vale com o olho dormindo ou no aviso: ser jogado no vermelho não conta até a próxima vez.
func _conferir_linhas() -> void:
	var ja := ordem.filter(func(j): return fichas[j]["lugar"] > 0).size()
	for j in ordem:
		var f: Dictionary = fichas[j]
		if f["lugar"] > 0 or not is_instance_valid(j):
			continue
		var d := andou(j)
		if j.estado == Jogador.Estado.LIVRE and j.is_on_floor():
			f["melhor"] = maxf(f["melhor"], d)
		if d < PISTA:
			continue
		f["perna"] += 1
		f["melhor"] = 0.0
		if f["perna"] < PERNAS:
			passou.emit(j, f["perna"])
			continue
		f["lugar"] = ja + 1 # dois no mesmo passo dividem o lugar
		f["tempo"] = t
		if t_final < 0.0:
			t_final = ULTIMOS
		chegou.emit(j, f["lugar"])


## Metros andados na travessia atual
func andou(j: Jogador) -> float:
	var z := j.global_position.z
	return clampf(ENTRADA_Z - z if indo_ao_palco(j) else z - PALCO_Z, 0.0, PISTA)


func indo_ao_palco(j: Jogador) -> bool:
	return int(fichas[j]["perna"]) % 2 == 0


## 0 a 1 na prova inteira
func progresso(j: Jogador) -> float:
	if fichas[j]["lugar"] > 0:
		return 1.0
	return (float(fichas[j]["perna"]) + andou(j) / PISTA) / PERNAS


## Passa o pedido de cada um pela regra da fase. É aqui que se vê quem mexeu no vermelho:
## pelo comando da pessoa, nunca pela posição, então ser empurrado, escorregar ou cair não pune ninguém.
func filtrar(j: Jogador, pedido: Comando) -> Comando:
	var c := Comando.new()
	if not fichas.has(j):
		return pedido
	var f: Dictionary = fichas[j]
	var novos: int = pedido.botoes & ~int(f["antes"])
	f["antes"] = pedido.botoes
	# botão apertado fora de hora não fica guardado para depois: precisa soltar antes
	var barrado := Comando.AGARRAR
	if fase != Fase.VAI:
		barrado |= Comando.EMPURRAR
	f["trava"] = (int(f["trava"]) | (pedido.botoes & barrado)) & pedido.botoes
	if fase == Fase.PREPARO or fase == Fase.FIM or f["lugar"] > 0:
		return c
	if fase == Fase.PARA:
		if f["pego"]:
			return c
		if j.estado == Jogador.Estado.LIVRE and t_fase > TOLERANCIA:
			f["mexe"] = int(f["mexe"]) + 1 if pedido.mover.length() > ZONA else 0
			var motivo := ""
			if novos & Comando.PULAR:
				motivo = "pulou"
			elif int(f["mexe"]) >= PASSOS_MEXER:
				motivo = "andou"
			if motivo != "":
				_flagrar(j, motivo)
				return c
	c.mover = pedido.mover
	c.botoes = pedido.botoes & ~(barrado | int(f["trava"]))
	return c


func _flagrar(j: Jogador, motivo: String) -> void:
	var f: Dictionary = fichas[j]
	f["pego"] = true
	f["flagras"] += 1
	var d := minf(andou(j), maxf(f["melhor"], 0.0))
	var volta := maxf(0.0, floorf((d - RECUO) / TRECHO) * TRECHO)
	f["melhor"] = volta
	var de := j.global_position
	var z := ENTRADA_Z - volta + 0.3 if indo_ao_palco(j) else PALCO_Z + volta - 0.3
	j.renascer(ponto_livre(j, z), PI if indo_ao_palco(j) else 0.0)
	flagrado.emit(j, motivo, de)


## Lugar sem ninguém e sem caixa em cima, o mais perto possível da coluna em que a pessoa estava
func ponto_livre(j: Jogador, z: float) -> Vector3:
	var xs := [0.0, 1.2, -1.2, 2.4, -2.4, 3.6, -3.6]
	xs.sort_custom(func(a, b): return absf(a - j.global_position.x) < absf(b - j.global_position.x))
	var sinal := 1.0 if indo_ao_palco(j) else -1.0
	for recua in [0.0, 1.1, 2.2]: # se a linha estiver cheia, mais para trás; nunca mais para a frente
		for x in xs:
			var p := Vector3(x, 0.05, clampf(z + sinal * recua, PALCO_Z + 0.3, ENTRADA_Z + 1.9))
			if _cabe(j, p):
				_ocupados.append(p)
				return p
	return Vector3(xs[0], 0.05, z)


func _cabe(j: Jogador, p: Vector3) -> bool:
	for o in _ocupados:
		if o.distance_to(p) < 0.9:
			return false
	var s := CapsuleShape3D.new()
	s.radius = Jogador.RAIO + 0.05
	s.height = Jogador.ALTURA - 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.transform = Transform3D(Basis(), p + Vector3.UP * (Jogador.ALTURA * 0.5 + 0.08))
	q.collision_mask = Jogador.CAMADA_MUNDO | Jogador.CAMADA_JOGADOR | Jogador.CAMADA_OBJETO
	q.exclude = [j.get_rid()]
	return j.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


## Quem chegou, por lugar; depois os outros, por distância. Sem inventar vencedor se ninguém chegou.
func classificacao() -> Array:
	var r := ordem.duplicate()
	r.sort_custom(func(a, b):
		var la: int = fichas[a]["lugar"]
		var lb: int = fichas[b]["lugar"]
		if la > 0 and lb > 0:
			return la < lb
		if la > 0 or lb > 0:
			return la > 0
		return progresso(a) > progresso(b))
	return r.map(func(j): return {"jogador": j, "lugar": fichas[j]["lugar"], "progresso": progresso(j), "flagras": fichas[j]["flagras"], "tempo": fichas[j]["tempo"]})
