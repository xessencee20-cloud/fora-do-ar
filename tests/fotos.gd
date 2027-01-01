extends Node
## Tira fotos do jogo rodando, com os bonecos obedecendo a comandos. Uso: tools/fotos.sh

var arena: Arena
var a: Jogador
var b: Jogador
var ca := Comando.new()
var cb := Comando.new()
var livre: Camera3D


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	arena = Arena.new()
	arena.sozinho = false
	add_child(arena)
	arena.painel.ajuda = false
	a = arena.jogadores[0]
	b = arena.jogadores[1]
	livre = Camera3D.new()
	livre.fov = 40
	add_child(livre)
	await q(5)
	var so := OS.get_cmdline_user_args()
	for f in ["f_jogo", "f_correr", "f_empurrao", "f_essency_empurra", "f_pulo", "f_carrega", "f_agacha", "f_levanta", "f_camera", "f_elenco"]:
		if so.is_empty() or f.trim_prefix("f_") in so:
			arena.painel.visible = false
			livre.current = true
			await call(f)
	get_tree().quit()


func q(n: int) -> void:
	for i in n:
		await get_tree().physics_frame
		await get_tree().process_frame


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://fotos/%s.png" % nome)
	print("foto ", nome)


func pronto(x: Vector3, fx: float, y: Vector3, fy: float) -> void:
	ca = Comando.new()
	cb = Comando.new()
	a.fonte = func(_j): return ca
	b.fonte = func(_j): return cb
	a.renascer(x, fx)
	b.renascer(y, fy)
	a.t_protecao = 0
	b.t_protecao = 0
	await q(45)


func ver(de: Vector3, para: Vector3) -> void:
	livre.global_position = de
	livre.look_at(para)


func f_jogo() -> void:
	await pronto(Vector3(-0.3, 0.02, 3.5), PI, Vector3(1.6, 0.02, 0.5), 0.4)
	arena.camera.current = true
	arena.camera.giro = 0.35
	arena.camera.inclina = 0.28
	arena.camera.seguir(a)
	arena.painel.visible = true
	arena.painel.ajuda = true
	ca.mover = Vector2(-0.3, -1).normalized()
	ca.botoes = Comando.CORRER
	await q(22)
	await foto("01_jogo")
	arena.painel.ajuda = false


func f_correr() -> void:
	await pronto(Vector3(-5, 0.02, 2), PI * 0.5, Vector3(-5, 0.02, 0.5), PI * 0.5)
	for c in [ca, cb]:
		c.mover = Vector2(1, 0)
		c.botoes = Comando.CORRER
	await q(46)
	for i in 3:
		var m := a.global_position.lerp(b.global_position, 0.5)
		ver(m + Vector3(2.6, 1.3, 4.6), m + Vector3(0.2, 0.75, 0))
		await q(4)
		await foto("02_correr_%d" % i)


func _seq(quem: Jogador, cq: Comando, nome: String) -> void:
	cq.botoes = Comando.EMPURRAR
	for i in 54:
		await q(1)
		if i == 2:
			cq.botoes = 0
			cq.mover = Vector2.ZERO
		if i in [6, 9, 12, 20, 30]:
			ver(Vector3(0.9, 1.2, 7.0), Vector3(0.9, 0.85, 1.5))
			await foto("%s_%02d" % [nome, i])


func f_empurrao() -> void:
	await pronto(Vector3(0, 0.02, 1.5), PI * 0.5, Vector3(1.0, 0.02, 1.5), -PI * 0.5)
	await _seq(a, ca, "03_buiu_empurra")


func f_essency_empurra() -> void:
	await pronto(Vector3(1.0, 0.02, 1.5), -PI * 0.5, Vector3(-4, 0.02, 1.5), PI * 0.5)
	cb.mover = Vector2(1, 0)
	cb.botoes = Comando.CORRER
	while b.global_position.x < -0.75:
		await q(1)
	await _seq(b, cb, "04_essency_empurra")


func f_pulo() -> void:
	await pronto(Vector3(0, 0.02, 1.5), 0.5, Vector3(1.5, 0.02, 1.5), 0.3)
	ca.botoes = Comando.PULAR
	cb.botoes = Comando.PULAR
	for i in 60:
		await q(1)
		if i in [6, 16, 30, 44]:
			ver(Vector3(0.9, 1.3, 7.6), Vector3(0.75, 1.3, 1.5))
			await foto("05_pulo_%02d" % i)


func f_carrega() -> void:
	for par in [[a, b, "06_buiu_ergue"], [b, a, "07_essency_ergue"]]:
		await pronto(Vector3(0, 0.02, 1.5), 0.0, Vector3(0, 0.02, 1.5), 0.0)
		var c1: Comando = ca if par[0] == a else cb
		(par[0] as Jogador).renascer(Vector3(0, 0.02, 0.8), 0.0)
		(par[1] as Jogador).renascer(Vector3(0, 0.02, 1.8), 0.0)
		a.t_protecao = 0
		b.t_protecao = 0
		await q(20)
		a.t_protecao = 0
		b.t_protecao = 0
		c1.botoes = Comando.AGARRAR
		await q(6)
		ver(Vector3(3.2, 1.9, 6.4), Vector3(0, 1.35, 0.9))
		await foto(par[2] + "_a")
		await q(16)
		c1.botoes = 0
		await foto(par[2] + "_b")
		c1.botoes = Comando.EMPURRAR
		await q(18)
		ver(Vector3(-6.5, 2.0, 5.5), Vector3(0, 1.3, 2.6))
		await foto(par[2] + "_c")
		await q(120)


func f_agacha() -> void:
	await pronto(Vector3(0, 0.02, 1.5), 0.5, Vector3(1.4, 0.02, 1.5), 0.3)
	ca.botoes = Comando.AGACHAR
	cb.botoes = Comando.AGACHAR
	await q(25)
	ver(Vector3(0.9, 1.1, 6.4), Vector3(0.7, 0.6, 1.5))
	await foto("08_agachado")


func f_levanta() -> void:
	for par in [[a, "09_mole_buiu"], [b, "09_mole_essency"]]:
		await pronto(Vector3(-6, 0.02, 3), 0.3, Vector3(-3, 0.02, -8), 0.3)
		var j: Jogador = par[0]
		j.renascer(Vector3(-4, 0.02, 1.5), PI * 0.5)
		(b if j == a else a).renascer(Vector3(-10, 0.02, 11), 0)
		await q(20)
		j.t_protecao = 0
		j.receber_golpe(Vector3(1, 0, 0.15).normalized(), 9.5, null, true)
		for i in 130:
			await q(1)
			if i in [12, 26, 48] or (j.estado == Jogador.Estado.LEVANTANDO and int(j.t_estado * 60.0) in [10, 20]):
				var m: Vector3 = j.global_position
				ver(m + Vector3(0.4, 1.3, 5.2), m + Vector3(0, 0.6, 0))
				await foto("%s_%03d" % [par[1], i])


func f_camera() -> void:
	await pronto(Vector3(9.6, 0.02, 8.3), -2.4, Vector3(6, 0.02, 4), 0.8)
	arena.camera.current = true
	arena.camera.seguir(a)
	arena.camera.giro = 0.7
	arena.painel.visible = true
	await q(40)
	await foto("10_camera_no_canto")


func f_elenco() -> void:
	await pronto(Vector3(-1.1, 0.02, 2.0), 0, Vector3(1.1, 0.02, 2.0), 0)
	var x := -3.3
	var todos: Array[Jogador] = []
	for p in Elenco.LISTA:
		var j: Jogador = a if p["id"] == "buiu" else (b if p["id"] == "essency" else arena.nascer(p["id"], Vector3(x, 0.05, 2), 0))
		j.renascer(Vector3(x, 0.02, 0.5), 0.0)
		j.t_protecao = 0
		todos.append(j)
		x += 1.1
	await q(60)
	ver(Vector3(0, 1.5, 9.2), Vector3(0, 0.95, 0.5))
	await foto("11_turma")
	for j in todos:
		j.dir_golpe = Vector3(0, 0, 1)
		j.receber_golpe(Vector3(randf_range(-0.4, 0.4), 0, 1).normalized(), 7.5 + randf() * 2.0, null, true)
	await q(17)
	ver(Vector3(0, 1.7, 11.0), Vector3(0, 0.95, 2.0))
	await foto("12_turma_voando")
