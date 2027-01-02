class_name RegraLuz
extends RefCounted
## Regras da Luz Vermelha, sem nada de desenho. Roda em quem manda na partida.
## Uma travessia só, em linha reta: corra enquanto o Vovô canta de costas, congele quando ele virar.
## Mexeu no vermelho, está fora. Não cruzou a linha até o tempo acabar, está fora.

signal fase_mudou(fase: Fase)
signal cantou(silaba: int)
signal flagrado(j: Jogador, motivo: String) # o Vovô viu: lá vai o chinelo
signal acertado(j: Jogador, dir: Vector3) # o chinelo chegou
signal saiu(j: Jogador, de: Vector3) # sumiu no confete e foi para o castigo
signal chegou(j: Jogador, lugar: int)
signal acabou(classificacao: Array)

enum Fase { PREPARO, VAI, ATENCAO, PARA, FIM }

# Números para ajustar jogando
const PREPARO := 5.0
const AVISO := 0.70 # a virada: sempre igual, aviso justo nunca encurta
const VAI := Vector2(1.7, 4.0)
const PARA := Vector2(2.0, 3.6)
const LIMITE := 90.0
const TOLERANCIA := 0.12 # começo do PARA em que ainda não vale
const ZONA := 0.25 # direcional abaixo disto é ruído do controle
const PASSOS_MEXER := 4 # precisa segurar por 4 passos (67 ms)
const LARGADA_Z := 45.0
const CHEGADA_Z := -45.0
const PISTA := LARGADA_Z - CHEGADA_Z
const LADO := 15.5 # metade da largura da pista
const SILABAS := 9 # ba-ta-ti-nha fri-ta um dois três
const RITMO := [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.2, 7.6, 9.0]
const VOO := 0.42 # segundos do chinelo no ar
const SOME := 1.25 # do acerto até o confete
const CASTIGO := Vector3(19.6, 0.75, 4.0)

var fase := Fase.PREPARO
var t_fase := 0.0
var dura := PREPARO
var t := 0.0
var fichas := {} # Jogador -> dados da prova
var ordem: Array[Jogador] = []
var silaba := -1
var canto: Array[float] = [] # quando cada sílaba cai, dentro do VAI
var _rng := RandomNumberGenerator.new()
var _saidos := 0


func comecar(jogadores: Array[Jogador], semente: int) -> void:
	_rng.seed = semente
	ordem = jogadores.duplicate()
	fichas.clear()
	for j in ordem:
		fichas[j] = {"fora": false, "motivo": "", "t_fora": 0.0, "bateu": false, "saiu": false, "parou": 0.0, "mexe": 0, "antes": 0, "trava": 0, "lugar": 0, "tempo": 0.0}
	t = 0.0
	_saidos = 0
	_entrar(Fase.PREPARO, PREPARO)


func _entrar(f: Fase, tempo: float) -> void:
	fase = f
	t_fase = 0.0
	dura = tempo
	silaba = -1
	canto.clear()
	if f == Fase.VAI: # mesma cantiga, mas o compasso muda: às vezes dispara no fim, às vezes se arrasta
		var curva := _rng.randf_range(0.72, 1.35)
		for r in RITMO:
			canto.append(pow(float(r) / 10.0, curva) * tempo)
	for j in fichas:
		fichas[j]["mexe"] = 0
	fase_mudou.emit(f)


## Ainda está na disputa
func na_pista(j: Jogador) -> bool:
	return not fichas[j]["fora"] and fichas[j]["lugar"] == 0


func vivos() -> Array:
	return ordem.filter(na_pista)


## Um passo da física. Vem antes dos comandos do mesmo passo: a fase nova já vale para eles.
func passo(delta: float) -> void:
	if fase == Fase.FIM or ordem.is_empty():
		return
	t_fase += delta
	if fase != Fase.PREPARO:
		t += delta
	_cuidar_dos_fora(delta)
	if fase == Fase.VAI:
		while silaba + 1 < canto.size() and t_fase >= canto[silaba + 1]:
			silaba += 1
			cantou.emit(silaba)
	if t_fase >= dura:
		match fase:
			Fase.PREPARO, Fase.PARA:
				_entrar(Fase.VAI, _rng.randf_range(VAI.x, VAI.y))
			Fase.VAI:
				_entrar(Fase.ATENCAO, AVISO)
			Fase.ATENCAO:
				_entrar(Fase.PARA, _rng.randf_range(PARA.x, PARA.y))
	if fase == Fase.VAI or fase == Fase.ATENCAO:
		_conferir_linha()
	if t >= LIMITE:
		for j in vivos():
			_por_fora(j, "tempo")
	if ordem.all(func(j): return fichas[j]["lugar"] > 0 or fichas[j]["saiu"]):
		_entrar(Fase.FIM, INF)
		acabou.emit(classificacao())


## Cruzou a linha. Ser jogado para lá no vermelho só conta quando volta a valer.
func _conferir_linha() -> void:
	var ja := ordem.filter(func(j): return fichas[j]["lugar"] > 0).size()
	for j in ordem:
		if not na_pista(j) or j.global_position.z > CHEGADA_Z:
			continue
		fichas[j]["lugar"] = ja + 1 # dois no mesmo passo dividem o lugar
		fichas[j]["tempo"] = t
		chegou.emit(j, ja + 1)


## Metros andados
func andou(j: Jogador) -> float:
	return clampf(LARGADA_Z - j.global_position.z, 0.0, PISTA)


## 0 a 1 na prova inteira. Quem saiu fica onde foi visto.
func progresso(j: Jogador) -> float:
	var f: Dictionary = fichas[j]
	return 1.0 if f["lugar"] > 0 else float(f["parou"]) / PISTA if f["fora"] else andou(j) / PISTA


## Passa o pedido de cada um pela regra da fase. É aqui que se vê quem mexeu no vermelho:
## pelo comando da pessoa, nunca pela posição, então ser empurrado, escorregar ou cair não elimina ninguém.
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
	if f["lugar"] > 0:
		return _sair_da_linha(j, c)
	if fase == Fase.PREPARO or fase == Fase.FIM or f["fora"]:
		return c
	if fase == Fase.PARA and j.estado == Jogador.Estado.LIVRE and t_fase > TOLERANCIA:
		f["mexe"] = int(f["mexe"]) + 1 if pedido.mover.length() > ZONA else 0
		var motivo := ""
		if novos & Comando.PULAR:
			motivo = "pulou"
		elif int(f["mexe"]) >= PASSOS_MEXER:
			motivo = "andou"
		if motivo != "":
			_por_fora(j, motivo)
			return c
	c.mover = pedido.mover
	c.botoes = pedido.botoes & ~(barrado | int(f["trava"]))
	return c


## Quem chegou anda sozinho até o lugar da comemoração, para não tapar a linha
func _sair_da_linha(j: Jogador, c: Comando) -> Comando:
	var d := lugar_salvo(fichas[j]["lugar"], ordem.find(j)) - j.global_position
	d.y = 0.0
	if d.length() > 0.35 and t - float(fichas[j]["tempo"]) < 5.0:
		var r := d.normalized()
		for o in ordem: # contorna quem já está comemorando
			var v := o.global_position - j.global_position
			v.y = 0.0
			if o != j and v.length() < 1.1 and v.normalized().dot(r) > 0.3:
				r = r.rotated(Vector3.UP, 1.2 if r.cross(v).y < 0.0 else -1.2)
				break
		c.mover = Vector2(r.x, r.z) * clampf(d.length(), 0.45, 1.0)
	elif j.estado == Jogador.Estado.LIVRE:
		j.frente = lerp_angle(j.frente, 0.0, 0.12) # vira para a câmera
	return c


## Primeiro no meio, os outros ao lado. Empate usa a vaga de quem entrou depois na lista.
func lugar_salvo(lugar: int, i: int) -> Vector3:
	var n := lugar - 1
	for k in ordem.size():
		if k < i and fichas[ordem[k]]["lugar"] == lugar:
			n += 1
	var s := 1.0 if n % 2 == 1 else -1.0
	return Vector3(s * ceilf(n / 2.0) * 1.6, 0, CHEGADA_Z - 3.4 - ceilf(n / 2.0) * 0.45)


func _por_fora(j: Jogador, motivo: String) -> void:
	var f: Dictionary = fichas[j]
	f["fora"] = true
	f["motivo"] = motivo
	f["parou"] = andou(j)
	f["tempo"] = t
	f["t_fora"] = -0.14 * _saidos if motivo == "tempo" else 0.0 # no fim do tempo, um chinelo de cada vez
	f["avisou"] = false
	_saidos += 1


## Chinelo no ar, pancada, tombo, confete e castigo
func _cuidar_dos_fora(delta: float) -> void:
	for j in ordem:
		var f: Dictionary = fichas[j]
		if not f["fora"] or f["saiu"]:
			continue
		f["t_fora"] += delta
		if f["t_fora"] >= 0.0 and not f["avisou"]:
			f["avisou"] = true
			flagrado.emit(j, f["motivo"])
		if f["t_fora"] >= VOO and not f["bateu"]:
			f["bateu"] = true
			var dir := Vector3(clampf(j.global_position.x * 0.03, -0.4, 0.4), 0, 1).normalized()
			j.t_protecao = 0.0
			if not j.receber_golpe(dir, 11.5, null, true):
				j.velocity = dir * 11.5 + Vector3.UP * 4.0
			acertado.emit(j, dir)
		if f["t_fora"] >= VOO + SOME:
			f["saiu"] = true
			var de := j.global_position
			j.renascer(CASTIGO + Vector3(0, 0, ordem.find(j) * 1.15 - 3.45), -PI * 0.5)
			saiu.emit(j, de)


## Quem chegou, por lugar; depois os que saíram, por distância. Sem inventar vencedor se ninguém chegou.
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
	return r.map(func(j): return {"jogador": j, "lugar": fichas[j]["lugar"], "progresso": progresso(j), "motivo": fichas[j]["motivo"], "tempo": fichas[j]["tempo"]})
