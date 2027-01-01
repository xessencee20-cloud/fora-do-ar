extends Node
## Fotos do Estúdio 7. Uso: tools/fotos_estudio.sh [nível 0-2] [vista...]
var e: Estudio

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var arg := OS.get_cmdline_user_args()
	var nivel := int(arg[0]) if arg.size() > 0 else 1
	e = Estudio.new()
	e.sozinho = false
	add_child(e)
	Qualidade.aplicar(nivel as Qualidade.Nivel, e, false)
	e.painel.visible = false
	var cam := CameraJogo.new() # leva junto a luz dos bonecos
	add_child(cam)
	var vistas := {
		"entrada": [Vector3(0.6, 2.3, 13.0), Vector3(0, 2.2, -8), 62],
		"palco": [Vector3(-2.8, 1.7, -3.6), Vector3(0.3, 2.5, -14), 62],
		"sala": [Vector3(-4.2, 1.7, 1.2), Vector3(-8.9, 1.1, -4.2), 58],
		"bastidor": [Vector3(0.3, 2.1, 1.6), Vector3(8.2, 1.0, 5.5), 62],
		"camera": [Vector3(1.5, 1.7, -7.6), Vector3(-0.1, 2.15, -10.3), 42],
		"chao": [Vector3(-3.4, 2.6, 6.6), Vector3(1.2, 0.2, 0.2), 58],
		"caixa": [Vector3(0.4, 1.7, 3.4), Vector3(1.9, 0.25, 1.0), 40],
		"bonecos": [Vector3(0.2, 1.15, 2.4), Vector3(0, 0.85, 6.0), 40],
	}
	var quer: Array = Array(arg.slice(1)) if arg.size() > 1 else vistas.keys()
	for v in quer:
		if v == "caras": # o apresentador visto de onde se joga
			for c in (["vigia", "ri", "bravo", "para"] if OS.has_environment("POUCAS") else Apresentador.CARA.keys()):
				e.apresentador.avisar(c)
				cam.fov = 40
				cam.look_at_from_position(Vector3(0, 2.0, 1.5), Vector3(0, 3.2, -15))
				cam.current = true
				for i in 40:
					e.apresentador.atualizar(0.05, Vector3.ZERO)
				await q(3)
				await foto("cara_" + c)
			e.apresentador.avisar("")
			continue
		if v == "jogo" or v == "acao":
			await jogo(v)
			continue
		if v == "bonecos":
			turma()
		cam.fov = vistas[v][2]
		cam.look_at_from_position(vistas[v][0], vistas[v][1])
		cam.current = true
		await q(16)
		await foto("est_" + v)
	get_tree().quit()

func q(n: int) -> void:
	for i in n:
		var t := Time.get_ticks_msec()
		await get_tree().process_frame
		if OS.has_environment("TEMPO"):
			print("quadro ", i, " ", Time.get_ticks_msec() - t, " ms")

func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://fotos/%s.png" % nome)
	print("foto ", nome, "  ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " desenhos, ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " triângulos, ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), " MB")

func turma() -> void:
	var x := -2.55
	for p in Elenco.LISTA:
		var j: Jogador = null
		for k in e.jogadores:
			if k.id_personagem == p["id"]:
				j = k
		if j == null:
			j = e.nascer(p["id"], Vector3(x, 0.05, 6), PI)
		j.fonte = Callable()
		j.renascer(Vector3(x, 0.02, 6.0 + absf(x) * 0.12), PI - x * 0.05)
		x += 0.85

func jogo(v: String) -> void:
	var a := e.jogadores[0]
	var b := e.jogadores[1]
	var ca := Comando.new()
	a.fonte = func(_j): return ca
	b.fonte = Callable()
	e.painel.visible = true
	e.painel.ajuda = false
	a.renascer(Vector3(0.0, 0.02, 4.6), PI)
	b.renascer(Vector3(0.9, 0.02, 1.4), 0.3)
	a.t_protecao = 0
	b.t_protecao = 0
	e.camera.current = true
	e.camera.giro = 0.16
	e.camera.inclina = 0.20
	e.camera.seguir(a)
	ca.mover = Vector2(0.28, -1).normalized()
	ca.botoes = Comando.CORRER
	await q(12)
	if v == "acao":
		ca.botoes |= Comando.EMPURRAR
		await q(26)
	await foto("est_" + v)
