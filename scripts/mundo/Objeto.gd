class_name Objeto
extends RigidBody3D
## Coisa do cenário que dá para empurrar, carregar e jogar nos outros.

signal bateu(forca: float, ponto: Vector3)

const DERRUBA := 5.5

var dono: Jogador = null
var _ultimo: Jogador = null
var _t_solto := 9.0
var _vel_antes := Vector3.ZERO


func _init() -> void:
	collision_layer = Jogador.CAMADA_OBJETO
	collision_mask = Jogador.CAMADA_MUNDO | Jogador.CAMADA_JOGADOR | Jogador.CAMADA_OBJETO
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	gravity_scale = Jogador.GRAVIDADE / 9.8
	body_entered.connect(_encostou)


func _physics_process(delta: float) -> void:
	_t_solto += delta
	_vel_antes = linear_velocity


func ser_pego(quem: Jogador) -> void:
	dono = quem
	_ultimo = quem
	freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0


func acompanhar(angulo: float) -> void:
	global_position.y += 0.38
	global_basis = Basis(Vector3.UP, angulo)


func ser_solto(vel: Vector3, girando: bool) -> void:
	dono = null
	_t_solto = 0.0
	collision_layer = Jogador.CAMADA_OBJETO
	collision_mask = Jogador.CAMADA_MUNDO | Jogador.CAMADA_JOGADOR | Jogador.CAMADA_OBJETO
	freeze = false
	linear_velocity = vel
	angular_velocity = Vector3(vel.z, 0, -vel.x) * 0.7 if girando else Vector3.ZERO


func _encostou(n: Node) -> void:
	var v := _vel_antes.length()
	if v < 1.5:
		return
	bateu.emit(clampf(v / 11.0, 0.1, 1.0), global_position)
	if n is Jogador and v > DERRUBA and not (n == _ultimo and _t_solto < 0.4):
		var d := Vector3(_vel_antes.x, 0, _vel_antes.z).normalized()
		(n as Jogador).receber_golpe(d, minf(v * 0.85, 9.5), _ultimo, true)
