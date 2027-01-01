extends Node
## Medidor: 7 bonecos brigando no Estúdio 7, 3 voltas por nível. Serve para rodar no PC com placa de vídeo.
## godot --path . res://tests/Desempenho.tscn [-- segundos]   Sem placa (servidor) vale só a parte de conta (CPU do jogo).
func _ready() -> void:
	var seg := float(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 10.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("placa: ", RenderingServer.get_video_adapter_name(), " | ", OS.get_processor_name(), " | ", get_window().size)
	var e := Estudio.new()
	e.sozinho = false
	add_child(e)
	var x := -3.0
	var robos := []
	for p in Elenco.LISTA:
		var j: Jogador = null
		for k in e.jogadores:
			if k.id_personagem == p["id"]:
				j = k
		if j == null:
			j = e.nascer(p["id"], Vector3(x, 0.05, 3), 0.0)
		j.renascer(Vector3(x, 0.05, 3.0 + absf(x) * 0.4), PI)
		x += 1.0
	for i in e.jogadores.size():
		var r := Robo.new()
		r.modo = Robo.Modo.BRIGA
		r.centro = Vector3(0, 0, 3)
		r.inimigo = e.jogadores[(i + 1) % e.jogadores.size()]
		e.jogadores[i].fonte = r.comando
		robos.append(r)
	e.camera.giro = 0.1
	e.camera.seguir(e.jogadores[0])
	for novo in [false, true]:
		Visual.novo = novo
		for n in 3:
			Qualidade.aplicar(n as Qualidade.Nivel, e, false)
			for i in 60:
				await get_tree().process_frame
			for volta in 3:
				var ms := PackedFloat32Array()
				var ant := Time.get_ticks_usec()
				var fim := ant + int(seg * 1e6)
				var logica := 0.0
				while ant < fim:
					await get_tree().process_frame
					var t := Time.get_ticks_usec()
					ms.append((t - ant) / 1000.0)
					ant = t
					logica += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
				var o := Array(ms)
				o.sort()
				var soma := 0.0
				var lentos := 0
				for v in o:
					soma += v
					lentos += 1 if v > 16.67 else 0
				print("%s %-5s volta %d: média %.1f qps, mediana %.2f ms, p95 %.2f ms, acima de 16,67 ms %.1f%%, conta do jogo %.2f ms, %d desenhos, %.2f M triângulos" % ["novo  " if novo else "antigo", Qualidade.NOMES[n], volta + 1, o.size() * 1000.0 / soma, o[o.size() / 2], o[int(o.size() * 0.95)], 100.0 * lentos / o.size(), logica / o.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
	get_tree().quit()
