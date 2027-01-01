extends Node
## Quanto custa na CPU desenhar cada boneco, com e sem acabamento. godot --headless --path . res://tests/Custo.tscn
func _ready() -> void:
	var ar := Arena.new()
	ar.sozinho = false
	add_child(ar)
	for p in ["windust", "juju", "nynxy", "remix", "fainho"]:
		ar.nascer(p, Vector3(randf() * 6.0 - 3.0, 0.05, randf() * 6.0 - 3.0), 0.0)
	for i in 30:
		await get_tree().physics_frame
	for volta in 3:
		for novo in [false, true]:
			Visual.novo = novo
			var t := Time.get_ticks_usec()
			for i in 400:
				for j in ar.jogadores:
					(j.get_meta("corpo") as Corpo)._process(1.0 / 60.0)
			print("%s: %.3f ms por quadro para os 7" % ["novo  " if novo else "antigo", (Time.get_ticks_usec() - t) / 400000.0])
	get_tree().quit()
