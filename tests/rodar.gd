extends Node
## Testes da etapa 2. Uso: godot --headless --path . --fixed-fps 60 res://tests/Rodar.tscn
## Cada medida é tirada duas vezes, com o Buiu e com o Essency, e as duas têm que bater.

var ok := 0
var falhou := 0
var arena: Arena
var a: Jogador
var b: Jogador
var ca := Comando.new()
var cb := Comando.new()


func _ready() -> void:
	for t in ["t_comando", "t_movimento", "t_rampa", "t_tunel", "t_empurrao", "t_parede", "t_agarrar", "t_escapar", "t_objeto", "t_cair", "t_mole", "t_camera", "t_elenco", "t_robos", "t_pares", "t_acabamento", "t_molas", "t_cabelo", "t_apresentador", "t_estudio", "t_luz_regras", "t_luz_partidas"]:
		if await call(t) != true:
			falhou += 1
			print("FALHOU ", t, ": não chegou ao fim")
	print("Resultado: %d certos, %d errados" % [ok, falhou])
	get_tree().quit(1 if falhou > 0 else 0)


func certo(c: bool, nome: String) -> void:
	if c:
		ok += 1
	else:
		falhou += 1
	print("  %s %s" % ["ok   " if c else "ERRO ", nome])


func passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func nova(id_a := "buiu", id_b := "essency") -> void:
	if arena != null:
		arena.queue_free()
		await get_tree().process_frame
	arena = Arena.new()
	arena.sozinho = false
	add_child(arena)
	await get_tree().process_frame
	a = null
	b = null
	for j in arena.jogadores:
		if j.id_personagem == id_a:
			a = j
		if j.id_personagem == id_b:
			b = j
	if a == null or not is_instance_valid(a) or a.get_parent() != arena:
		a = arena.nascer(id_a, Vector3.ZERO, 0.0)
	if b == null or not is_instance_valid(b) or b.get_parent() != arena:
		b = arena.nascer(id_b, Vector3.ZERO, 0.0)
	for j in arena.jogadores:
		if j != a and j != b:
			j.renascer(Vector3(11, 0.05, -11), 0.0) # fora do caminho
	ca = Comando.new()
	cb = Comando.new()
	a.fonte = func(_j): return ca
	b.fonte = func(_j): return cb
	por(a, Vector3(-3, 0.02, 9), 0)
	por(b, Vector3(3, 0.02, -9), 0)
	await passos(10)


func por(j: Jogador, p: Vector3, olhar: float) -> void:
	j.renascer(p, olhar)
	j.t_protecao = 0.0


func perto(x: float, y: float, folga: float) -> bool:
	return absf(x - y) <= folga


func t_comando() -> bool:
	print("comando pela rede")
	var c := Comando.new()
	c.mover = Vector2(0.5, -0.8)
	c.botoes = Comando.CORRER | Comando.EMPURRAR
	var d := Comando.desempacotar(c.empacotar())
	certo(d.mover.distance_to(c.mover) < 0.01 and d.botoes == c.botoes, "ida e volta em 3 bytes")
	certo(Comando.desempacotar(PackedByteArray([1, 2])).mover == Vector2.ZERO, "pacote torto vira parado")
	certo(Comando.desempacotar(PackedByteArray([127, 127, 255])).mover.length() <= 1.001, "ninguém corre mais que o limite")
	return true


func t_movimento() -> bool:
	print("correr e pular")
	var r := {}
	for quem in ["buiu", "essency"]:
		await nova(quem, "essency" if quem == "buiu" else "buiu")
		por(a, Vector3(-11, 0.02, 1.5), 0)
		await passos(5)
		ca.mover = Vector2(1, 0)
		await passos(60)
		var anda := a.velocity.length()
		ca.botoes = Comando.CORRER
		var x0 := a.global_position.x
		await passos(90)
		var corre := a.velocity.length()
		var dist := a.global_position.x - x0
		ca = Comando.new()
		await passos(40)
		var y0 := a.global_position.y
		ca.botoes = Comando.PULAR
		var alto := 0.0
		for i in 60:
			await get_tree().physics_frame
			alto = maxf(alto, a.global_position.y - y0)
		ca.botoes = 0
		await passos(10)
		ca.botoes = Comando.PULAR
		var baixo := 0.0
		for i in 50:
			await get_tree().physics_frame
			if i == 3:
				ca.botoes = 0
			baixo = maxf(baixo, a.global_position.y - y0)
		r[quem] = [anda, corre, dist, alto, baixo]
		print("   %s: anda %.2f m/s, corre %.2f m/s, %.2f m em 1,5 s, pulo %.2f m, pulinho %.2f m" % [quem, anda, corre, dist, alto, baixo])
	for i in 5:
		certo(perto(r["buiu"][i], r["essency"][i], 0.03), "igual para os dois: " + ["andar", "correr", "distância", "pulo", "pulinho"][i])
	certo(perto(r["buiu"][1], Jogador.VEL_CORRER, 0.05), "chega na velocidade de corrida")
	certo(r["buiu"][3] > 1.1 and r["buiu"][4] < r["buiu"][3] * 0.6, "segurar o botão pula mais alto")
	return true


func t_rampa() -> bool:
	print("rampa")
	var tempos := []
	for quem in ["buiu", "essency"]:
		await nova(quem, "essency" if quem == "buiu" else "buiu")
		por(a, Vector3(-8.5, 0.02, 2.0), PI)
		ca.mover = Vector2(0, -1)
		ca.botoes = Comando.CORRER
		var n := 0
		while n < 240 and a.global_position.z > -8.0:
			await get_tree().physics_frame
			n += 1
		tempos.append(n)
		certo(a.global_position.y > 1.4, quem + " sobe a rampa em %.2f s" % (n / 60.0))
	certo(absi(tempos[0] - tempos[1]) <= 1, "mesmo tempo para os dois")
	return true


func t_tunel() -> bool:
	print("túnel baixo")
	for quem in ["buiu", "essency"]:
		await nova(quem, "essency" if quem == "buiu" else "buiu")
		por(a, Vector3(-7.5, 0.02, 3.0), 0)
		ca.mover = Vector2(0, 1)
		await passos(150)
		certo(a.global_position.z < 4.3, quem + " em pé não passa")
		por(a, Vector3(-7.5, 0.02, 3.0), 0)
		ca.botoes = Comando.AGACHAR
		await passos(130)
		ca.botoes = 0
		await passos(10)
		certo(a.agachado, quem + " não levanta debaixo do teto")
		var topo := (a.get_meta("corpo") as Corpo).topo()
		certo(topo < 1.30, quem + " agachado cabe no vão também no desenho (%.2f m)" % topo)
		await passos(200)
		certo(a.global_position.z > 9.0 and not a.agachado, quem + " agachado atravessa e levanta do outro lado")
	return true


func _empurra(quem: String, outro: String, correndo: bool, agachado: bool) -> Array:
	await nova(quem, outro)
	por(a, Vector3(-9 if correndo else -1.0, 0.02, 1.5), PI * 0.5)
	por(b, Vector3(0, 0.02, 1.5), -PI * 0.5)
	if agachado:
		cb.botoes = Comando.AGACHAR
	await passos(12)
	if correndo:
		ca.mover = Vector2(1, 0)
		ca.botoes = Comando.CORRER
		while a.global_position.x < -1.55:
			await get_tree().physics_frame
	ca.botoes |= Comando.EMPURRAR
	await get_tree().physics_frame
	ca = Comando.new()
	var estados := {}
	for i in 200:
		await get_tree().physics_frame
		estados[b.estado] = true
	return [b.global_position.x, estados.has(Jogador.Estado.DESEQUILIBRADO), estados.has(Jogador.Estado.MOLE), b.estado == Jogador.Estado.LIVRE]


func t_empurrao() -> bool:
	print("empurrão")
	var p1: Array = await _empurra("buiu", "essency", false, false)
	var p2: Array = await _empurra("essency", "buiu", false, false)
	var c1: Array = await _empurra("buiu", "essency", true, false)
	var c2: Array = await _empurra("essency", "buiu", true, false)
	var g: Array = await _empurra("buiu", "essency", false, true)
	print("   parado: Buiu joga Essency a %.2f m, Essency joga Buiu a %.2f m" % [p1[0], p2[0]])
	print("   correndo: %.2f m e %.2f m; em quem está agachado: %.2f m" % [c1[0], c2[0], g[0]])
	certo(p1[0] > 1.3 and p1[1] and not p1[2], "parado desequilibra sem derrubar")
	certo(c1[2] and c2[2] and c1[0] > p1[0] + 0.7, "correndo derruba e joga mais longe")
	certo(perto(p1[0], p2[0], 0.05) and perto(c1[0], c2[0], 0.15), "mesma força para os dois")
	certo(g[0] < p1[0] * 0.5 and not g[2], "agachar segura o tranco")
	certo(p1[3] and c1[3] and c2[3], "todo mundo volta a jogar")
	# recarga
	await nova()
	por(a, Vector3(0, 0.02, 0), 0)
	var golpes := [0]
	a.evento.connect(func(n, _d): if n == "empurrao_golpe": golpes[0] += 1)
	for i in 120:
		ca.botoes = Comando.EMPURRAR if i % 4 < 2 else 0
		await get_tree().physics_frame
	certo(golpes[0] in [2, 3], "apertar sem parar não vence a recarga (%d golpes em 2 s)" % golpes[0])
	return true


func t_parede() -> bool:
	print("parede")
	await nova()
	por(a, Vector3(7.5, 0.02, 8.85), 0)
	por(b, Vector3(7.5, 0.02, 10.15), 0)
	await passos(10)
	var z := b.global_position.z
	ca.botoes = Comando.EMPURRAR
	await passos(40)
	certo(perto(b.global_position.z, z, 0.05) and b.estado == Jogador.Estado.LIVRE, "empurrão não atravessa parede")
	ca.botoes = 0
	await passos(40)
	ca.botoes = Comando.AGARRAR
	await passos(30)
	certo(a.carga == null, "mão não atravessa parede")
	return true


func t_agarrar() -> bool:
	print("agarrar e arremessar")
	var longe := []
	for quem in ["buiu", "essency"]:
		await nova(quem, "essency" if quem == "buiu" else "buiu")
		por(a, Vector3(-5, 0.02, 1.5), PI * 0.5)
		por(b, Vector3(-4.0, 0.02, 1.5), 0)
		await passos(8)
		ca.botoes = Comando.AGARRAR
		await passos(12)
		ca.botoes = 0
		certo(a.carga == b and b.estado == Jogador.Estado.CARREGADO, quem + " ergue o outro")
		ca.mover = Vector2(1, 0)
		ca.botoes = Comando.CORRER
		await passos(20)
		certo(a.velocity.length() < Jogador.VEL_CARREGANDO + 0.1, "carregando anda mais devagar")
		ca.botoes = 0
		ca.mover = Vector2.ZERO
		await passos(15)
		var x0 := a.global_position.x
		ca.botoes = Comando.EMPURRAR
		await passos(2)
		certo(a.carga == null and b.estado == Jogador.Estado.MOLE, "arremessa e o outro vira boneco mole")
		await passos(220)
		longe.append(b.global_position.x - x0)
		certo(b.estado == Jogador.Estado.LIVRE and b.collision_layer == 2, "e levanta inteiro")
	print("   distância: %.2f m e %.2f m" % longe)
	certo(perto(longe[0], longe[1], 0.1), "mesma distância para os dois")
	return true


func t_escapar() -> bool:
	print("se soltar")
	var t := []
	for aperta in [false, true]:
		await nova()
		por(a, Vector3(0, 0.02, 1.5), PI * 0.5)
		por(b, Vector3(1.0, 0.02, 1.5), 0)
		await passos(8)
		ca.botoes = Comando.AGARRAR
		await passos(12)
		ca.botoes = 0
		var n := 0
		while b.estado == Jogador.Estado.CARREGADO and n < 400:
			cb.botoes = Comando.PULAR if aperta and n % 10 < 5 else 0
			await get_tree().physics_frame
			n += 1
		t.append(n / 60.0)
		certo(a.carga == null and b.estado != Jogador.Estado.CARREGADO, "se solta em %.2f s%s" % [n / 60.0, " apertando pular" if aperta else " sem fazer nada"])
	certo(t[1] < t[0] * 0.6, "apertar ajuda de verdade")
	return true


func t_objeto() -> bool:
	print("caixa")
	await nova()
	var o := arena.caixa(Vector3(1.0, 0.4, 0))
	por(a, Vector3(0, 0.02, 0), PI * 0.5)
	por(b, Vector3(4.2, 0.02, 0), 0)
	await passos(20)
	ca.botoes = Comando.AGARRAR
	await passos(12)
	ca.botoes = 0
	certo(a.carga == o, "pega a caixa")
	await passos(10)
	ca.botoes = Comando.EMPURRAR
	var caiu := false
	for i in 90:
		await get_tree().physics_frame
		caiu = caiu or b.estado == Jogador.Estado.MOLE
	certo(caiu, "caixa arremessada derruba quem está na frente")
	return true


func t_cair() -> bool:
	print("cair do cenário")
	await nova()
	por(b, Vector3(12.2, 0.02, 2), 0)
	por(a, Vector3(11.2, 0.02, 2), PI * 0.5)
	await passos(5)
	ca.botoes = Comando.EMPURRAR
	await passos(3)
	ca.botoes = 0
	var fundo := 0.0
	for i in 240:
		await get_tree().physics_frame
		fundo = minf(fundo, b.global_position.y)
	certo(fundo < Arena.QUEDA, "empurrado para fora")
	certo(b.estado == Jogador.Estado.LIVRE and b.global_position.y > -0.1, "volta para o começo")
	return true


func t_mole() -> bool:
	print("boneco mole")
	for quem in ["buiu", "essency"]:
		await nova(quem, "essency" if quem == "buiu" else "buiu")
		por(a, Vector3(0, 0.02, 0), 0)
		await passos(5)
		a.receber_golpe(Vector3.RIGHT, 9.5, null, true)
		var corpo: Corpo = a.get_meta("corpo")
		var pior := 0.0
		var em_pe := 0.0
		var n := 0
		while a.estado == Jogador.Estado.MOLE and n < 300:
			await get_tree().physics_frame
			n += 1
			if corpo._mole.ativo and n > 20:
				em_pe = corpo._mole._principal.global_basis.y.y
				pior = maxf(pior, corpo._mole._principal.global_position.distance_to(a.global_position + Vector3.UP * 0.3))
		certo(n / 60.0 < Jogador.MOLE_MAX + 0.5, "%s fica mole por %.2f s" % [quem, n / 60.0])
		if quem == "essency":
			certo(em_pe > 0.9, "a cadeira termina sobre as rodas")
		certo(pior < 0.6, "desenho acompanha a posição real (desvio máximo %.2f m)" % pior)
		await passos(50)
		certo(a.estado == Jogador.Estado.LIVRE and not corpo._mole.ativo, "levanta")
	return true


func t_camera() -> bool:
	print("câmera")
	await nova()
	por(a, Vector3(9.9, 0.02, 8.6), 0)
	var cam := arena.camera
	cam.seguir(a)
	var dentro := 0
	for i in 180:
		cam.girar(Vector2(TAU / 180.0, 0.0))
		await get_tree().process_frame
		await get_tree().physics_frame
		var q := PhysicsPointQueryParameters3D.new()
		q.position = cam.global_position
		q.collision_mask = 1
		if not arena.get_world_3d().direct_space_state.intersect_point(q, 1).is_empty():
			dentro += 1
	certo(dentro == 0, "volta inteira no canto sem entrar na parede")
	return true


func t_elenco() -> bool:
	print("os 7 personagens")
	await nova()
	for p in Elenco.LISTA:
		var j := a if p["id"] == "buiu" else (b if p["id"] == "essency" else arena.nascer(p["id"], Vector3(0, 0.05, 0), 0))
		await passos(20)
		var topo := (j.get_meta("corpo") as Corpo).topo()
		certo(topo > 1.35 and topo < 1.75, "%s monta em pé (%.2f m)" % [p["nome"], topo])
	return true


func t_robos() -> bool:
	print("dois robôs brigando por 60 s")
	await nova()
	var r1 := Robo.new()
	var r2 := Robo.new()
	seed(3)
	r1.modo = Robo.Modo.BRIGA
	r2.modo = Robo.Modo.BRIGA
	r1.inimigo = b
	r2.inimigo = a
	a.fonte = r1.comando
	b.fonte = r2.comando
	por(a, Vector3(-3, 0.02, 1), 0)
	por(b, Vector3(3, 0.02, 1), 0)
	var conta := {}
	for j in [a, b]:
		j.evento.connect(func(n, _d): conta[n] = int(conta.get(n, 0)) + 1)
	var ruim := 0
	for i in 3600:
		await get_tree().physics_frame
		for j in [a, b]:
			if not j.global_position.is_finite() or j.global_position.y < -40.0:
				ruim += 1
			if (j.estado == Jogador.Estado.CARREGADO) != (j.carregador != null):
				ruim += 1
	print("   ", conta)
	certo(ruim == 0, "nenhum estado impossível")
	certo(int(conta.get("empurrao_acerta", 0)) > 5 and int(conta.get("levanta", 0)) > 1, "a briga acontece")
	return true


## Os 42 pares: cada um empurra cada um. Mesmo alcance, mesma força, mesma volta ao jogo.
func t_pares() -> bool:
	print("os 42 pares")
	var ids := Elenco.LISTA.map(func(p): return p["id"])
	var ref := []
	var diferentes := 0
	var n := 0
	for x in ids:
		for y in ids:
			if x == y:
				continue
			var r: Array = await _empurra_par(x, y)
			n += 1
			if ref.is_empty():
				ref = r
			for i in r.size():
				# 1 passo de folga no tempo: quem entrou antes na cena é calculado antes, seja quem for
				if absf(float(r[i]) - float(ref[i])) > (1.01 if i == 1 else 0.001):
					diferentes += 1
					print("   diferente: ", x, " em ", y, " ", r, " esperado ", ref)
					break
	certo(n == 42 and diferentes == 0, "42 pares iguais: joga a %.2f m, volta a mandar em %d passos" % [ref[0], ref[1]])
	return true


func _empurra_par(x: String, y: String) -> Array:
	await nova(x, y)
	por(a, Vector3(0, 0.02, 0), 0.0)
	por(b, Vector3(0, 0.02, 1.15), PI)
	await passos(8)
	var z0 := b.global_position
	ca.botoes = Comando.EMPURRAR
	await passos(1)
	ca.botoes = 0
	var volta := 0
	var levou := false
	for i in 150:
		await get_tree().physics_frame
		if b.estado != Jogador.Estado.LIVRE:
			levou = true
		elif levou and volta == 0:
			volta = i
	return [b.global_position.distance_to(z0), volta, a.global_position.length()]


## Mesma partida com o acabamento ligado e desligado: posição e estado iguais em todos os passos
func t_acabamento() -> bool:
	print("acabamento não muda a partida")
	var trilhas := []
	for novo in [true, false]:
		Visual.novo = novo
		seed(11)
		await nova("buiu", "essency")
		por(a, Vector3(0, 0.02, 5), PI)
		por(b, Vector3(0.2, 0.02, 0), 0.0)
		a.t_protecao = 0.0
		b.t_protecao = 0.0
		var tr := PackedVector3Array()
		for i in 420:
			ca.mover = Vector2(0, -1) if i < 80 or i > 300 else Vector2(0.3, 0.6) if i > 200 else Vector2.ZERO
			ca.botoes = Comando.CORRER | (Comando.EMPURRAR if i == 52 or i == 330 else 0) | (Comando.PULAR if i > 210 and i < 220 else 0) | (Comando.AGARRAR if i == 260 else 0)
			cb.mover = Vector2(0.4, 0.2) if i > 150 else Vector2.ZERO
			cb.botoes = Comando.PULAR if i > 240 and i < 250 else 0
			await get_tree().physics_frame
			tr.append(a.global_position)
			tr.append(b.global_position)
			tr.append(Vector3(a.estado, b.estado, b.velocity.length()))
		trilhas.append(tr)
	Visual.novo = true
	ca.mover = Vector2.ZERO
	cb.mover = Vector2.ZERO
	cb.botoes = 0
	var pior := 0.0
	for i in trilhas[0].size():
		pior = maxf(pior, (trilhas[0][i] as Vector3).distance_to(trilhas[1][i]))
	certo(pior < 0.0001, "7 s de partida iguais com e sem acabamento (maior diferença %.5f)" % pior)
	return true


## A mola dá o mesmo balanço em 30, 60 e 120 quadros por segundo e assenta sozinha
func t_molas() -> bool:
	print("molas")
	var fim := []
	for qps in [30, 60, 120]:
		var m := Mola.new(3.0, 0.25)
		m.bater(4.0)
		for i in int(qps * 0.4):
			m.passo(0.0, 1.0 / qps)
		fim.append(m.x)
	certo(absf(fim[0] - fim[2]) < 0.0005 and absf(fim[1] - fim[2]) < 0.0005, "mesmo valor em 30, 60 e 120 quadros")
	var c := {}
	for qps in [30, 60, 120]:
		var h := Cabelo.criar("nynxy", Rosto.criar("nynxy").mat)
		var maior := 0.0
		for i in int(qps * 1.2): # corre 0,6 s e freia
			var t: float = float(i) / qps
			var x: float = minf(t, 0.6) * 5.8
			h.atualizar(1.0 / qps, Transform3D(Basis(), Vector3(0, 0, x)), Transform3D())
			maior = maxf(maior, h.deslocamento[6].length())
		c[qps] = [maior, h.deslocamento[6].length()]
		h.free()
	certo(absf(c[30][0] - c[120][0]) < 0.06 and absf(c[60][0] - c[120][0]) < 0.03, "cabelo: amplitude parecida nas três taxas (%.3f, %.3f, %.3f m)" % [c[30][0], c[60][0], c[120][0]])
	return true


func t_cabelo() -> bool:
	print("cabelo dos 7")
	for p in Elenco.LISTA:
		var h := Cabelo.criar(p["id"], Rosto.criar(p["id"]).mat)
		if h == null:
			certo(false, p["id"] + " sem cabelo")
			continue
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var pos := Vector3.ZERO
		var maior := 0.0
		var ruim := false
		for i in 900: # sacode de todo jeito, inclusive de ponta-cabeça
			pos += Vector3(r.randf_range(-0.12, 0.12), r.randf_range(-0.12, 0.12), r.randf_range(-0.12, 0.12))
			h.atualizar(1.0 / 60.0, Transform3D(Basis.from_euler(Vector3(r.randf() * 3.0, r.randf() * 3.0, 0)), pos), Transform3D())
			for o in h.deslocamento:
				ruim = ruim or not o.is_finite()
				maior = maxf(maior, o.length())
		var preso: bool = maior <= float(h.p["limite"]) + 0.34 and not ruim
		for i in 300:
			h.atualizar(1.0 / 60.0, Transform3D(Basis(), pos), Transform3D())
		var parado := 0.0
		for o in h.deslocamento:
			parado = maxf(parado, o.length())
		h.atualizar(1.0 / 60.0, Transform3D(Basis(), pos + Vector3(20, 0, 0)), Transform3D()) # teletransporte
		var salto := 0.0
		for o in h.deslocamento:
			salto = maxf(salto, o.length())
		certo(preso and parado < 0.002 and salto < 0.002, "%s: não foge (%.2f m), descansa e não estica no teletransporte" % [p["nome"], maior])
		h.free()
	return true


## O apresentador reage, volta a vigiar, e o aviso da prova corta qualquer reação
func t_apresentador() -> bool:
	print("apresentador")
	var ap := Apresentador.new()
	ap.atualizar(0.1, Vector3.ZERO)
	certo(ap.cara == "vigia", "vigia")
	ap.reagir("ri", Vector3.ZERO, 1.0)
	ap.reagir("espia", Vector3.ZERO, 1.0)
	certo(ap.cara == "ri", "reação fraca não corta a forte")
	ap.avisar("atencao")
	certo(ap.cara == "atencao", "aviso corta a risada na hora")
	ap.reagir("susto", Vector3.ZERO, 1.0)
	ap.atualizar(0.1, Vector3.ZERO)
	certo(ap.cara == "atencao", "nada passa por cima do aviso")
	ap.avisar("")
	ap.atualizar(0.1, Vector3.ZERO)
	certo(ap.cara == "vigia", "volta a vigiar")
	for i in 400:
		ap.atualizar(0.1, Vector3.ZERO)
	certo(ap.cara == "dorme", "dorme quando nada acontece")
	ap.free()
	return true


func t_estudio() -> bool:
	print("estúdio")
	arena.queue_free()
	await get_tree().process_frame
	arena = Estudio.new()
	arena.sozinho = false
	add_child(arena)
	a = arena.jogadores[0]
	b = arena.jogadores[1]
	var tempos := []
	for j in [a, b]:
		var c := Comando.new()
		for k in arena.jogadores:
			k.fonte = Callable()
		por(j, Vector3(0, 0.05, -3.0), PI)
		por(b if j == a else a, Vector3(7, 0.05, 10), PI)
		await passos(20)
		j.fonte = func(_j): return c
		c.mover = Vector2(0, -1)
		c.botoes = Comando.CORRER
		var n := 0
		while n < 300 and j.global_position.z > -8.8:
			await get_tree().physics_frame
			n += 1
		tempos.append(n)
		certo(j.global_position.y > Estudio.PALCO - 0.1, "%s sobe a rampa do palco em %.2f s" % [j.id_personagem, n / 60.0])
	certo(absi(tempos[0] - tempos[1]) <= 1, "mesmo tempo para os dois")
	var r1 := Robo.new()
	var r2 := Robo.new()
	r1.modo = Robo.Modo.BRIGA
	r2.modo = Robo.Modo.BRIGA
	r1.inimigo = b
	r2.inimigo = a
	a.fonte = r1.comando
	b.fonte = r2.comando
	por(a, Vector3(-3, 0.05, 4), 0)
	por(b, Vector3(3, 0.05, 4), 0)
	var fora := 0
	for i in 3600:
		await get_tree().physics_frame
		for j in [a, b]:
			var p: Vector3 = j.global_position
			if absf(p.x) > Estudio.LARG or p.z < Estudio.FUNDO or p.z > Estudio.ENTRADA or p.y < -0.5 or p.y > 8.0:
				fora += 1
	certo(fora == 0, "60 s de briga sem ninguém atravessar parede ou chão")
	return true


# --- Luz Vermelha: uma travessia só, mexeu está fora ---

var rl: RegraLuz
var pegos := []
var chegadas := []
var saidas := []


func luz_nova() -> void:
	await nova()
	rl = RegraLuz.new()
	pegos = []
	chegadas = []
	saidas = []
	rl.flagrado.connect(func(j, m): pegos.append([j, m]))
	rl.chegou.connect(func(j, l): chegadas.append([j, l]))
	rl.saiu.connect(func(j, _d): saidas.append(j))
	a.fonte = func(_j): return rl.filtrar(a, ca)
	b.fonte = func(_j): return rl.filtrar(b, cb)
	por(a, Vector3(0, 0.02, 11), PI)
	por(b, Vector3(2.0, 0.02, 11), PI)
	rl.comecar([a, b] as Array[Jogador], 5)


func luz(n: int) -> void:
	for i in n:
		await get_tree().physics_frame # antes dos jogadores, como na prova
		rl.passo(1.0 / 60.0)


func fase(f: RegraLuz.Fase, dura := 2.0) -> void:
	rl._entrar(f, dura)


func t_luz_regras() -> bool:
	print("Luz Vermelha: regras")
	var F := RegraLuz.Fase
	# empurrão no fim do VAI, a vítima escorrega no vermelho
	await luz_nova()
	por(a, Vector3(0, 0.02, 4), PI)
	por(b, Vector3(0, 0.02, 2.9), PI)
	fase(F.VAI)
	await luz(3)
	ca.botoes = Comando.EMPURRAR
	await luz(1)
	fase(F.ATENCAO, 0.02)
	ca.botoes = 0
	await luz(8)
	var antes := b.global_position.z
	fase(F.PARA)
	await luz(100)
	certo(b.global_position.z < antes - 1.0 and pegos.is_empty(), "01 vítima jogada no vermelho continua na prova")
	# empurrão na virada não sai nem fica guardado
	await luz_nova()
	fase(F.ATENCAO, 0.5)
	ca.botoes = Comando.EMPURRAR
	await luz(20)
	var saiu := a.t_empurrao >= 0.0
	fase(F.VAI)
	await luz(20)
	saiu = saiu or a.t_empurrao >= 0.0
	ca.botoes = 0
	await luz(2)
	ca.botoes = Comando.EMPURRAR
	await luz(2)
	certo(not saiu and a.t_empurrao >= 0.0, "02 empurrão na virada é barrado, não fica na fila, e volta ao soltar e apertar")
	# soltou na virada e ainda escorrega
	await luz_nova()
	fase(F.VAI)
	ca.mover = Vector2(0, -1)
	ca.botoes = Comando.CORRER
	await luz(40)
	ca.mover = Vector2.ZERO
	fase(F.PARA)
	await luz(60)
	certo(pegos.is_empty(), "03 escorregar sem comando não elimina")
	# andou: um chinelo só, tombo, castigo, e não volta mais; o outro segue
	for quem in [0, 1]:
		await luz_nova()
		var eu := a if quem == 0 else b
		var c := ca if quem == 0 else cb
		fase(F.PARA, 5.0)
		c.mover = Vector2(0, -1)
		await luz(20)
		var parou: float = rl.fichas[eu]["parou"]
		await luz(20)
		var mole := eu.estado == Jogador.Estado.MOLE
		await luz(90)
		var no_castigo := eu.global_position.x > 18.0
		fase(F.VAI, 9.0)
		await luz(60)
		certo(pegos.size() == 1 and pegos[0][1] == "andou" and mole and no_castigo and saidas == [eu] and eu.velocity.length() < 0.1 and is_equal_approx(rl.progresso(eu), parou / RegraLuz.PISTA) and rl.vivos().size() == 1, "04 %s andou no vermelho: um chinelo, tombo, castigo e acabou" % eu.id_personagem)
	# ruído do controle
	await luz_nova()
	fase(F.PARA)
	for i in 60:
		ca.mover = Vector2.from_angle(i * 1.3) * 0.22
		await luz(1)
	ca.mover = Vector2(1, 0)
	await luz(2)
	ca.mover = Vector2.ZERO
	await luz(20)
	certo(pegos.is_empty(), "05 tremida do controle não elimina")
	# pulou no VAI, pousou no PARA; segurar o botão desde antes também não conta
	for quem in [0, 1]:
		await luz_nova()
		fase(F.VAI)
		await luz(5)
		var c := ca if quem == 0 else cb
		c.botoes = Comando.PULAR
		await luz(6)
		fase(F.PARA)
		await luz(80)
		certo(pegos.is_empty() and (a if quem == 0 else b).is_on_floor(), "06 pouso no vermelho não elimina (%s)" % ("pulo" if quem == 0 else "jato"))
	# pedir pulo ou jato no vermelho: mesma regra
	var motivos := []
	for quem in [0, 1]:
		await luz_nova()
		fase(F.PARA)
		await luz(20)
		(ca if quem == 0 else cb).botoes = Comando.PULAR
		await luz(20)
		motivos.append(pegos.map(func(p): return p[1]))
	certo(motivos[0] == ["pulou"] and motivos[1] == ["pulou"], "07 pulo e jato no vermelho: mesma regra")
	# cabelo, olho, respiração e rodas mexem à vontade
	await luz_nova()
	fase(F.PARA, 5.0)
	await luz(200)
	certo(pegos.is_empty() and a.global_position.distance_to(Vector3(0, a.global_position.y, 11)) < 0.05, "08 parado com tudo balançando: salvo")
	# agarrar não vale na prova e continua valendo fora dela
	await luz_nova()
	por(a, Vector3(0, 0.02, 4), PI)
	por(b, Vector3(0, 0.02, 3.1), PI)
	fase(F.VAI, 4.0)
	ca.botoes = Comando.AGARRAR
	await luz(30)
	var pegou := a.carga != null
	ca.botoes = 0
	a.fonte = func(_j): return ca
	await passos(50)
	ca.botoes = Comando.AGARRAR
	await passos(20)
	certo(not pegou and a.carga == b, "09 agarrar barrado na prova e livre fora dela")
	# as contas de linha usam só a posição: sem chão lá longe, o boneco fica no ar por instantes
	var la := RegraLuz.CHEGADA_Z - 0.5
	await luz_nova()
	fase(F.PARA, 0.15)
	por(b, Vector3(0, 0.02, la), 0.0)
	await luz(6)
	var cedo := chegadas.size()
	await luz(8)
	certo(cedo == 0 and chegadas.size() == 1, "10 jogado além da linha no vermelho: só conta quando volta a valer")
	await luz_nova()
	por(a, Vector3(-1, 0.02, la), 0.0)
	por(b, Vector3(1, 0.02, la), 0.0)
	fase(F.VAI)
	await luz(3)
	certo(chegadas.size() == 2 and chegadas[0][1] == 1 and chegadas[1][1] == 1 and rl.lugar_salvo(1, 0) != rl.lugar_salvo(1, 1), "11 empate divide o lugar, um registro cada, sem ficar um dentro do outro")
	await luz_nova()
	por(a, Vector3(0, 0.02, la), 0.0)
	fase(F.VAI, 20.0)
	await luz(3)
	por(a, Vector3(0, 0.02, 2), 0.0)
	await luz(3)
	por(a, Vector3(0, 0.02, la), 0.0)
	await luz(3)
	fase(F.PARA, 3.0)
	ca.mover = Vector2(0, -1)
	await luz(30)
	certo(chegadas.size() == 1 and pegos.is_empty(), "12 quem chegou não chega de novo e não pode mais ser eliminado")
	# a cantiga avisa a virada: nove sílabas em ordem, a última pouco antes de virar; a virada dura sempre o mesmo
	await luz_nova()
	var sil := []
	var vais := []
	var virada := []
	rl.cantou.connect(func(i): sil.append([i, rl.t_fase, rl.dura]))
	rl.fase_mudou.connect(func(f):
		if f == F.VAI: vais.append(rl.dura)
		if f == F.ATENCAO: virada.append(rl.dura))
	await luz(60 * 50)
	var bom := vais.size() >= 5
	for i in sil.size():
		bom = bom and sil[i][0] == i % 9 and (i % 9 != 8 or sil[i][1] > sil[i][2] * 0.80)
	certo(bom and vais.max() - vais.min() > 0.8 and virada.all(func(x): return x == RegraLuz.AVISO), "13 cantiga: 9 sílabas em ordem, VAI de %.1f a %.1f s, virada sempre em %.2f s" % [vais.min(), vais.max(), RegraLuz.AVISO])
	# recomeçar duas vezes não deixa resto
	await luz_nova()
	fase(F.PARA)
	ca.mover = Vector2(0, -1)
	await luz(15)
	for i in 2:
		rl.comecar([a, b] as Array[Jogador], 9)
	certo(rl.t == 0.0 and rl.fase == F.PREPARO and rl.fichas.size() == 2 and rl.vivos().size() == 2 and not rl.fichas[a]["bateu"], "14 recomeçar duas vezes zera tudo")
	# fases com palavra, desenho e claridade diferentes
	var P := PainelProva.FICHA
	certo(P[F.VAI][0] != P[F.PARA][0] and P[F.ATENCAO][0] != P[F.PARA][0] and absf(P[F.VAI][1].get_luminance() - P[F.PARA][1].get_luminance()) > 0.12, "15 palavra, desenho e claridade diferentes por fase")
	# acabou o tempo: quem não cruzou sai, um chinelo de cada vez, e a ordem é por distância
	await luz_nova()
	var fins := []
	rl.acabou.connect(func(c): fins.append(c))
	por(b, Vector3(2, 0.02, 3), PI)
	fase(F.VAI, 500.0)
	rl.t = RegraLuz.LIMITE - 0.1
	await luz(150)
	certo(fins.size() == 1 and pegos.size() == 2 and pegos[0][1] == "tempo" and fins[0][0]["lugar"] == 0 and fins[0][0]["jogador"] == b, "16 tempo esgotado: todos fora, ninguém vence, ordem por distância")
	# empurrões ao mesmo tempo no fim do VAI
	await luz_nova()
	por(a, Vector3(0, 0.02, 4), PI)
	por(b, Vector3(0, 0.02, 2.9), 0.0)
	fase(F.VAI)
	await luz(2)
	ca.botoes = Comando.EMPURRAR
	cb.botoes = Comando.EMPURRAR
	await luz(1)
	fase(F.ATENCAO, 0.3)
	await luz(20)
	fase(F.PARA)
	await luz(100)
	certo(pegos.is_empty(), "17 empurrões simultâneos: ninguém é eliminado por ser jogado")
	# reação de gente: solta a direção 0,35 s depois da virada, correndo no máximo
	await luz_nova()
	fase(F.VAI, 0.6)
	ca.mover = Vector2(0, -1)
	ca.botoes = Comando.CORRER
	await luz(36 + 21)
	ca.mover = Vector2.ZERO
	await luz(30)
	var folga := RegraLuz.AVISO + RegraLuz.TOLERANCIA + RegraLuz.PASSOS_MEXER / 60.0
	certo(pegos.is_empty() and folga > 0.8, "18 dá tempo de reagir: %.2f s da virada até valer" % folga)
	return true


## Partidas inteiras no campo, com 2, 4 e 7, só de robôs, trocando a qualidade no meio
func t_luz_partidas() -> bool:
	print("Luz Vermelha: partidas inteiras")
	if arena != null:
		arena.queue_free()
		await get_tree().process_frame
		arena = null
	var lugares := {}
	var fora_total := 0
	var salvos := 0
	var total_emp := 0
	var gente := 0
	for par in [[2, 101], [7, 1], [7, 2], [7, 3], [7, 4], [4, 5], [7, 6], [7, 7]]:
		var p := LuzVermelha.new()
		p.sozinho = false
		p.automatico = true
		p.participantes = par[0]
		p.semente = par[1]
		add_child(p)
		var d := {"fim": [], "emp": 0, "ruim": 0}
		p.regra.acabou.connect(func(c): d["fim"] = c)
		for j in p.jogadores:
			j.evento.connect(func(n, _x): d["emp"] += 1 if n == "empurrao_acerta" else 0)
		var livre := true
		for x in p.jogadores:
			for y in p.jogadores:
				if x != y and x.global_position.distance_to(y.global_position) < Jogador.RAIO * 2.0:
					livre = false
		var t0 := 0.0
		while (d["fim"] as Array).is_empty() and t0 < 120.0:
			await get_tree().physics_frame
			t0 += 1.0 / 60.0
			if int(t0 * 60.0) % 200 == 0:
				Qualidade.aplicar((randi() % 3) as Qualidade.Nivel, p, false)
			for j in p.jogadores:
				var q := j.global_position
				if not q.is_finite() or q.y < -1.0 or absf(q.x) > LuzVermelha.PAREDE or (p.regra.na_pista(j) and absf(q.x) > LuzVermelha.CERCA):
					d["ruim"] += 1
		await passos(200)
		var c: Array = d["fim"]
		var ok_salvos := c.filter(func(x): return x["lugar"] > 0)
		var de_frente := ok_salvos.filter(func(x): return cos((x["jogador"] as Jogador).frente) > 0.9).size()
		salvos += ok_salvos.size()
		fora_total += c.size() - ok_salvos.size()
		gente += c.size()
		total_emp += d["emp"]
		for x in c:
			var id: String = (x["jogador"] as Jogador).id_personagem
			lugares[id] = lugares.get(id, []) + ["%d m" % int(x["progresso"] * RegraLuz.PISTA) if x["lugar"] == 0 else "%dº" % x["lugar"]]
		certo(livre and c.size() == par[0] and d["ruim"] == 0 and de_frente == ok_salvos.size() and p._chinelos.is_empty(), "%d robôs: %d salvos em %.0f s, %d empurrões" % [par[0], ok_salvos.size(), p.regra.t, d["emp"]])
		p.recomecar()
		certo(p.regra.vivos().size() == par[0] and p.jogadores.all(func(j): return j.global_position.z > RegraLuz.LARGADA_Z), "   recomeça com todo mundo na largada")
		p.queue_free()
		await get_tree().process_frame
	print("   lugares: ", lugares)
	certo(fora_total > gente * 0.15 and salvos > gente * 0.25 and total_emp > 3, "de %d, %d fora e %d salvos, com %d empurrões: nem passeio nem massacre" % [gente, fora_total, salvos, total_emp])
	return true
