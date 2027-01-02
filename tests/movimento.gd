extends Node
## Filma sempre o mesmo trecho: correr, frear, pular, pousar, errar, acertar, cair e levantar.
## Uso: tools/movimento.sh novo|antigo quem vitima [estudio] [nível]   Quadros em fotos/mov_<modo>/
const ROTEIRO := [ # [segundo, mover, botões]
	[0.0, Vector2.ZERO, 0], [0.35, Vector2(0, -1), 1], [1.45, Vector2.ZERO, 0], [1.95, Vector2(0, 1), 1], [2.55, Vector2(0, 1), 1 | 2], [2.75, Vector2(0, 1), 1],
	[3.05, Vector2.ZERO, 0], [3.9, Vector2(0, 0), 8], [4.0, Vector2.ZERO, 0], [4.75, Vector2(0, -1), 1], [6.3, Vector2.ZERO, 0]]
var c := Comando.new()
var t := 0.0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(7)
	Visual.novo = a[0] != "antigo"
	var est := a.size() > 3 and a[3] == "estudio"
	var e: Arena = Estudio.new() if est else Arena.new()
	e.sozinho = false
	add_child(e)
	if est:
		Qualidade.aplicar((int(a[4]) if a.size() > 4 else 1) as Qualidade.Nivel, e, false)
	e.painel.visible = false
	if OS.has_environment("RAPIDO"): # prova de animação: metade da resolução
		get_viewport().scaling_3d_scale = float(OS.get_environment("RAPIDO"))
	var j := _pegar(e, a[1], Vector3(0.0, 0.05, 6.6))
	var v := _pegar(e, a[2], Vector3(0.35, 0.05, -0.2))
	v.frente = 0.0
	for k in e.jogadores:
		if k != j and k != v:
			k.set_physics_process(false) # fora da cena
			k.global_position = Vector3(8.5, -5.0, 11.5)
			k.pos_antes = k.global_position
	j.fonte = func(_j): return c
	v.fonte = Callable()
	j.t_protecao = 0.0
	v.t_protecao = 0.0
	var cam := e.camera
	cam.current = true
	cam.set_process(false)
	var pasta := "res://fotos/mov_" + a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var ini := float(OS.get_environment("DE")) if OS.has_environment("DE") else 0.0
	var fim := float(OS.get_environment("ATE")) if OS.has_environment("ATE") else 9.0
	var passo := int(OS.get_environment("PASSO")) if OS.has_environment("PASSO") else 2
	var n := 0
	var q := 0
	var foco := Vector3(0, 0.9, 5.0)
	while t < fim:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for r in ROTEIRO:
			if t >= r[0]:
				c.mover = r[1]
				c.botoes = (Comando.CORRER if r[2] & 1 else 0) | (Comando.PULAR if r[2] & 2 else 0) | (Comando.EMPURRAR if r[2] & 8 else 0)
		if t > 4.75 and t < 6.3 and j.global_position.distance_to(v.global_position) < 2.15:
			c.botoes |= Comando.EMPURRAR
		var alvo := j.global_position.lerp(v.global_position, 0.68 if v.estado != Jogador.Estado.LIVRE or t > 6.2 else 0.5) if OS.has_environment("FRENTE") else j.global_position * 0.75 + v.global_position * 0.25 if t > 4.6 else j.global_position
		foco = foco.lerp(Vector3(alvo.x, 0.85, alvo.z), 0.10)
		cam.fov = 40
		if OS.has_environment("FRENTE"):
			cam.fov = 46
			cam.look_at_from_position(foco + Vector3(4.3, 1.5, -1.2), foco)
		else:
			cam.look_at_from_position(foco + Vector3(3.6, 0.9, 1.6), foco)
		var grava := t >= ini and q % passo == 0
		RenderingServer.render_loop_enabled = grava or t > ini - 0.1
		if grava:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [pasta, n], 0.92)
			n += 1
		q += 1
	print("quadros ", n)
	get_tree().quit()


func _pegar(e: Arena, id: String, onde: Vector3) -> Jogador:
	var j: Jogador = null
	for k in e.jogadores:
		if k.id_personagem == id:
			j = k
	if j == null:
		j = e.nascer(id, onde, PI)
	j.renascer(onde, PI)
	return j
