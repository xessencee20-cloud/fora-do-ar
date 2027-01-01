class_name Jogador
extends CharacterBody3D
## Regras do boneco: andar, correr, pular, agachar, empurrar, agarrar, arremessar e cair.
## Só roda em quem manda na partida (o PC que abriu a sala). Não sabe nada de desenho nem de som:
## avisa por `evento` e Corpo.gd mostra. Nenhum número aqui depende do personagem.

signal evento(nome: String, dados: Dictionary)

enum Estado { LIVRE, DESEQUILIBRADO, MOLE, LEVANTANDO, CARREGADO }

const CAMADA_MUNDO := 1
const CAMADA_JOGADOR := 2
const CAMADA_OBJETO := 4

const RAIO := 0.36
const ALTURA := 1.50
const ALTURA_AGACHADO := 1.12
const ALTURA_MOLE := 0.72

const VEL_ANDAR := 2.9
const VEL_CORRER := 5.8
const VEL_AGACHADO := 1.7
const VEL_CARREGANDO := 3.3
const ACEL_CHAO := 46.0
const ACEL_AR := 15.0
const GIRO := 14.0
const GRAVIDADE := 20.0
const QUEDA_EXTRA := 1.35
const PULO := 7.0
const FOLGA_BORDA := 0.10 # ainda pula logo depois de sair da beirada
const FOLGA_PULO := 0.12 # pulo apertado um pouco antes de tocar o chão

# Empurrão: recua, estoura, recupera
const EMP_ANTECIPA := 0.12
const EMP_GOLPE := 0.10
const EMP_TOTAL := 0.46
const EMP_RECARGA := 0.95
const EMP_ALCANCE := 1.15
const EMP_ANGULO := 0.50 # cosseno: cerca de 60 graus para cada lado
const EMP_AVANCO := 5.2
const EMP_FORCA := 7.4
const EMP_EMBALO := 0.42 # quanto da corrida entra no empurrão
const EMP_SUBIDA := 2.3
const EMP_DERRUBA := 9.0
const PAUSA_IMPACTO := 0.055

const PEGAR_ALCANCE := 1.15
const PEGAR_TEMPO := 0.28
const PEGAR_RECARGA := 0.7
const CARGA_ALTURA := 1.66
const LUTA_TEMPO := 2.6
const LUTA_APERTO := 0.13
const ARREMESSO := 8.6
const ARREMESSO_SUBIDA := 5.0

const DESEQ_TEMPO := 0.50
const MOLE_MIN := 0.85
const MOLE_MAX := 2.6
const LEVANTAR_TEMPO := 0.55
const PROTECAO := 0.7

var id_personagem := "buiu"
## Quem decide os comandos: teclado, robô ou rede. Recebe o próprio jogador e devolve um Comando.
var fonte: Callable

var estado := Estado.LIVRE
var t_estado := 0.0
var frente := 0.0 # ângulo; a frente do boneco é (sen, 0, cos)
var agachado := false
var correndo := false
var t_empurrao := -1.0
var t_recarga := 0.0
var t_pegar := -1.0
var t_protecao := 0.0
var t_pausa := 0.0
var carga: Node3D = null # Jogador ou Objeto que está nas mãos
var carregador: Jogador = null
var luta := 0.0
var dir_golpe := Vector3.ZERO # de onde veio a última pancada

var pos_antes := Vector3.ZERO
var frente_antes := 0.0

var _antes := 0
var _t_ar := 0.0
var _t_pulo := 1.0
var _subindo := false
var _vel_queda := 0.0
var _acertados: Array = []
var _forma: CapsuleShape3D
var _col: CollisionShape3D
var _quieto := 0.0
var _t_repegar := 0.0
var _embalo := 0.0 # velocidade que tinha ao apertar empurrar


func _init() -> void:
	collision_layer = CAMADA_JOGADOR
	collision_mask = CAMADA_MUNDO | CAMADA_JOGADOR | CAMADA_OBJETO
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.25
	safe_margin = 0.02
	_forma = CapsuleShape3D.new()
	_forma.radius = RAIO
	_col = CollisionShape3D.new()
	_col.shape = _forma
	add_child(_col)
	_altura_da_forma(ALTURA)
	add_to_group("jogadores")


func _ready() -> void:
	pos_antes = global_position
	frente_antes = frente


func vetor_frente() -> Vector3:
	return Vector3(sin(frente), 0.0, cos(frente))


func _physics_process(delta: float) -> void:
	simular(fonte.call(self) if fonte.is_valid() else Comando.new(), delta)


## Um passo do jogo. Mesmos comandos, mesmo resultado: é o que a rede vai repetir no PC de cada um.
func simular(cmd: Comando, delta: float) -> void:
	pos_antes = global_position
	frente_antes = frente
	var apertou := cmd.botoes & ~_antes
	_antes = cmd.botoes
	t_recarga = maxf(0.0, t_recarga - delta)
	t_protecao = maxf(0.0, t_protecao - delta)
	_t_repegar = maxf(0.0, _t_repegar - delta)
	if t_pausa > 0.0:
		t_pausa -= delta
		_levar_carga()
		return
	t_estado += delta
	match estado:
		Estado.LIVRE:
			_livre(cmd, apertou, delta)
		Estado.DESEQUILIBRADO:
			_desequilibrado(cmd, delta)
		Estado.MOLE:
			_mole(delta)
		Estado.LEVANTANDO:
			_gravidade(delta)
			_frear(ACEL_CHAO, delta)
			_mexer()
			if t_estado >= LEVANTAR_TEMPO:
				_mudar(Estado.LIVRE)
				t_protecao = PROTECAO
		Estado.CARREGADO:
			_sendo_carregado(apertou, delta)
	_levar_carga()


# --- livre ---

func _livre(cmd: Comando, apertou: int, delta: float) -> void:
	_t_pulo += delta
	if apertou & Comando.PULAR:
		_t_pulo = 0.0
	_t_ar = 0.0 if is_on_floor() else _t_ar + delta

	_agachar(cmd.tem(Comando.AGACHAR) and is_on_floor() and carga == null)

	var desejo := Vector3(cmd.mover.x, 0.0, cmd.mover.y).limit_length(1.0)
	correndo = cmd.tem(Comando.CORRER) and not agachado and carga == null and desejo.length() > 0.1
	var vel := VEL_CORRER if correndo else VEL_ANDAR
	if agachado:
		vel = VEL_AGACHADO
	elif carga != null:
		vel = VEL_CARREGANDO
	if desejo.length() > 0.1 and (t_empurrao < 0.0 or t_empurrao < EMP_ANTECIPA):
		frente = lerp_angle(frente, atan2(desejo.x, desejo.z), 1.0 - exp(-GIRO * delta))

	if t_empurrao >= 0.0:
		_empurrando(desejo, delta)
	elif t_pegar >= 0.0:
		_pegando(delta)
		_andar(desejo * vel * 0.6, delta)
	else:
		_andar(desejo * vel, delta)
		if apertou & Comando.EMPURRAR:
			if carga != null:
				_arremessar(desejo)
			elif t_recarga <= 0.0:
				t_empurrao = 0.0
				t_recarga = EMP_RECARGA
				_embalo = maxf(0.0, Vector3(velocity.x, 0, velocity.z).dot(vetor_frente()))
				_acertados.clear()
				evento.emit("empurrao_prepara", {})
		elif apertou & Comando.AGARRAR:
			if carga != null:
				largar()
			elif _t_repegar <= 0.0:
				t_pegar = 0.0
				evento.emit("pegar_tenta", {})

	if _t_pulo <= FOLGA_PULO and _t_ar <= FOLGA_BORDA and not agachado and t_empurrao < 0.0:
		velocity.y = PULO * (0.9 if carga != null else 1.0)
		_t_pulo = 1.0
		_t_ar = 1.0
		_subindo = true
		evento.emit("pulo", {})
	# Soltar o botão cedo encurta o pulo
	if _subindo and velocity.y > 2.5 and not cmd.tem(Comando.PULAR):
		velocity.y = 2.5
	if velocity.y <= 0.0:
		_subindo = false
	_gravidade(delta)
	_mexer()


func _andar(alvo: Vector3, delta: float) -> void:
	var a := (ACEL_CHAO if is_on_floor() else ACEL_AR) * delta
	var h := Vector3(velocity.x, 0.0, velocity.z).move_toward(alvo, a)
	velocity.x = h.x
	velocity.z = h.z


func _frear(quanto: float, delta: float) -> void:
	var h := Vector3(velocity.x, 0.0, velocity.z).move_toward(Vector3.ZERO, quanto * delta)
	velocity.x = h.x
	velocity.z = h.z


func _gravidade(delta: float) -> void:
	if not is_on_floor():
		velocity.y = maxf(velocity.y - GRAVIDADE * (QUEDA_EXTRA if velocity.y < 0.0 else 1.0) * delta, -28.0)


func _mexer() -> void:
	var no_ar := not is_on_floor()
	_vel_queda = velocity.y
	var antes := velocity
	move_and_slide()
	if no_ar and is_on_floor() and _vel_queda < -2.0:
		evento.emit("pouso", {"forca": clampf(-_vel_queda / 12.0, 0.15, 1.0)})
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o := c.get_collider() as RigidBody3D
		if o != null:
			# esbarrar empurra caixas de leve
			var n := -c.get_normal()
			n.y = 0.0
			var falta := antes.dot(n) - o.linear_velocity.dot(n)
			if falta > 0.0:
				o.apply_central_impulse(n * minf(falta, 3.0) * o.mass * 0.25)


func _agachar(quer: bool) -> void:
	if quer == agachado:
		return
	if not quer and not _cabe_em_pe():
		return
	agachado = quer
	_altura_da_forma(ALTURA_AGACHADO if quer else ALTURA)


func _altura_da_forma(h: float) -> void:
	_forma.height = h
	_col.position.y = h * 0.5


func _cabe_em_pe() -> bool:
	var f := CapsuleShape3D.new()
	f.radius = RAIO - 0.04
	f.height = ALTURA - 0.08
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), global_position + Vector3.UP * (ALTURA * 0.5 + 0.04))
	q.collision_mask = CAMADA_MUNDO
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# --- empurrão ---

func _empurrando(desejo: Vector3, delta: float) -> void:
	var t0 := t_empurrao
	t_empurrao += delta
	if t_empurrao < EMP_ANTECIPA:
		# Recua um pouco: é o aviso de que vem pancada
		if _embalo > VEL_ANDAR + 0.5:
			_andar(vetor_frente() * _embalo, delta) # correndo, não freia: o embalo vai junto
		else:
			_andar(desejo * VEL_ANDAR * 0.5 - vetor_frente() * 0.6, delta)
		return
	if t0 < EMP_ANTECIPA:
		var v := maxf(EMP_AVANCO, _embalo * 1.1)
		velocity.x = vetor_frente().x * v
		velocity.z = vetor_frente().z * v
		evento.emit("empurrao_golpe", {})
	if t_empurrao < EMP_ANTECIPA + EMP_GOLPE:
		_procurar_acerto()
	else:
		_frear(16.0, delta)
	if t_empurrao >= EMP_TOTAL:
		t_empurrao = -1.0


func _na_frente(alcance: float, mascara: int) -> Array:
	var f := SphereShape3D.new()
	f.radius = alcance * 0.62
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), global_position + Vector3.UP * 0.75 + vetor_frente() * alcance * 0.55)
	q.collision_mask = mascara
	q.exclude = [get_rid()]
	var achados: Array = []
	for r in get_world_3d().direct_space_state.intersect_shape(q, 12):
		var n := r["collider"] as Node3D
		if n == null or n == carga or n in achados:
			continue
		var d: Vector3 = n.global_position - global_position
		d.y = 0.0
		if d.length() > 0.25 and d.normalized().dot(vetor_frente()) < EMP_ANGULO:
			continue
		# Não vale através da parede
		var raio := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.7, n.global_position + Vector3.UP * 0.45, CAMADA_MUNDO)
		if get_world_3d().direct_space_state.intersect_ray(raio).is_empty():
			achados.append(n)
	achados.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	return achados


func _procurar_acerto() -> void:
	for n in _na_frente(EMP_ALCANCE, CAMADA_JOGADOR | CAMADA_OBJETO):
		if n in _acertados:
			continue
		_acertados.append(n)
		var forca := EMP_FORCA + (_embalo if _embalo > VEL_ANDAR + 0.5 else 0.0) * EMP_EMBALO
		var d: Vector3 = (n as Node3D).global_position - global_position
		d.y = 0.0
		d = (d.normalized() + vetor_frente()).normalized()
		if n is Jogador:
			if not (n as Jogador).receber_golpe(d, forca, self):
				continue
		elif n is RigidBody3D:
			(n as RigidBody3D).apply_central_impulse((d * forca + Vector3.UP * 2.0) * (n as RigidBody3D).mass * 0.8)
		t_pausa = PAUSA_IMPACTO
		velocity *= 0.35
		evento.emit("empurrao_acerta", {"ponto": global_position + Vector3.UP * 0.85 + d * 0.62, "dir": d, "forca": forca, "alvo": n})


## Devolve falso se a pancada não valeu (protegido ou no chão).
func receber_golpe(dir: Vector3, forca: float, _autor: Node3D = null, derruba := false) -> bool:
	if t_protecao > 0.0 or estado in [Estado.MOLE, Estado.LEVANTANDO, Estado.CARREGADO]:
		return false
	dir_golpe = dir
	var firme := agachado and is_on_floor()
	if firme:
		forca *= 0.5
	var cai := derruba or (not firme and (forca >= EMP_DERRUBA or not is_on_floor() or estado == Estado.DESEQUILIBRADO))
	largar()
	_cancelar_acoes()
	velocity = dir * forca + Vector3.UP * (EMP_SUBIDA * (1.35 if cai else 1.0) * (0.3 if firme else 1.0))
	t_pausa = PAUSA_IMPACTO
	if cai:
		ficar_mole()
	else:
		_mudar(Estado.DESEQUILIBRADO)
	evento.emit("levou", {"dir": dir, "forca": forca, "caiu": cai})
	return true


func _desequilibrado(cmd: Comando, delta: float) -> void:
	_gravidade(delta)
	if is_on_floor() and t_estado > 0.06:
		_frear(13.0, delta)
	# dá para tentar se segurar: um pouco de controle, não muito
	velocity.x += cmd.mover.x * 5.0 * delta
	velocity.z += cmd.mover.y * 5.0 * delta
	_mexer()
	if t_estado >= DESEQ_TEMPO:
		_mudar(Estado.LIVRE)


# --- boneco mole ---

func ficar_mole() -> void:
	largar()
	_cancelar_acoes()
	agachado = false
	_altura_da_forma(ALTURA_MOLE)
	_quieto = 0.0
	_mudar(Estado.MOLE)


func _mole(delta: float) -> void:
	_gravidade(delta)
	var antes := velocity
	var no_ar := not is_on_floor()
	move_and_slide()
	for i in get_slide_collision_count():
		var n := get_slide_collision(i).get_normal()
		var bate := -antes.dot(n)
		if bate > 3.2:
			velocity = antes.bounce(n) * 0.42
			evento.emit("quicou", {"forca": clampf(bate / 12.0, 0.2, 1.0), "ponto": get_slide_collision(i).get_position(), "normal": n})
			break
	if is_on_floor():
		_frear(9.0, delta)
	_quieto = _quieto + delta if is_on_floor() and not no_ar and velocity.length() < 1.2 else 0.0
	if (t_estado > MOLE_MIN and _quieto > 0.22) or (t_estado > MOLE_MAX and is_on_floor()):
		if _cabe_em_pe():
			_altura_da_forma(ALTURA)
		else:
			agachado = true
			_altura_da_forma(ALTURA_AGACHADO)
		_mudar(Estado.LEVANTANDO)
		evento.emit("levanta", {})


# --- agarrar e arremessar ---

func _pegando(delta: float) -> void:
	t_pegar += delta
	if t_pegar > 0.07 and t_pegar < PEGAR_TEMPO * 0.75:
		for n in _na_frente(PEGAR_ALCANCE, CAMADA_JOGADOR | CAMADA_OBJETO):
			if n is Jogador and (n as Jogador)._pode_ser_pego():
				carga = n
				(n as Jogador)._foi_pego(self)
			elif n is Objeto and (n as Objeto).dono == null:
				carga = n
				(n as Objeto).ser_pego(self)
			else:
				continue
			t_pegar = -1.0
			evento.emit("pegou", {"alvo": n})
			return
	if t_pegar >= PEGAR_TEMPO:
		t_pegar = -1.0
		_t_repegar = PEGAR_RECARGA


func _pode_ser_pego() -> bool:
	return t_protecao <= 0.0 and carga == null and estado in [Estado.LIVRE, Estado.DESEQUILIBRADO]


func _foi_pego(quem: Jogador) -> void:
	_cancelar_acoes()
	agachado = false
	_altura_da_forma(ALTURA)
	carregador = quem
	luta = 0.0
	collision_layer = 0
	collision_mask = 0
	_mudar(Estado.CARREGADO)
	evento.emit("foi_pego", {})


func _sendo_carregado(apertou: int, delta: float) -> void:
	if carregador == null or not is_instance_valid(carregador):
		soltar_de(Vector3.UP * 2.0, false)
		return
	frente = carregador.frente
	luta += delta / LUTA_TEMPO
	if apertou & Comando.PULAR:
		luta += LUTA_APERTO
		evento.emit("se_debate", {})
	if luta >= 1.0:
		var c := carregador
		c.carga = null
		c._t_repegar = PEGAR_RECARGA * 2.0
		soltar_de(c.vetor_frente() * 2.5 + Vector3.UP * 4.0, false)
		t_protecao = PROTECAO
		evento.emit("escapou", {})
		c.receber_golpe(-c.vetor_frente(), 3.0)


func _levar_carga() -> void:
	if carga == null:
		return
	if not is_instance_valid(carga):
		carga = null
		return
	carga.global_position = global_position + Vector3.UP * CARGA_ALTURA
	if carga is Objeto:
		(carga as Objeto).acompanhar(frente)


## Sai das mãos de alguém. O ponto de saída nunca fica dentro de parede.
func soltar_de(vel: Vector3, mole: bool) -> void:
	carregador = null
	collision_layer = CAMADA_JOGADOR
	collision_mask = CAMADA_MUNDO | CAMADA_JOGADOR | CAMADA_OBJETO
	velocity = vel
	if mole:
		ficar_mole()
	else:
		_altura_da_forma(ALTURA)
		_mudar(Estado.LIVRE)
		_t_ar = 1.0


func _ponto_de_saida(alvo: Vector3) -> Vector3:
	var f := SphereShape3D.new()
	f.radius = RAIO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), global_position + Vector3.UP * 0.9)
	q.motion = alvo + Vector3.UP * RAIO - q.transform.origin
	q.collision_mask = CAMADA_MUNDO
	var livre := get_world_3d().direct_space_state.cast_motion(q)
	return q.transform.origin + q.motion * livre[0] - Vector3.UP * RAIO


func largar() -> void:
	if carga == null:
		return
	var n := carga
	carga = null
	_t_repegar = PEGAR_RECARGA
	if not is_instance_valid(n):
		return
	n.global_position = _ponto_de_saida(global_position + vetor_frente() * 0.95 + Vector3.UP * 0.35)
	if n is Jogador:
		(n as Jogador).soltar_de(velocity * 0.5, false)
		(n as Jogador).t_protecao = 0.35
	else:
		(n as Objeto).ser_solto(velocity * 0.6 + Vector3.UP * 0.5, false)
	evento.emit("largou", {})


func _arremessar(desejo: Vector3) -> void:
	if desejo.length() > 0.3:
		frente = atan2(desejo.x, desejo.z)
	var n := carga
	carga = null
	_t_repegar = PEGAR_RECARGA
	t_recarga = maxf(t_recarga, 0.45)
	n.global_position = _ponto_de_saida(global_position + vetor_frente() * 0.8 + Vector3.UP * 1.35)
	var vel := vetor_frente() * ARREMESSO + Vector3(velocity.x, 0, velocity.z) * 0.4 + Vector3.UP * ARREMESSO_SUBIDA
	if n is Jogador:
		(n as Jogador).dir_golpe = vetor_frente()
		(n as Jogador).soltar_de(vel, true)
	else:
		# coisa vai mais reta que gente, para dar de acertar
		(n as Objeto).ser_solto(vetor_frente() * ARREMESSO * 1.25 + Vector3.UP * 2.4, true)
	evento.emit("arremessou", {"alvo": n})


# --- geral ---

func _cancelar_acoes() -> void:
	t_empurrao = -1.0
	t_pegar = -1.0
	correndo = false


func _mudar(novo: Estado) -> void:
	estado = novo
	t_estado = 0.0


## Volta ao jogo num ponto, limpo.
func renascer(ponto: Vector3, olhar: float) -> void:
	if carregador != null and is_instance_valid(carregador):
		carregador.carga = null
	largar()
	_cancelar_acoes()
	soltar_de(Vector3.ZERO, false)
	agachado = false
	global_position = ponto
	pos_antes = ponto
	frente = olhar
	frente_antes = olhar
	t_recarga = 0.0
	t_pausa = 0.0
	t_protecao = 1.2
	evento.emit("renasceu", {})
