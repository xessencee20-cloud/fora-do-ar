extends Node
## Grava o som que sai do jogo e mede pico e volume por segundo. godot --headless --audio-driver Dummy --path . res://tests/Volume.tscn -- cena segundos saida.raw
## Roda em tempo real. O pico vem antes do limitador do sistema: acima de 0 dB é estouro.
func _ready() -> void:
	var g := OS.get_cmdline_user_args()
	var cap := AudioEffectCapture.new()
	cap.buffer_length = 2.0
	AudioServer.add_bus_effect(0, cap)
	var p: Node = (load(g[0]) as PackedScene).instantiate()
	if "sozinho" in p:
		p.sozinho = false
	if "automatico" in p:
		p.automatico = true
		p.semente = 2
	add_child(p)
	if not "automatico" in p:
		for i in p.jogadores.size():
			var r := Robo.new()
			r.modo = Robo.Modo.BRIGA
			r.inimigo = p.jogadores[(i + 1) % p.jogadores.size()]
			p.jogadores[i].fonte = r.comando
	var f := FileAccess.open(g[2], FileAccess.WRITE)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < float(g[1]) * 1000.0:
		await get_tree().process_frame
		var n := cap.get_frames_available()
		if n > 0:
			f.store_buffer(cap.get_buffer(n).to_byte_array())
	f.close()
	print("taxa ", AudioServer.get_mix_rate(), " perdidos ", cap.get_discarded_frames())
	get_tree().quit()
