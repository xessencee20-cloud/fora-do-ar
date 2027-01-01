class_name Controles
extends Node
## Teclado, mouse e controle viram Comando.

var camera: CameraJogo

const TECLAS := {
	"frente": [KEY_W, KEY_UP], "tras": [KEY_S, KEY_DOWN], "esquerda": [KEY_A, KEY_LEFT], "direita": [KEY_D, KEY_RIGHT],
	"correr": [KEY_SHIFT], "pular": [KEY_SPACE], "agachar": [KEY_CTRL, KEY_C], "empurrar": [KEY_E], "agarrar": [KEY_Q],
}
const MOUSE := {"empurrar": MOUSE_BUTTON_LEFT, "agarrar": MOUSE_BUTTON_RIGHT}
const CONTROLE := {"pular": JOY_BUTTON_A, "agachar": JOY_BUTTON_B, "empurrar": JOY_BUTTON_X, "agarrar": JOY_BUTTON_Y}
const EIXOS := {"frente": [JOY_AXIS_LEFT_Y, -1.0], "tras": [JOY_AXIS_LEFT_Y, 1.0], "esquerda": [JOY_AXIS_LEFT_X, -1.0], "direita": [JOY_AXIS_LEFT_X, 1.0], "empurrar": [JOY_AXIS_TRIGGER_RIGHT, 1.0], "agarrar": [JOY_AXIS_TRIGGER_LEFT, 1.0]}


func _ready() -> void:
	for a in TECLAS:
		if InputMap.has_action(a):
			continue
		InputMap.add_action(a, 0.25)
		for k in TECLAS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if MOUSE.has(a):
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE[a]
			InputMap.action_add_event(a, e)
		if CONTROLE.has(a):
			var e := InputEventJoypadButton.new()
			e.button_index = CONTROLE[a]
			InputMap.action_add_event(a, e)
		if EIXOS.has(a):
			var e := InputEventJoypadMotion.new()
			e.axis = EIXOS[a][0]
			e.axis_value = EIXOS[a][1]
			InputMap.action_add_event(a, e)


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera.girar((e as InputEventMouseMotion).relative * camera.sensibilidade)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if v.length() > 0.18:
		camera.girar(v * v.length() * delta * 3.2)


func comando(_j: Jogador) -> Comando:
	var c := Comando.new()
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and Input.get_connected_joypads().is_empty():
		return c # jogo pausado: o clique que captura o mouse não pode virar empurrão
	var v := Input.get_vector("esquerda", "direita", "frente", "tras", 0.2)
	c.mover = camera.para_o_mundo(v)
	# No controle, direcional até o fim já é correr
	var analogico := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)).length()
	if Input.is_action_pressed("correr") or analogico > 0.9:
		c.botoes |= Comando.CORRER
	if Input.is_action_pressed("pular"):
		c.botoes |= Comando.PULAR
	if Input.is_action_pressed("agachar"):
		c.botoes |= Comando.AGACHAR
	if Input.is_action_pressed("empurrar"):
		c.botoes |= Comando.EMPURRAR
	if Input.is_action_pressed("agarrar"):
		c.botoes |= Comando.AGARRAR
	return c
