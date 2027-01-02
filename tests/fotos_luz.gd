extends Node
## Fotos da Luz Vermelha em cada fase, com a câmera de jogo. tools/fotos_luz.sh [nível] [semente]
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var g := OS.get_cmdline_user_args()
	var p := LuzVermelha.new()
	p.sozinho = false
	p.automatico = true
	p.semente = int(g[1]) if g.size() > 1 else 2
	add_child(p)
	Qualidade.aplicar((int(g[0]) if g.size() > 0 else 1) as Qualidade.Nivel, p, false)
	var F := RegraLuz.Fase
	var conta := {"flagra": false, "fim": false}
	p.regra.flagrado.connect(func(j, _m, _d): conta["flagra"] = j)
	p.regra.acabou.connect(func(_c): conta["fim"] = true)
	if OS.has_environment("FILME"):
		await filme(p)
		return
	get_viewport().disable_3d = true # só desenha o que vai ser salvo
	await ate(p, func(): return p.regra.t_fase > 1.0)
	await foto(p, "1_preparo")
	await ate(p, func(): return p.regra.fase == F.VAI and p.regra.t > 5.0 and p.regra.t_fase > 1.0)
	await foto(p, "2_vai")
	await ate(p, func(): return p.regra.fase == F.ATENCAO and p.regra.t_fase > 0.45)
	await foto(p, "3_atencao")
	await ate(p, func(): return p.regra.fase == F.PARA and p.regra.t_fase > 0.5)
	await foto(p, "4_para")
	await ate(p, func(): return conta["flagra"] is Jogador or conta["fim"])
	if conta["flagra"] is Jogador:
		p.comandar(p.jogadores.find(conta["flagra"]))
		p.placar.flagrou(conta["flagra"], "andou")
		await foto(p, "5_flagrado")
	await ate(p, func(): return conta["fim"])
	for i in 120:
		await get_tree().physics_frame
	await foto(p, "6_fim")
	get_tree().quit()


func filme(p: LuzVermelha) -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos/luz_filme")
	get_viewport().scaling_3d_scale = float(OS.get_environment("RAPIDO")) if OS.has_environment("RAPIDO") else 1.0
	var de := float(OS.get_environment("DE"))
	var ate_ := float(OS.get_environment("ATE"))
	var n := 0
	var q := 0
	while p.regra.t < ate_ and p.regra.fase != RegraLuz.Fase.FIM:
		await get_tree().physics_frame
		q += 1
		var eu := p.jogadores[p.no_comando]
		p.camera.giro = lerp_angle(p.camera.giro, 0.0 if p.regra.indo_ao_palco(eu) else PI, 0.06)
		p.camera.inclina = 0.30
		var grava := p.regra.t >= de and q % 3 == 0
		get_viewport().disable_3d = p.regra.t < de - 0.1
		if grava:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://fotos/luz_filme/%04d.jpg" % n, 0.92)
			n += 1
	print("foto filme ", n)
	get_tree().quit()


func ate(p: LuzVermelha, quando: Callable) -> void:
	for i in 12000:
		await get_tree().physics_frame
		# a câmera acompanha o rumo de quem corre
		var eu := p.jogadores[p.no_comando]
		p.camera.giro = lerp_angle(p.camera.giro, 0.0 if p.regra.indo_ao_palco(eu) else PI, 0.06)
		if quando.call():
			return


func foto(p: LuzVermelha, nome: String) -> void:
	get_viewport().disable_3d = false
	for i in 7:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://fotos/luz_%s.png" % nome)
	print("foto ", nome, " fase ", p.regra.fase, " t ", p.regra.t)
	get_viewport().disable_3d = true
