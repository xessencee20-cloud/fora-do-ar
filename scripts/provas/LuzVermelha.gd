class_name LuzVermelha
extends Estudio
## Primeira prova, em teste: Luz Vermelha no Estúdio 7, de 2 a 7 pessoas, com robôs nas vagas.
## As regras estão em RegraLuz.gd; aqui fica o que se vê e se ouve. R recomeça, P volta ao modo livre, TAB escolhe o boneco antes da largada.

# lugares no palco: os três primeiros na frente
const PODIO := [Vector3(0, 0, -8.75), Vector3(-1.35, 0, -9.25), Vector3(1.35, 0, -9.25), Vector3(-2.72, 0, -10.7), Vector3(-0.95, 0, -10.8), Vector3(0.85, 0, -10.8), Vector3(2.65, 0, -10.7)]

var regra := RegraLuz.new()
var placar: PainelProva
var participantes := 7
var semente := 0 # 0 = sorteia
var automatico := false # testes: todo mundo é robô
var _robos: Array[RoboLuz] = []
var _portais := [] # [material da linha, rótulo, material das luzes]
var _seta: MeshInstance3D
var _pronta := false
var _vista := "" # "": segue o boneco · "plateia": já chegou e assiste · "podio": resultado


func _ready() -> void:
	super()
	for p in Elenco.LISTA:
		if jogadores.size() >= participantes:
			break
		if not jogadores.any(func(j): return j.id_personagem == p["id"]):
			nascer(p["id"], Vector3(0, 0.05, 12), PI)
	regra.fase_mudou.connect(_fase_mudou)
	regra.flagrado.connect(_flagrado)
	regra.passou.connect(_passou)
	regra.chegou.connect(_chegou)
	regra.acabou.connect(_acabou)
	painel.ajuda = false
	painel.na_prova = true
	placar = PainelProva.new()
	placar.prova = self
	painel.get_parent().add_child(placar)
	_pronta = true
	recomecar()


func _cenario() -> void:
	super()
	_portal(RegraLuz.PALCO_Z, "PALCO", 0.0)
	_portal(RegraLuz.ENTRADA_Z, "ENTRADA", PI)
	# a largada e a linha do palco precisam de luz: é onde todo mundo se junta
	luz_spot(Vector3(0, 6.6, 7.2), Vector3(0, 0.3, 12.4), Color(1.0, 0.84, 0.64), 15.0, 12, 44, false, 0.35)
	luz_spot(Vector3(0, 6.2, -2.4), Vector3(0, 0.3, -6.4), Color(1.0, 0.84, 0.64), 9.0, 11, 42, false, 0.25)
	# seta que flutua sobre a linha para onde a pessoa vai
	_seta = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[Vector2(0, -0.55), Vector2(0.5, 0.05), Vector2(-0.5, 0.05)], [Vector2(-0.2, 0.05), Vector2(0.2, 0.05), Vector2(0.2, 0.6)], [Vector2(-0.2, 0.05), Vector2(0.2, 0.6), Vector2(-0.2, 0.6)]]:
		for v: Vector2 in tri:
			st.add_vertex(Vector3(v.x, v.y, 0))
	_seta.mesh = st.commit()
	var m := Materiais.aceso(Painel.AMARELO, 1.6)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_seta.material_override = m
	_seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_seta)


## Linha acesa no chão e dois postes baixos de estúdio. Não colide e não tapa o olho do apresentador.
func _portal(z: float, nome: String, giro: float) -> void:
	var m := Materiais.aceso(Painel.AMARELO, 1.0)
	var l := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(9.4, 0.012, 0.16)
	l.mesh = b
	l.material_override = m
	l.position = Vector3(0, 0.008, z)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	for s in [-1.0, 1.0]:
		solido(Vector3(0.12, 1.5, 0.12), Vector3(s * 4.75, 0.75, z), "metal_preto", Vector3.ZERO, false)
		solido(Vector3(0.34, 0.05, 0.34), Vector3(s * 4.75, 0.025, z), "metal_preto", Vector3.ZERO, false)
		var t := MeshInstance3D.new()
		var bt := BoxMesh.new()
		bt.size = Vector3(0.05, 1.3, 0.13)
		t.mesh = bt
		t.material_override = m
		t.position = Vector3(s * 4.75, 0.78, z)
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
	_portais.append([m, nome])


func recomecar() -> void:
	var s := semente if semente != 0 else randi() % 100000 + 1
	apresentador.avisar("")
	_robos.clear()
	for i in jogadores.size():
		var j := jogadores[i]
		for m in ["fora", "palco"]:
			if j.has_meta(m):
				j.remove_meta(m)
		(j.get_meta("corpo") as Corpo).gesto = ""
		var x := (i - (jogadores.size() - 1) * 0.5) * 1.15
		var p := Vector3(x, 0.05, RegraLuz.ENTRADA_Z + 1.2)
		j.set_meta("inicio", [p, PI])
		j.renascer(p, PI)
		_robos.append(RoboLuz.new(regra, s + i * 31))
	for o in _objetos: # caixas e bola voltam ao lugar
		(o[0] as Objeto).linear_velocity = Vector3.ZERO
		(o[0] as Objeto).angular_velocity = Vector3.ZERO
		(o[0] as Objeto).global_transform = Transform3D(Basis(), o[1])
	regra.comecar(jogadores, s)
	comandar(no_comando)
	_vista = ""
	camera.set_process(true)
	camera.seguir(jogadores[no_comando])
	painel.visible = true
	camera.giro = 0.0
	camera.inclina = 0.20
	placar.limpar()


func comandar(i: int) -> void:
	super(i)
	if not _pronta:
		return
	for k in jogadores.size():
		var base: Callable = controles.comando if k == i and not automatico else _robos[k].comando
		jogadores[k].fonte = func(j: Jogador) -> Comando: return regra.filtrar(j, base.call(j))


func _physics_process(delta: float) -> void:
	super(delta)
	if _pronta:
		regra.passo(delta) # antes dos jogadores: o pai é calculado primeiro


func _unhandled_key_input(e: InputEvent) -> void:
	if not sozinho or not e.is_pressed() or e.is_echo():
		return
	match (e as InputEventKey).physical_keycode:
		KEY_R:
			recomecar()
		KEY_P:
			get_tree().change_scene_to_file("res://scenes/Estudio.tscn")
		KEY_TAB:
			if regra.fase in [RegraLuz.Fase.PREPARO, RegraLuz.Fase.FIM]:
				comandar((no_comando + 1) % jogadores.size())
		_:
			super(e)


# --- o que se vê ---

func _fase_mudou(f: RegraLuz.Fase) -> void:
	match f:
		RegraLuz.Fase.PREPARO:
			apresentador.avisar("deixa")
		RegraLuz.Fase.VAI:
			apresentador.avisar("deixa")
			Sons.avisar("sinal_vai")
		RegraLuz.Fase.ATENCAO:
			apresentador.avisar("atencao")
			Sons.avisar("sinal_atencao")
		RegraLuz.Fase.PARA:
			apresentador.avisar("para")
			Sons.avisar("sinal_para")
		RegraLuz.Fase.FIM:
			apresentador.avisar("")


func _flagrado(j: Jogador, motivo: String, de: Vector3) -> void:
	Sons.avisar("flagrado", 0.9)
	efeitos.sumir(de + Vector3.UP * 0.8, Elenco.achar(j.id_personagem)["cor"])
	var c: Corpo = j.get_meta("corpo")
	c.rosto.sentir("ops", 1.6)
	placar.flagrou(j, motivo)


func _passou(j: Jogador, perna: int) -> void:
	if j == jogadores[no_comando]:
		Sons.avisar("chegada", 0.5)
	(j.get_meta("corpo") as Corpo).rosto.sentir("alegre", 1.0)
	placar.passou(j, perna)


func _chegou(j: Jogador, lugar: int) -> void:
	Sons.avisar("chegada")
	placar.chegou(j, lugar)
	efeitos.sumir(j.global_position + Vector3.UP * 0.9, Elenco.achar(j.id_personagem)["cor"])
	# sobe no palco para comemorar e libera a linha
	var ja := 0
	for k in regra.ordem:
		if k != j and k.has_meta("palco"):
			ja += 1
	j.set_meta("palco", true)
	j.renascer((PODIO[ja % PODIO.size()] as Vector3) + Vector3.UP * (PALCO + 0.05), 0.0)
	var c: Corpo = j.get_meta("corpo")
	c.gesto = ["victory", "cheering", "danca", "clapping"][mini(lugar - 1, 3)]
	c.rosto.sentir("alegre", 99.0)


func _acabou(classificacao: Array) -> void:
	Sons.avisar("chegada")
	placar.fim(classificacao)
	for c in classificacao:
		if c["lugar"] == 0:
			((c["jogador"] as Jogador).get_meta("corpo") as Corpo).gesto = "defeated"
			((c["jogador"] as Jogador).get_meta("corpo") as Corpo).rosto.sentir("medo", 2.0)


func _process(delta: float) -> void:
	super(delta)
	if not _pronta:
		return
	var eu := jogadores[no_comando]
	painel.travado = regra.fase != RegraLuz.Fase.VAI
	var ao_palco := regra.indo_ao_palco(eu)
	var t := Time.get_ticks_msec() * 0.001
	for i in 2:
		var alvo: bool = (i == 0) == ao_palco and regra.fichas[eu]["lugar"] == 0
		(_portais[i][0] as StandardMaterial3D).emission_energy_multiplier = (2.2 + sin(t * 6.0) * 0.8) if alvo else 0.15
	_seta.visible = regra.fichas[eu]["lugar"] == 0 and regra.fase != RegraLuz.Fase.FIM
	_seta.position = Vector3(0, 2.5 + sin(t * 4.0) * 0.12, RegraLuz.PALCO_Z if ao_palco else RegraLuz.ENTRADA_Z)
	_filmar(eu, delta)
	# no vermelho, a câmera do palco varre a sala com o facho
	if regra.fase == RegraLuz.Fase.PARA:
		_cam_pivo.rotation.y = 0.35 + sin(regra.t_fase * 3.2) * 0.75
		_cam_pivo.rotation.x = 0.10
		_cam_luz.light_energy = lerpf(_cam_luz.light_energy, 26.0, 1.0 - exp(-20.0 * delta))
	else:
		_cam_luz.light_energy = lerpf(_cam_luz.light_energy, 3.0, 1.0 - exp(-8.0 * delta))


## Quem já chegou assiste do alto; no resultado, a câmera mostra o palco com o primeiro lugar na frente.
func _filmar(eu: Jogador, delta: float) -> void:
	var quer := "podio" if regra.fase == RegraLuz.Fase.FIM else "plateia" if regra.fichas[eu]["lugar"] > 0 else ""
	if quer == "":
		return
	var de := Vector3(0.2, 2.15, -2.9) if quer == "podio" else Vector3(0, 5.6, 13.6)
	var para := Vector3(1.75, 1.35, -9.4) if quer == "podio" else Vector3(0, 0.4, 1.0)
	if _vista != quer:
		_vista = quer
		camera.set_process(false)
		painel.visible = false
		(eu.get_meta("corpo") as Corpo).malha.transparency = 0.0
		camera.fov = 52.0 if quer == "podio" else 66.0
		camera.global_position = de + (Vector3(0, 0.5, 1.2) if quer == "podio" else Vector3(0, 0.8, 0.4))
	camera.global_position = camera.global_position.lerp(de, 1.0 - exp(-2.0 * delta))
	camera.look_at(para)
