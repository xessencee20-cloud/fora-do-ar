class_name Rosto
extends RefCounted
## Material do boneco, piscada e boca. Os recortes vêm de assets/bonecos/<nome>_rosto.json.

static var _shader: Shader
var mat: ShaderMaterial
var falando := false
var _t := randf_range(0.5, 4.0)
var _roda := 0.0


static func criar(id: String) -> Rosto:
	if _shader == null:
		_shader = load("res://shaders/boneco.gdshader")
	var r := Rosto.new()
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("cor", Textura.ler("res://assets/bonecos/%s_cor.webp" % id))
	m.set_shader_parameter("relevo", Textura.ler("res://assets/bonecos/%s_relevo.png" % id))
	m.set_shader_parameter("orm", Textura.ler("res://assets/bonecos/%s_orm.webp" % id))
	var d: Dictionary = (load("res://assets/bonecos/%s_rosto.json" % id) as JSON).data
	for k in ["olhos", "boca"]:
		var v: Array = d[k]
		m.set_shader_parameter(k, Vector4(v[0], v[1], v[2], v[3]))
		m.set_shader_parameter(k + "_d", Vector2(v[4], v[5]))
	r.mat = m
	return r


func atualizar(delta: float, andou: float) -> void:
	_t -= delta
	if _t < -0.13:
		_t = 0.22 if randf() < 0.15 else randf_range(2.2, 5.2)
	mat.set_shader_parameter("pisca", 1.0 if _t < 0.0 else 0.0)
	var s := Time.get_ticks_msec() * 0.001
	mat.set_shader_parameter("fala", 1.0 if falando and sin(s * 17.0) + 0.7 * sin(s * 29.0 + 1.3) > 0.1 else 0.0)
	_roda = fmod(_roda + andou / 0.13, TAU)
	mat.set_shader_parameter("rolar", _roda)
