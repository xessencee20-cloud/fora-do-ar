class_name RoboLuz
extends RefCounted
## Completa as vagas na Luz Vermelha. Joga só com Comando e vê o mesmo que uma pessoa: a fase e quem está perto.
## Reage com atraso, às vezes se distrai e leva chinelada, e empurra quem estiver na frente. Os medrosos param antes do "três".

var regra: RegraLuz
var reacao := 0.38 # segundos para parar depois do aviso
var distrai := 0.06 # chance de só notar tarde demais
var encrenca := 0.55 # vontade de empurrar
var _rng := RandomNumberGenerator.new()
var _freia := 0.4
var medo := 0.3 # chance de parar antes da hora
var _ate := 99 # sílaba em que o medroso para
var _larga := 0.2
var _fase := -1
var _lado := 1.0
var _desvio := 0.0
var _conta := 0
var _pos := Vector3.ZERO
var _preso := 0
var _coluna := 0.0


func _init(r: RegraLuz, semente: int) -> void:
	regra = r
	_rng.seed = semente * 7919 + 13
	reacao = _rng.randf_range(0.24, 0.46)
	distrai = _rng.randf_range(0.04, 0.13)
	medo = _rng.randf_range(0.10, 0.45)
	encrenca = _rng.randf_range(0.30, 0.80)
	_coluna = _rng.randf_range(-7.0, 7.0)
	_lado = 1.0 if _rng.randf() < 0.5 else -1.0


func comando(j: Jogador) -> Comando:
	var c := Comando.new()
	if int(regra.fase) != _fase:
		_fase = regra.fase
		if regra.fase == RegraLuz.Fase.ATENCAO:
			_freia = reacao * _rng.randf_range(0.75, 1.3)
			if _rng.randf() < distrai:
				_freia = RegraLuz.AVISO + _rng.randf_range(0.18, 0.40)
		elif regra.fase == RegraLuz.Fase.VAI:
			_larga = _rng.randf_range(0.10, 0.42)
			_ate = _rng.randi_range(6, 8) if _rng.randf() < medo else 99
	var anda := false
	match regra.fase:
		RegraLuz.Fase.VAI:
			anda = regra.t_fase > _larga and regra.silaba < _ate
		RegraLuz.Fase.ATENCAO:
			anda = regra.t_fase < _freia and _ate == 99
		RegraLuz.Fase.PARA:
			anda = RegraLuz.AVISO + regra.t_fase < _freia and _ate == 99
	if not anda or not regra.na_pista(j):
		_pos = j.global_position
		_preso = 0
		return c
	_conta += 1
	var rumo := Vector3(clampf((_coluna - j.global_position.x) * 0.12, -0.35, 0.35), 0, -1.0).normalized()
	if _conta % 5 == 0:
		_desvio = _caminho(j, rumo)
	rumo = rumo.rotated(Vector3.UP, _desvio)
	c.mover = Vector2(rumo.x, rumo.z)
	c.botoes = Comando.CORRER
	if _conta % 45 == 0: # empacou: pula e troca de lado
		_preso = _preso + 1 if j.global_position.distance_to(_pos) < 0.7 else 0
		_pos = j.global_position
		if _preso > 0:
			_lado = -_lado
			_coluna = _rng.randf_range(-9.0, 9.0)
			c.botoes |= Comando.PULAR
	if regra.fase == RegraLuz.Fase.VAI and j.t_recarga <= 0.0 and _conta % 6 == 0:
		for o in regra.ordem:
			if o == j or not regra.na_pista(o) or o.estado != Jogador.Estado.LIVRE:
				continue
			var d := o.global_position - j.global_position
			if d.length() < 1.45 and d.normalized().dot(j.vetor_frente()) > 0.75 and _rng.randf() < encrenca * 0.35:
				c.botoes |= Comando.EMPURRAR
	return c


## Menor desvio que deixa passar: olha 1,7 m à frente em vários ângulos
func _caminho(j: Jogador, rumo: Vector3) -> float:
	var f := SphereShape3D.new()
	f.radius = 0.40
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), j.global_position + Vector3.UP * 0.62)
	q.collision_mask = Jogador.CAMADA_MUNDO | Jogador.CAMADA_OBJETO
	var melhor := 0.0
	var nota := -1.0
	for a in [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35, 1.8, -1.8]:
		var v := rumo.rotated(Vector3.UP, a * _lado) * 1.7
		q.motion = v
		var livre: float = j.get_world_3d().direct_space_state.cast_motion(q)[0]
		var n := livre - absf(a) * 0.16
		if livre > 0.97:
			return a * _lado
		if n > nota:
			nota = n
			melhor = a * _lado
	return melhor
