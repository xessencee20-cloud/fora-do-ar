extends Node
## Fotos da Luz Vermelha em cada fase, com a câmera de jogo. tools/fotos_luz.sh [nível] [semente] [só estas fotos: 1,4]
var quais := ""


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos")
	var g := OS.get_cmdline_user_args()
	quais = g[2] if g.size() > 2 else ""
	var p := LuzVermelha.new()
	p.sozinho = false
	p.automatico = true
	p.semente = int(g[1]) if g.size() > 1 else 2
	add_child(p)
	Qualidade.aplicar((int(g[0]) if g.size() > 0 else 1) as Qualidade.Nivel, p, false)
	var F := RegraLuz.Fase
	var conta := {"pego": null, "salvo": null, "fim": false}
	p.regra.flagrado.connect(func(j, _m): conta["pego"] = j)
	p.regra.chegou.connect(func(j, _l): conta["salvo"] = j if conta["salvo"] == null else conta["salvo"])
	p.regra.acabou.connect(func(_c): conta["fim"] = true)
	if OS.has_environment("FILME"):
		await filme(p)
		return
	get_viewport().disable_3d = true # só desenha o que vai ser salvo
	await ate(p, func(): return p.regra.t_fase > 0.5)
	await foto(p, "1_abertura")
	await ate(p, func(): return p.regra.t_fase > 4.2)
	await foto(p, "2_largada")
	await ate(p, func(): return p.regra.fase == F.VAI and p.regra.silaba >= 4)
	await foto(p, "3_vai")
	await ate(p, func(): return p.regra.fase == F.ATENCAO and p.regra.t_fase > 0.30)
	await foto(p, "4_virou")
	await ate(p, func(): return p.regra.fase == F.PARA and p.regra.t_fase > 0.9)
	await foto(p, "5_parado")
	await ate(p, func(): return conta["pego"] != null or conta["fim"])
	if conta["pego"] != null:
		var j: Jogador = conta["pego"]
		p.comandar(p.jogadores.find(j))
		await ate(p, func(): return p.regra.fichas[j]["t_fora"] > 0.33)
		await foto(p, "6_chinelo")
		await ate(p, func(): return p.regra.fichas[j]["t_fora"] > 0.62)
		await foto(p, "7_acertou")
		await ate(p, func(): return p.regra.fichas[j]["t_fora"] > 1.0 and p.regra.fichas[j]["saiu"])
	await ate(p, func(): return conta["salvo"] != null or conta["fim"])
	if conta["salvo"] != null:
		p.comandar(p.jogadores.find(conta["salvo"]))
		for i in 90:
			await get_tree().physics_frame
		await foto(p, "8_salvo")
	await ate(p, func(): return conta["fim"])
	for i in 170:
		await get_tree().physics_frame
	await foto(p, "9_fim")
	get_tree().quit()


func filme(p: LuzVermelha) -> void:
	DirAccess.make_dir_recursive_absolute("res://fotos/luz_filme")
	get_viewport().scaling_3d_scale = float(OS.get_environment("RAPIDO")) if OS.has_environment("RAPIDO") else 1.0
	var de := float(OS.get_environment("DE"))
	var ate_ := float(OS.get_environment("ATE"))
	var n := 0
	var q := 0
	var t := 0.0 # desde a abertura
	while t < ate_:
		await get_tree().physics_frame
		q += 1
		t += 1.0 / 60.0
		var grava := t >= de and q % 3 == 0
		get_viewport().disable_3d = t < de - 0.1
		if grava:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("res://fotos/luz_filme/%04d.jpg" % n, 0.92)
			n += 1
	print("foto filme ", n)
	get_tree().quit()


func ate(_p: LuzVermelha, quando: Callable) -> void:
	for i in 12000:
		if quando.call():
			return
		await get_tree().physics_frame


func foto(p: LuzVermelha, nome: String) -> void:
	if quais != "" and not nome.left(1) in quais:
		return
	get_viewport().disable_3d = false
	for i in 5:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://fotos/luz_%s.png" % nome)
	print("foto %s fase %d t %.1f: %d desenhos, %.2f M triângulos, %d MB de vídeo" % [nome, p.regra.fase, p.regra.t, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])
	get_viewport().disable_3d = true
