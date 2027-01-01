class_name Corpo
extends Node3D
## O que se vê do boneco: modelo, rosto, animação calculada, boneco mole e chapéu.
## Lê o estado de um Jogador e nunca decide nada do jogo.
## Alvos das mãos como em Gestos.gd: x para fora, y para cima, z para a frente, em unidades de 1,5 de altura.

var jogador: Jogador
var modelo: Node3D
var esqueleto: Skeleton3D
var malha: MeshInstance3D
var cadeira := false
var escala := 1.0
var pos_visual := Vector3.ZERO
var frente_visual := 0.0
var gesto := "" # gesto de Gestos.gd tocado quando está parado (lobby, placar)

var _g := {}
var _p := {}
var _rosto := {}
var _mole: BonecoMole
var _pose_mole: Array = [] # [posição, rotação] de cada osso quando começou a levantar
var _fase := 0.0
var _t := 0.0
var _t_pouso := 9.0
var _forca_pouso := 0.0
var _t_debate := 9.0
var _vel_suave := Vector3.ZERO
var _inclina := Vector2.ZERO
var _t_gesto := 0.0
var _pos_ult := Vector3.ZERO
var _passo_ant := 0


func montar(dono: Jogador) -> void:
	jogador = dono
	top_level = true
	var ficha := Elenco.achar(dono.id_personagem)
	cadeira = ficha["cadeira"]
	var caminho := "res://assets/characters/%s.scn" % ficha["id"]
	modelo = (load(caminho) as PackedScene).instantiate()
	add_child(modelo)
	esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	malha = modelo.find_children("*", "MeshInstance3D", true, false)[0]
	# Do Godot 4.6 em diante a malha não acha o esqueleto sozinha nestes modelos
	malha.skeleton = malha.get_path_to(esqueleto)
	malha.extra_cull_margin = 2.0
	var mat := malha.get_active_material(0)
	if mat is StandardMaterial3D:
		var fm := FaceFx.material_for(caminho, (mat as StandardMaterial3D).albedo_texture)
		if fm != null:
			malha.set_surface_override_material(0, fm)
			_rosto = {"face_mat": fm}
	var mapa := {}
	for b in esqueleto.get_bone_count():
		mapa[esqueleto.get_bone_name(b).trim_prefix("mixamorig_").to_lower()] = esqueleto.get_bone_name(b)
	_g = Gestos.preparar(esqueleto, modelo, caminho, mapa)
	assert(not _g.is_empty(), "esqueleto sem os 20 ossos esperados")
	escala = float(ficha["altura"]) / malha.get_aabb().size.y
	modelo.scale = Vector3.ONE * escala
	_mole = BonecoMole.new()
	add_child(_mole)
	_mole.preparar(self, _g)
	jogador.evento.connect(_ao_evento)
	_pos_ult = jogador.global_position


func _ao_evento(nome: String, d: Dictionary) -> void:
	match nome:
		"pouso":
			_t_pouso = 0.0
			_forca_pouso = d["forca"]
		"se_debate":
			_t_debate = 0.0
		"levanta":
			_guardar_pose_mole()
			_mole.parar()
		"renasceu":
			_mole.parar()
			_pose_mole = []
			_pos_ult = jogador.global_position


func _physics_process(delta: float) -> void:
	if jogador == null:
		return
	if jogador.estado == Jogador.Estado.MOLE:
		if not _mole.ativo:
			_mole.comecar(jogador.velocity, jogador.dir_golpe)
		_mole.seguir(jogador, delta)
	elif _mole.ativo:
		_mole.parar()


func _process(delta: float) -> void:
	if jogador == null:
		return
	_t += delta
	_t_pouso += delta
	_t_debate += delta
	_onde(delta)
	FaceFx.update(_rosto, delta)
	if _mole.ativo:
		_zerar_modelo()
		_mole.aplicar(esqueleto, Engine.get_physics_interpolation_fraction())
		return
	var alvo := _alvo(delta)
	var k: float = alvo["_k"]
	var parado := jogador.t_pausa > 0.0
	if parado:
		k = 0.0
	var f := 1.0 if _p.is_empty() else 1.0 - exp(-k * delta)
	for c in alvo:
		_p[c] = alvo[c] if not _p.has(c) else lerp(_p[c], alvo[c], f)
	_resolver(_p)
	if jogador.estado == Jogador.Estado.LEVANTANDO and not _pose_mole.is_empty():
		_misturar_levantar(smoothstep(0.0, 1.0, jogador.t_estado / Jogador.LEVANTAR_TEMPO))


## Posição entre dois passos da física, para ficar liso em qualquer taxa de quadros
func _onde(delta: float) -> void:
	var fr := Engine.get_physics_interpolation_fraction()
	var c := jogador.carregador
	if jogador.estado == Jogador.Estado.CARREGADO and c != null and is_instance_valid(c) and c.has_meta("corpo"):
		var cc: Corpo = c.get_meta("corpo")
		pos_visual = cc.pos_visual + Vector3.UP * (Jogador.CARGA_ALTURA + cc._balanco() * 0.5)
		frente_visual = cc.frente_visual
	else:
		pos_visual = jogador.pos_antes.lerp(jogador.global_position, fr)
		if jogador.pos_antes.distance_to(jogador.global_position) > 2.5:
			pos_visual = jogador.global_position
		frente_visual = lerp_angle(jogador.frente_antes, jogador.frente, fr)
	global_position = pos_visual
	rotation = Vector3(0, frente_visual, 0)
	# Aceleração e curva, para o corpo inclinar
	var v := jogador.velocity
	v.y = 0.0
	var antes := _vel_suave
	_vel_suave = _vel_suave.lerp(v, 1.0 - exp(-12.0 * delta))
	var acel := (_vel_suave - antes) / maxf(delta, 0.001)
	var local := acel.rotated(Vector3.UP, -frente_visual)
	_inclina = _inclina.lerp(Vector2(clampf(local.z / 40.0, -1, 1), clampf(local.x / 40.0, -1, 1)), 1.0 - exp(-10.0 * delta))


func _balanco() -> float:
	return absf(cos(_fase)) * 0.04 if not cadeira else 0.0


func _zerar_modelo() -> void:
	modelo.position = Vector3.ZERO
	modelo.rotation = Vector3.ZERO
	modelo.scale = Vector3.ONE * escala


# --- escolha da pose ---

func _base() -> Dictionary:
	var p := Gestos.pose("breathing_idle", _t, 2.5, float(jogador.get_instance_id() % 7), 0.0, cadeira, _g)
	p["inc"] = Vector3.ZERO # corpo inteiro: inclina para a frente (x), gira (y), tomba (z)
	p["off"] = Vector3.ZERO
	p["est"] = 1.5 # quanto o braço pode esticar
	p["_k"] = 16.0
	return p


func _m(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)


func _alvo(delta: float) -> Dictionary:
	var j := jogador
	var E := Jogador.Estado
	var vh := Vector3(j.velocity.x, 0, j.velocity.z).length()
	var p := _base()
	var boca: Vector3 = _g["rosto"]["boca"]
	var lado: float = _g["rosto"]["lado"]
	match j.estado:
		E.CARREGADO:
			_pose_carregado(p, lado)
			return p
		E.DESEQUILIBRADO:
			# Moinho de vento com os braços, corpo jogado na direção do golpe
			var d := j.dir_golpe.rotated(Vector3.UP, -frente_visual)
			var q := 1.0 - smoothstep(0.25, Jogador.DESEQ_TEMPO, j.t_estado)
			var w := j.t_estado * 24.0
			p["inc"] = Vector3(d.z * 0.42, 0.0, -d.x * 0.42) * q * (0.55 if cadeira else 1.0)
			p["tr"] = Vector3(d.z * 0.30, sin(w * 0.5) * 0.25, -d.x * 0.30) * q
			p["ca"] = Vector3(-d.z * 0.5, 0, d.x * 0.4) * q
			p["me"] = _m(0.44, 0.84 + sin(w) * 0.26, cos(w) * 0.26)
			p["md"] = _m(0.44, 0.84 - sin(w) * 0.26, -cos(w) * 0.26)
			p["pe"] = sin(w * 0.7) * 0.6
			p["pd"] = -sin(w * 0.7) * 0.6
			p["je"] = 0.5
			p["jd"] = 0.5
			p["_k"] = 30.0
			return p
		E.LEVANTANDO:
			var q := 1.0 - smoothstep(0.15, 1.0, j.t_estado / Jogador.LEVANTAR_TEMPO)
			_dobrar(p, q)
			p["_k"] = 40.0
			return p
	# --- pernas e tronco conforme o movimento ---
	var no_chao := j.is_on_floor() or j._t_ar < 0.07
	if no_chao:
		var corre := smoothstep(3.1, 5.2, vh)
		var passo := lerpf(0.95, 1.75, corre) # metros por ciclo
		_fase = fmod(_fase + delta * vh / passo * TAU, TAU * 4.0) if j.t_pausa <= 0.0 else _fase
		var anda := smoothstep(0.15, 1.4, vh)
		var s := sin(_fase)
		var c := cos(_fase)
		var n := int(floor(_fase / PI))
		if n != _passo_ant and anda > 0.5 and not cadeira:
			j.evento.emit("passo", {"forca": 0.35 + corre * 0.65})
		_passo_ant = n
		if gesto != "" and anda < 0.1:
			_t_gesto += delta
			var q := Gestos.pose(gesto, _t_gesto, 2.5, 0.0, 0.0, cadeira, _g)
			for k in q:
				p[k] = q[k]
		elif anda > 0.02 and not cadeira:
			var amp := lerpf(0.55, 1.05, corre) * anda
			p["pe"] = s * amp + 0.15 * corre
			p["pd"] = -s * amp + 0.15 * corre
			p["je"] = (0.25 + maxf(0.0, c) * lerpf(0.8, 1.7, corre)) * anda
			p["jd"] = (0.25 + maxf(0.0, -c) * lerpf(0.8, 1.7, corre)) * anda
			p["y"] = absf(c) * lerpf(0.030, 0.085, corre) * anda
			p["tr"] = Vector3(lerpf(0.05, 0.30, corre) * anda, -s * lerpf(0.10, 0.28, corre) * anda, 0.0)
			p["ca"] = Vector3(-0.12 * corre, s * 0.10 * anda, s * 0.05 * anda)
			var br := lerpf(0.15, 0.30, corre)
			p["me"] = _m(0.29, 0.50 + corre * 0.12, 0.05 + corre * 0.06 - s * br).lerp(p["me"], 1.0 - anda)
			p["md"] = _m(0.29, 0.50 + corre * 0.12, 0.05 + corre * 0.06 + s * br).lerp(p["md"], 1.0 - anda)
			p["me"].y += maxf(0.0, -s) * br * 0.5 * anda
			p["md"].y += maxf(0.0, s) * br * 0.5 * anda
			p["_k"] = 34.0
		elif cadeira:
			# Cadeira: o corpo acompanha a arrancada; correndo, ele se joga para a frente
			p["tr"] = Vector3(0.06 * anda + 0.26 * corre, 0.0, 0.0)
			p["ca"] = Vector3(-0.16 * corre, sin(_t * 1.3) * 0.08, 0.0)
			p["y"] = sin(_t * 31.0) * 0.004 * anda
		p["inc"] += Vector3(_inclina.x * (-0.16 if cadeira else 0.20), 0.0, -_inclina.y * 0.22)
	else:
		_pose_no_ar(p, j.velocity.y)
	if j.agachado:
		_dobrar(p, 1.0)
		var s2 := sin(_fase)
		p["pe"] += s2 * 0.35 * smoothstep(0.1, 1.0, vh)
		p["pd"] -= s2 * 0.35 * smoothstep(0.1, 1.0, vh)
	# Amassa ao cair no chão
	if _t_pouso < 0.28 and no_chao:
		var q := sin(_t_pouso / 0.28 * PI) * _forca_pouso
		p["sq"] -= 0.20 * q
		p["tr"].x += 0.28 * q
		p["je"] += 0.5 * q
		p["jd"] += 0.5 * q
		p["pe"] += 0.3 * q
		p["pd"] += 0.3 * q
		p["_k"] = 40.0
	# --- braços conforme a ação ---
	if j.carga != null:
		var bal := sin(_fase) * 0.02
		p["me"] = _m(0.40, 1.34 + bal, 0.06)
		p["md"] = _m(0.40, 1.34 - bal, 0.06)
		p["est"] = 2.1
		p["omb"] = 1.0
		p["tr"].x = minf(p["tr"].x, 0.05) - 0.04
		p["ca"] = Vector3(-0.06, 0.0, bal)
		p["_k"] = maxf(p["_k"], 24.0)
	elif j.t_empurrao >= 0.0:
		_pose_empurrao(p, j.t_empurrao, boca)
	elif j.t_pegar >= 0.0:
		var q := smoothstep(0.0, 0.10, j.t_pegar)
		p["me"] = (p["me"] as Vector3).lerp(_m(0.26, 0.74, 0.50), q)
		p["md"] = (p["md"] as Vector3).lerp(_m(0.26, 0.74, 0.50), q)
		p["est"] = 1.7
		p["tr"].x += 0.34 * q
		p["ca"].x -= 0.20 * q
		p["_k"] = 38.0
	return p


func _pose_empurrao(p: Dictionary, t: float, boca: Vector3) -> void:
	var a := Jogador.EMP_ANTECIPA
	var g := a + Jogador.EMP_GOLPE
	p["est"] = 1.85
	p["pe"] *= 0.4
	p["pd"] *= 0.4
	if t < a:
		# Recua e arma: mãos no peito, corpo para trás, pés plantados
		var q := smoothstep(0.0, a * 0.8, t)
		p["me"] = (p["me"] as Vector3).lerp(_m(0.20, 0.74, 0.17), q)
		p["md"] = p["me"]
		p["cot"] = 0.0
		p["tr"] = Vector3(-0.34, 0.0, 0.0) * q
		p["ca"] = Vector3(0.22, 0.0, 0.0) * q
		p["inc"] = Vector3(-0.16 * q, 0, 0)
		p["sq"] = 1.0 - 0.10 * q
		p["pd"] = -0.45 * q
		p["pe"] = 0.25 * q
		p["_k"] = 42.0
	elif t < g + 0.05:
		p["me"] = _m(0.15, 0.74, 0.66)
		p["md"] = p["me"]
		p["tr"] = Vector3(0.52, 0.0, 0.0)
		p["ca"] = Vector3(-0.38, 0.0, 0.0)
		p["inc"] = Vector3(0.20 if not cadeira else 0.10, 0, 0)
		p["sq"] = 1.05
		p["pe"] = 0.75
		p["pd"] = -0.80
		p["je"] = 0.5
		p["_k"] = 75.0
	else:
		var q := 1.0 - smoothstep(g + 0.05, Jogador.EMP_TOTAL, t)
		p["me"] = (p["me"] as Vector3).lerp(_m(0.20, 0.66, 0.44), q)
		p["md"] = p["me"]
		p["tr"] = Vector3(0.34 * q, 0.0, 0.0)
		p["ca"] = Vector3(-0.18 * q, 0.0, 0.0)
		p["pe"] = 0.5 * q
		p["pd"] = -0.4 * q
		p["_k"] = 20.0


func _pose_no_ar(p: Dictionary, vy: float) -> void:
	var sobe := smoothstep(-3.0, 3.0, vy)
	var w := _t * 15.0
	var desce := smoothstep(-5.0, -11.0, vy) # caindo de longe: bate os braços
	var sobe_m := _m(0.40, 0.98, 0.14)
	var cai_m := _m(0.47, 0.92, 0.0)
	p["me"] = cai_m.lerp(sobe_m, sobe) + _m(0, sin(w) * 0.20, cos(w) * 0.10) * desce
	p["md"] = cai_m.lerp(sobe_m, sobe) + _m(0, -sin(w) * 0.20, -cos(w) * 0.10) * desce
	p["pe"] = lerpf(0.35, 0.95, sobe) + sin(w) * 0.6 * desce
	p["pd"] = lerpf(-0.25, -0.30, sobe) - sin(w) * 0.6 * desce
	p["je"] = lerpf(0.5, 1.5, sobe)
	p["jd"] = lerpf(0.4, 0.9, sobe)
	p["tr"] = Vector3(lerpf(0.16, 0.02, sobe), 0.0, 0.0)
	p["ca"] = Vector3(lerpf(0.18, -0.16, sobe), 0.0, 0.0)
	p["sq"] = 1.0 + clampf(absf(vy) * 0.008, 0.0, 0.07)
	if cadeira:
		p["inc"] = Vector3(lerpf(0.06, -0.13, sobe), 0, sin(w * 0.4) * 0.04 * desce)
	p["_k"] = 20.0


func _dobrar(p: Dictionary, q: float) -> void:
	if cadeira:
		# Abaixa o tronco sobre os joelhos; fica da mesma altura que os outros agachados
		p["tr"] = (p["tr"] as Vector3).lerp(Vector3(1.30, 0.0, 0.0), q)
		p["ca"] = (p["ca"] as Vector3).lerp(Vector3(-0.15, 0.0, 0.0), q)
		return
	p["pe"] = lerpf(p["pe"], 1.25, q)
	p["pd"] = lerpf(p["pd"], 1.25, q)
	p["je"] = lerpf(p["je"], 2.15, q)
	p["jd"] = lerpf(p["jd"], 2.15, q)
	p["ab"] = lerpf(p["ab"], 0.35, q)
	p["y"] = lerpf(p["y"], -0.19, q)
	p["sq"] = lerpf(p["sq"], 0.86, q)
	p["tr"] = (p["tr"] as Vector3).lerp(Vector3(0.72, 0.0, 0.0), q)
	p["ca"] = (p["ca"] as Vector3).lerp(Vector3(-0.40, 0.0, 0.0), q)
	p["me"] = (p["me"] as Vector3).lerp(_m(0.25, 0.44, 0.30), q)
	p["md"] = (p["md"] as Vector3).lerp(_m(0.25, 0.44, 0.30), q)


func _pose_carregado(p: Dictionary, lado: float) -> void:
	var forte := 1.0 - smoothstep(0.0, 0.35, _t_debate)
	var w := _t * lerpf(9.0, 26.0, forte)
	var am := lerpf(0.10, 0.24, forte)
	p["me"] = _m(lado + 0.14, 0.95 + sin(w) * am, 0.16 + cos(w) * am)
	p["md"] = _m(lado + 0.14, 0.95 - sin(w) * am, 0.16 - cos(w) * am)
	p["ca"] = Vector3(-0.1, sin(w * 0.5) * 0.3, 0.0)
	p["tr"] = Vector3(0.0, sin(w * 0.5) * 0.2, sin(w * 0.5) * 0.10)
	if cadeira:
		# Erguido de pé, com cadeira e tudo
		p["inc"] = Vector3(-0.08 + cos(w * 0.5) * 0.05, 0, sin(w * 0.5) * (0.06 + 0.08 * forte))
	else:
		p["inc"] = Vector3(0.0, 0.0, PI * 0.5 + sin(w * 0.5) * 0.06)
		p["off"] = Vector3(0.66, 0.26, 0.0)
		p["pe"] = sin(w) * 0.8
		p["pd"] = -sin(w) * 0.8
		p["je"] = 0.5 + cos(w) * 0.4
		p["jd"] = 0.5 - cos(w) * 0.4
	p["_k"] = 22.0


# --- da pose aos ossos (mesma conta de Gestos.aplicar, com corpo inteiro inclinando) ---

func _resolver(p: Dictionary) -> void:
	var pos: Dictionary = _g["pos"]
	var tr: Vector3 = p["tr"]
	var ca: Vector3 = p["ca"]
	var rt := Basis.from_euler(tr)
	var rc := rt * Basis.from_euler(ca)
	var h0: Vector3 = pos["head"]
	var q0: Vector3 = pos["spine"]
	var h1: Vector3 = q0 + rt * (h0 - q0)
	var maos := {}
	for par in [["me", 1.0], ["md", -1.0]]:
		var m: Vector3 = p[par[0]]
		m.x *= float(par[1])
		m.y += ((pos["leftarm"] as Vector3).y - 0.731) * smoothstep(0.50, 0.66, m.y) * (1.0 - float(p["nc"]))
		maos[par[0]] = (q0 + Basis.from_euler(tr * 0.75) * (m - q0)).lerp(h1 + rc * (m - h0), float(p["nc"]))
	var R := {}
	var P := {}
	var passo := Basis.from_euler(tr / 3.0)
	R["hips"] = Basis.IDENTITY
	P["hips"] = pos["hips"]
	Gestos._filho("spine", passo, R, P, pos)
	Gestos._filho("spine1", R["spine"] * passo, R, P, pos)
	Gestos._filho("spine2", R["spine1"] * passo, R, P, pos)
	Gestos._filho("neck", R["spine2"] * Basis.from_euler(ca * 0.35), R, P, pos)
	Gestos._filho("head", R["neck"] * Basis.from_euler(ca * 0.65), R, P, pos)
	var estica := {}
	for par in [["left", 1.0, "me"], ["right", -1.0, "md"]]:
		var n: String = par[0]
		var s: float = par[1]
		var T: Vector3 = maos[par[2]]
		var ergue: float = clampf((T.y - (pos[n + "arm"] as Vector3).y) / 0.3, 0.0, 1.0) * 0.38 + float(p["omb"]) * 0.30
		Gestos._filho(n + "shoulder", R["spine2"] * Basis(Vector3(0, 0, 1), ergue * s), R, P, pos)
		var bp: Vector3 = P[n + "shoulder"] + (R[n + "shoulder"] as Basis) * (pos[n + "arm"] - pos[n + "shoulder"])
		P[n + "arm"] = bp
		var v1: Vector3 = pos[n + "forearm"] - pos[n + "arm"]
		var v2: Vector3 = pos[n + "hand"] - pos[n + "forearm"]
		var d: Vector3 = T - bp
		var es: float = clampf(d.length() / ((v1.length() + v2.length()) * 0.985), 1.0, float(p["est"]))
		var l1: float = v1.length() * es
		var l2: float = v2.length() * es
		var dist: float = clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.992)
		var dir := d.normalized()
		var polo := Vector3(s, -0.75 + clampf((T.y - bp.y) * 2.2, 0.0, 0.75), -0.20).lerp(Vector3(s * 0.55, -1.0, 0.15), float(p["cot"]))
		polo = polo - dir * polo.dot(dir)
		polo = polo.normalized() if polo.length() > 0.001 else Vector3(s, 0, 0)
		var a: float = (l1 * l1 + dist * dist - l2 * l2) / (2.0 * dist)
		var cot: Vector3 = bp + dir * a + polo * sqrt(maxf(0.0, l1 * l1 - a * a))
		var rb: Basis = R["spine2"]
		var ra := Basis(Gestos._arco(rb * v1, cot - bp)) * rb
		R[n + "arm"] = ra
		R[n + "forearm"] = Basis(Gestos._arco(ra * v2, bp + dir * dist - cot)) * ra
		R[n + "hand"] = R[n + "forearm"]
		estica[n] = es
	for par in [["left", 1.0, "pe", "je"], ["right", -1.0, "pd", "jd"]]:
		var n: String = par[0]
		var coxa: float = 0.0 if cadeira else float(p[par[2]])
		var joelho: float = 0.0 if cadeira else float(p[par[3]])
		var rc1 := Basis(Vector3(0, 0, 1), (0.0 if cadeira else float(p["ab"])) * float(par[1])) * Basis(Vector3(1, 0, 0), -coxa)
		R[n + "upleg"] = rc1
		R[n + "leg"] = rc1 * Basis(Vector3(1, 0, 0), joelho)
		R[n + "foot"] = Basis(Vector3(1, 0, 0), (joelho - coxa) * 0.45)
	var idx: Dictionary = _g["idx"]
	var base: Dictionary = _g["base"]
	for o in Gestos.OSSOS:
		var gb: Basis = (R[o] as Basis) * (base[o] as Basis)
		if Gestos.PAI.has(o):
			gb = ((R[Gestos.PAI[o]] as Basis) * (base[Gestos.PAI[o]] as Basis)).transposed() * gb
		else:
			gb = esqueleto.get_bone_rest(idx[o]).basis
		esqueleto.set_bone_pose_rotation(idx[o], gb.get_rotation_quaternion())
		esqueleto.set_bone_pose_position(idx[o], _g["local"][o])
		esqueleto.set_bone_pose_scale(idx[o], Vector3.ONE)
	for n in estica:
		for o in ["forearm", "hand"]:
			esqueleto.set_bone_pose_position(idx[n + o], (_g["local"][n + o] as Vector3) * float(estica[n]))
	# Corpo inteiro: amassa, sobe e inclina em torno do pé (ou das rodas)
	var sq: float = 1.0 if cadeira else float(p["sq"])
	var inc: Vector3 = p["inc"]
	modelo.scale = Vector3(escala / sqrt(sq), escala * sq, escala / sqrt(sq))
	modelo.rotation = inc
	var off: Vector3 = p["off"]
	# a roda ou o pé que fica embaixo não afunda no chão
	var sobe := 0.0
	if cadeira:
		sobe = absf(sin(inc.x)) * 0.30 + absf(sin(inc.z)) * 0.30
	modelo.position = Vector3(float(p["sx"]), float(p["y"]) * escala + sobe, 0.0) + off


# --- do chão para em pé ---

func _guardar_pose_mole() -> void:
	_pose_mole = []
	if not _mole.ativo:
		return
	# Os ossos do boneco mole vistos a partir do lugar onde ele vai levantar
	global_position = jogador.global_position
	rotation = Vector3(0, jogador.frente, 0)
	_zerar_modelo()
	_mole.aplicar(esqueleto, 1.0)
	for b in esqueleto.get_bone_count():
		_pose_mole.append([esqueleto.get_bone_pose_position(b), esqueleto.get_bone_pose_rotation(b)])


func _misturar_levantar(k: float) -> void:
	modelo.position *= k # senão as pernas entram no chão no começo
	for b in esqueleto.get_bone_count():
		esqueleto.set_bone_pose_position(b, (_pose_mole[b][0] as Vector3).lerp(esqueleto.get_bone_pose_position(b), k))
		esqueleto.set_bone_pose_rotation(b, (_pose_mole[b][1] as Quaternion).slerp(esqueleto.get_bone_pose_rotation(b), k))


## Centro do corpo, para câmera e efeitos
func centro() -> Vector3:
	return pos_visual + Vector3.UP * (0.35 if _mole.ativo else 0.8)


## Ponto mais alto da cabeça agora (para os testes)
func topo() -> float:
	var t := esqueleto.global_transform * esqueleto.get_bone_global_pose(_g["idx"]["head"])
	var cima := t.basis * (_g["base"]["head"] as Basis).transposed() * Vector3.UP
	return t.origin.y + cima.normalized().y * 0.28 * escala + 0.30 * escala - pos_visual.y
