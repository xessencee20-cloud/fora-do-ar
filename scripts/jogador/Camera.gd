class_name CameraJogo
extends Camera3D
## Terceira pessoa: gira com mouse ou controle, não atravessa parede e treme de leve nas pancadas.

const DIST := 4.7
const ALTO := 1.35
const RAIO := 0.24

var alvo: Jogador
var giro := PI # olhando para a frente do boneco, pelas costas
var inclina := 0.30
var sensibilidade := 0.0026
var tremor_ligado := 1.0
var todos: Array[Jogador] = [] # quem ficar colado na lente some para não tapar a tela
var _dist := DIST
var _foco := Vector3.ZERO
var _trauma := 0.0
var _t := 0.0
var _empurra := Vector3.ZERO # velocidade do coice
var _desvio := Vector3.ZERO


func _ready() -> void:
	fov = 62.0
	near = 0.06
	far = 220.0
	process_priority = 10 # depois dos bonecos
	# Luz que só ilumina bonecos: eles destacam do cenário escuro sem clarear a cena
	for l in [[Vector3(-1.6, 1.4, 0.6), Color(1.0, 0.90, 0.78), 1.30], [Vector3(2.4, 1.0, -1.0), Color(0.62, 0.78, 1.0), 1.05]]:
		var o := OmniLight3D.new()
		o.light_cull_mask = 2
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 11.0
		o.omni_attenuation = 0.6
		o.light_specular = 0.15
		o.light_volumetric_fog_energy = 0.0
		add_child(o)


func seguir(j: Jogador) -> void:
	alvo = j
	_foco = j.global_position + Vector3.UP * ALTO


func girar(d: Vector2) -> void:
	giro = wrapf(giro - d.x, -PI, PI)
	inclina = clampf(inclina + d.y, -0.55, 1.25)


func tremer(forca: float, onde: Vector3) -> void:
	var longe := clampf(1.0 - global_position.distance_to(onde) / 18.0, 0.0, 1.0)
	_trauma = minf(_trauma + forca * longe * tremor_ligado, 0.85)


## Empurrãozinho da câmera na direção da pancada, que volta sozinho. Desliga junto com o tremor.
func coice(dir: Vector3, forca: float) -> void:
	_empurra += dir * forca * 0.9 * tremor_ligado


## Direção do teclado ou do direcional, vista pela câmera, em direção do mundo
func para_o_mundo(v: Vector2) -> Vector2:
	var f := Vector2(-sin(giro), -cos(giro))
	return (f * -v.y + Vector2(-f.y, f.x) * v.x).limit_length(1.0)


func _process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		return
	_t += delta
	_trauma = maxf(0.0, _trauma - delta * 1.9)
	var corpo: Corpo = alvo.get_meta("corpo")
	var quer := corpo.pos_visual + Vector3.UP * ALTO
	if quer.distance_to(_foco) > 6.0:
		_foco = quer
	# Na horizontal cola no boneco; na vertical é mais preguiçosa, para o pulo não sacudir a tela
	_foco.x = lerpf(_foco.x, quer.x, 1.0 - exp(-22.0 * delta))
	_foco.z = lerpf(_foco.z, quer.z, 1.0 - exp(-22.0 * delta))
	_foco.y = lerpf(_foco.y, quer.y, 1.0 - exp(-9.0 * delta))
	var atras := Vector3(sin(giro) * cos(inclina), sin(inclina), cos(giro) * cos(inclina))
	var livre := _espaco_livre(_foco, atras * DIST)
	# Entra depressa, sai devagar
	_dist = livre if livre < _dist else lerpf(_dist, livre, 1.0 - exp(-5.0 * delta))
	var v := Vector3(alvo.velocity.x, 0, alvo.velocity.z).length()
	fov = lerpf(fov, 62.0 + clampf((v - 3.5) * 1.8, 0.0, 6.0), 1.0 - exp(-5.0 * delta))
	var q := _trauma * _trauma
	var tr := Vector3(sin(_t * 61.0) + sin(_t * 37.0), sin(_t * 53.0 + 1.0) + sin(_t * 41.0), 0.0) * 0.5 * q
	_empurra += (-_desvio * 260.0 - _empurra * 22.0) * minf(delta, 0.03)
	_desvio = (_desvio + _empurra * minf(delta, 0.03)).limit_length(0.16)
	global_position = _foco + atras * _dist + _desvio
	look_at(_foco + Vector3.UP * 0.05)
	rotate_object_local(Vector3.RIGHT, tr.x * 0.035)
	rotate_object_local(Vector3.UP, tr.y * 0.035)
	rotate_object_local(Vector3.BACK, sin(_t * 47.0) * q * 0.025)
	# Muito perto da parede: o próprio boneco some para não tapar a tela
	corpo.esmaecer(clampf(1.0 - (_dist - 0.7) / 0.7, 0.0, 0.85))
	for j in todos:
		if j != alvo and is_instance_valid(j):
			var d := ((j.get_meta("corpo") as Corpo).pos_visual + Vector3.UP * 1.1).distance_to(global_position) if current else 9.0
			(j.get_meta("corpo") as Corpo).esmaecer(clampf((2.5 - d) / 0.9, 0.0, 0.88))


func _espaco_livre(de: Vector3, vetor: Vector3) -> float:
	var f := SphereShape3D.new()
	f.radius = RAIO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = f
	q.transform = Transform3D(Basis(), de)
	q.motion = vetor
	q.collision_mask = Jogador.CAMADA_MUNDO
	var r := get_world_3d().direct_space_state.cast_motion(q)
	return maxf(vetor.length() * r[0], 0.35)
