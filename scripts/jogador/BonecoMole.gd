class_name BonecoMole
extends Node3D
## Boneco mole: corpos físicos ligados por juntas que levam os ossos junto.
## É só desenho. Onde o boneco está quem diz é Jogador.gd; aqui o quadril é puxado para lá.
## Na cadeira, cadeira e pernas formam uma peça só, que tomba e volta junto com ele.

const CAMADA := 16

var ativo := false
var _corpo: Corpo
var _g := {}
var _partes := [] # {osso, filho, raio, pai, massa, corpo, encaixe, antes, agora}
var _principal: RigidBody3D


func preparar(corpo: Corpo, g: Dictionary) -> void:
	_corpo = corpo
	_g = g
	top_level = true


func _lista() -> Array:
	# osso que a peça leva, osso onde ela termina, raio, peça mãe, massa, quanto a junta abre
	if _corpo.cadeira:
		return [
			["hips", "", 0.30, "", 6.0, 0.0],
			["spine2", "neck", 0.13, "hips", 1.5, 22.0],
			["head", "", 0.27, "spine2", 1.0, 28.0],
			["leftarm", "leftforearm", 0.05, "spine2", 0.3, 75.0],
			["leftforearm", "lefthand", 0.055, "leftarm", 0.3, 60.0],
			["rightarm", "rightforearm", 0.05, "spine2", 0.3, 75.0],
			["rightforearm", "righthand", 0.055, "rightarm", 0.3, 60.0],
		]
	return [
		["hips", "spine1", 0.14, "", 3.0, 0.0],
		["spine2", "neck", 0.14, "hips", 2.0, 32.0],
		["head", "", 0.29, "spine2", 1.2, 30.0],
		["leftarm", "leftforearm", 0.05, "spine2", 0.35, 80.0],
		["leftforearm", "lefthand", 0.055, "leftarm", 0.35, 65.0],
		["rightarm", "rightforearm", 0.05, "spine2", 0.35, 80.0],
		["rightforearm", "righthand", 0.055, "rightarm", 0.35, 65.0],
		["leftupleg", "leftleg", 0.07, "hips", 0.6, 55.0],
		["leftleg", "leftfoot", 0.08, "leftupleg", 0.6, 45.0],
		["rightupleg", "rightleg", 0.07, "hips", 0.6, 55.0],
		["rightleg", "rightfoot", 0.08, "rightupleg", 0.6, 45.0],
	]


func _osso(o: String) -> Transform3D:
	var e := _corpo.esqueleto
	return e.global_transform * e.get_bone_global_pose(_g["idx"][o])


func comecar(vel: Vector3, golpe: Vector3) -> void:
	parar()
	global_transform = Transform3D.IDENTITY # as peças são criadas em coordenadas do mundo
	ativo = true
	var por_osso := {}
	var esc := _corpo.escala
	var cima := _corpo.modelo.global_basis.y.normalized()
	for l in _lista():
		var t := _osso(l[0])
		var ini := t.origin
		var fim: Vector3 = _osso(l[1]).origin if l[1] != "" else ini
		var raio: float = float(l[2]) * esc
		var rb := RigidBody3D.new()
		rb.collision_layer = CAMADA
		rb.collision_mask = Jogador.CAMADA_MUNDO
		rb.mass = l[4]
		rb.angular_damp = 1.6
		rb.linear_damp = 0.15
		rb.gravity_scale = Jogador.GRAVIDADE / 9.8
		rb.can_sleep = false
		var mf := PhysicsMaterial.new()
		mf.friction = 0.7
		mf.bounce = 0.15
		rb.physics_material_override = mf
		var cs := CollisionShape3D.new()
		var eixo := cima
		if l[0] == "head":
			var s := SphereShape3D.new()
			s.radius = raio
			cs.shape = s
			fim = ini + cima * 0.28 * esc
			rb.position = fim
		elif l[0] == "hips" and _corpo.cadeira:
			var c := BoxShape3D.new()
			c.size = Vector3(0.58, 0.62, 0.62) * esc
			cs.shape = c
			rb.position = _corpo.modelo.global_position + cima * 0.33 * esc
			rb.basis = _corpo.modelo.global_basis.orthonormalized()
		else:
			var c := CapsuleShape3D.new()
			eixo = (fim - ini).normalized() if fim.distance_to(ini) > 0.01 else cima
			c.radius = raio
			c.height = maxf(fim.distance_to(ini) + raio * 1.4, raio * 2.02)
			cs.shape = c
			rb.position = (ini + fim) * 0.5
			rb.basis = Basis(Gestos._arco(Vector3.UP, eixo))
		rb.add_child(cs)
		add_child(rb)
		rb.linear_velocity = vel
		por_osso[l[0]] = rb
		_partes.append({"osso": l[0], "corpo": rb, "encaixe": rb.global_transform.affine_inverse() * t, "antes": rb.global_transform, "agora": rb.global_transform})
		if l[3] != "":
			var jt := ConeTwistJoint3D.new()
			# o eixo X da junta aponta para onde a peça vai
			jt.basis = Basis(Gestos._arco(Vector3.RIGHT, (rb.position - ini).normalized() if rb.position.distance_to(ini) > 0.01 else cima))
			jt.position = ini
			add_child(jt)
			jt.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(l[5]))
			jt.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(25.0))
			jt.node_a = jt.get_path_to(por_osso[l[3]])
			jt.node_b = jt.get_path_to(rb)
	_principal = por_osso["hips"]
	# A pancada pega no alto: o corpo roda na direção em que foi jogado
	var giro := Vector3.UP.cross(golpe if golpe.length() > 0.1 else vel.normalized())
	var rod := giro * clampf(vel.length() * 0.8, 2.0, 7.5)
	_principal.angular_velocity = rod
	if por_osso.has("spine2"):
		(por_osso["spine2"] as RigidBody3D).angular_velocity = rod


func seguir(j: Jogador, _delta: float) -> void:
	if not ativo:
		return
	var alvo := j.global_position + Vector3.UP * (0.34 if _corpo.cadeira else 0.26)
	if _corpo.cadeira:
		alvo.y += 0.16 * (1.0 - absf(_principal.global_basis.y.y)) # de lado, a quina precisa de espaço
	var falta := alvo - _principal.global_position
	if falta.length() > 2.0:
		for p in _partes:
			(p["corpo"] as RigidBody3D).global_position += falta
	var quer := j.velocity + falta * 14.0
	_principal.linear_velocity = _principal.linear_velocity.lerp(quer, 0.55)
	if _corpo.cadeira and j.t_estado > 0.22:
		# A cadeira gira no ar e se endireita sozinha: sempre termina sobre as rodas
		var cima := _principal.global_basis.y
		var eixo := cima.cross(Vector3.UP)
		if eixo.length() < 0.05 and cima.y < 0.0:
			eixo = _principal.global_basis.x
		var w := eixo.normalized() * cima.angle_to(Vector3.UP) * 9.0 if eixo.length() > 0.001 else Vector3.ZERO
		for p in _partes:
			if p["osso"] in ["hips", "spine2", "head"]:
				var rb: RigidBody3D = p["corpo"]
				rb.angular_velocity = rb.angular_velocity.lerp(w, 0.35)
				if rb != _principal:
					rb.linear_velocity = rb.linear_velocity.lerp(_principal.linear_velocity + w.cross(rb.global_position - _principal.global_position), 0.35)
	for p in _partes:
		p["antes"] = p["agora"]
		p["agora"] = (p["corpo"] as RigidBody3D).global_transform


func aplicar(e: Skeleton3D, fr: float) -> void:
	var inv := e.global_transform.affine_inverse()
	var novo := {}
	for p in _partes:
		novo[_g["idx"][p["osso"]]] = inv * (p["antes"] as Transform3D).interpolate_with(p["agora"], fr) * (p["encaixe"] as Transform3D)
	# Do quadril para as pontas; osso sem peça própria acompanha o pai em repouso
	var total := {}
	for o in Gestos.OSSOS:
		var b: int = _g["idx"][o]
		var pai := e.get_bone_parent(b)
		var base: Transform3D = total[pai] if pai >= 0 else Transform3D.IDENTITY
		var rep := e.get_bone_rest(b)
		total[b] = novo[b] if novo.has(b) else base * rep
		var local := base.affine_inverse() * (total[b] as Transform3D)
		e.set_bone_pose_position(b, local.origin)
		e.set_bone_pose_rotation(b, local.basis.get_rotation_quaternion())
		e.set_bone_pose_scale(b, Vector3.ONE)
		total[b] = Transform3D((total[b] as Transform3D).basis.orthonormalized(), (total[b] as Transform3D).origin)


func parar() -> void:
	ativo = false
	for c in get_children():
		c.queue_free()
	_partes.clear()
	_principal = null
