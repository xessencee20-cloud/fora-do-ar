class_name PainelProva
extends Control
## Placar da Luz Vermelha. Cada fase tem forma, palavra e cor próprias, para se entender sem som e sem distinguir cores.

const LETRA := ["BA", "TA", "TI", "NHA ", "FRI", "TA  ", "1,  ", "2,  ", "3!"]
const FICHA := { # palavra, cor
	RegraLuz.Fase.PREPARO: ["PREPARE-SE", Color("f4efe4")],
	RegraLuz.Fase.VAI: ["CORRE", Color("43d98c")],
	RegraLuz.Fase.ATENCAO: ["VIROU", Color("ffb020")],
	RegraLuz.Fase.PARA: ["PARADO", Color("ff3b36")],
	RegraLuz.Fase.FIM: ["FIM", Color("f4efe4")],
}

var prova: LuzVermelha
var _forte: FontVariation
var _media: FontVariation
var _t := 0.0
var _faixa := "" # recado grande no meio
var _faixa2 := ""
var _faixa_cor := Painel.TINTA
var _faixa_t := 9.0
var _faixa_dura := 1.6
var _barra := {} # jogador -> progresso mostrado
var _final := []
var _t_fim := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_forte = prova.painel._peso(900)
	_media = prova.painel._peso(600)


func limpar() -> void:
	_final = []
	_barra.clear()
	_faixa_t = 9.0


func _falar(a: String, b: String, cor: Color, dura := 1.6) -> void:
	_faixa = a
	_faixa2 = b
	_faixa_cor = cor
	_faixa_t = 0.0
	_faixa_dura = dura


func _meu(j: Jogador) -> bool:
	return j == prova.jogadores[prova.no_comando]


func flagrou(j: Jogador, motivo: String) -> void:
	if _meu(j):
		_falar("FORA!", "O tempo acabou" if motivo == "tempo" else "O Vovô viu você: %s na hora errada" % motivo, FICHA[RegraLuz.Fase.PARA][1], 2.2)


func chegou(j: Jogador, lugar: int) -> void:
	if _meu(j):
		_falar("%dº LUGAR!" % lugar, "Salvo! Agora assista aos outros", Painel.AMARELO, 2.4)


func fim(classificacao: Array) -> void:
	_final = classificacao
	_t_fim = -0.9 # deixa a cena respirar antes da tabela
	_faixa_t = 9.0


func _process(delta: float) -> void:
	_t += delta
	_t_fim += delta
	_faixa_t += delta
	for j in prova.regra.ordem:
		_barra[j] = lerpf(_barra.get(j, 0.0), prova.regra.progresso(j), 1.0 - exp(-10.0 * delta))
	queue_redraw()


func _texto(f: Font, s: String, p: Vector2, tam: int, cor: Color, meio := false) -> void:
	var x := p.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5 if meio else 0.0)
	draw_string(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## Seta andando (vai), pálpebras fechando (atenção), mão aberta em placa de pare (para)
func _simbolo(f: RegraLuz.Fase, c: Vector2, r: float, cor: Color) -> void:
	match f:
		RegraLuz.Fase.VAI:
			for i in 3:
				var x := c.x + (fmod(_t * 1.6 + i / 3.0, 1.0) - 0.5) * r * 1.7
				var a := 1.0 - absf(x - c.x) / (r * 0.95)
				draw_polyline(PackedVector2Array([Vector2(x - r * 0.28, c.y - r * 0.5), Vector2(x + r * 0.28, c.y), Vector2(x - r * 0.28, c.y + r * 0.5)]), Color(cor, clampf(a * 1.6, 0.0, 1.0)), r * 0.24, true)
		RegraLuz.Fase.ATENCAO:
			var ab := clampf(prova.regra.t_fase / RegraLuz.AVISO, 0.0, 1.0)
			var cima := PackedVector2Array()
			var baixo := PackedVector2Array()
			for i in 17:
				var u := i / 8.0 - 1.0
				cima.append(c + Vector2(u * r, -(1.0 - u * u) * r * lerpf(0.12, 0.75, ab)))
				baixo.append(c + Vector2(u * r, (1.0 - u * u) * r * lerpf(0.12, 0.75, ab)))
			draw_polyline(cima, cor, r * 0.16, true)
			draw_polyline(baixo, cor, r * 0.16, true)
			draw_circle(c, r * lerpf(0.10, 0.34, ab), cor)
		RegraLuz.Fase.PARA:
			var oito := PackedVector2Array()
			for i in 8:
				oito.append(c + Vector2.from_angle(PI / 8.0 + i * PI / 4.0) * r * 1.08)
			draw_colored_polygon(oito, cor)
			var b := Color("fff6ee")
			draw_rect(Rect2(c.x - r * 0.36, c.y - r * 0.12, r * 0.72, r * 0.62), b)
			for i in 4:
				draw_rect(Rect2(c.x - r * 0.36 + i * r * 0.19, c.y - r * [0.55, 0.70, 0.66, 0.48][i], r * 0.15, r * 0.66), b)
			draw_line(c + Vector2(-r * 0.34, r * 0.28), c + Vector2(-r * 0.60, -r * 0.08), b, r * 0.15)
		_:
			draw_arc(c, r * 0.8, 0, TAU, 40, Color(cor, 0.35), r * 0.16, true)
			draw_arc(c, r * 0.8, -PI * 0.5, -PI * 0.5 + TAU * clampf(prova.regra.t_fase / maxf(prova.regra.dura, 0.01), 0.0, 1.0), 40, cor, r * 0.16, true)


func _draw() -> void:
	if prova == null or prova.regra.ordem.is_empty():
		return
	var g := prova.regra
	var w := size.x
	var h := size.y
	var f: Array = FICHA[g.fase]
	var cor: Color = f[1]
	var eu: Jogador = prova.jogadores[prova.no_comando]
	var cheguei := not g.na_pista(eu) # chegou ou saiu: só assiste
	if g.fase != RegraLuz.Fase.FIM:
		# moldura da tela: quem está de costas para as TVs também vê a fase. Cheia no PARA, tracejada no aviso
		if g.fase == RegraLuz.Fase.PARA and not cheguei:
			for r in [Rect2(0, 0, w, 12), Rect2(0, h - 12, w, 12), Rect2(0, 0, 12, h), Rect2(w - 12, 0, 12, h)]:
				draw_rect(r, cor)
		elif g.fase == RegraLuz.Fase.ATENCAO and not cheguei:
			for i in range(0, int(w / 64.0) + 1, 1):
				draw_rect(Rect2(i * 64.0, 0, 34, 10), cor)
				draw_rect(Rect2(i * 64.0, h - 10, 34, 10), cor)
			for i in range(0, int(h / 64.0) + 1, 1):
				draw_rect(Rect2(0, i * 64.0, 10, 34), cor)
				draw_rect(Rect2(w - 10, i * 64.0, 10, 34), cor)
		# placa da fase
		var pulo := maxf(0.0, 1.0 - g.t_fase * 6.0) * 8.0
		var l := _forte.get_string_size(f[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x + 132
		var q := Rect2(w * 0.5 - l * 0.5 - pulo, 26 - pulo * 0.5, l + pulo * 2.0, 78 + pulo)
		draw_colored_polygon(PackedVector2Array([q.position + Vector2(14, 0), q.position + Vector2(q.size.x, 0), q.end - Vector2(14, 0), q.position + Vector2(0, q.size.y)]), Painel.FUNDO)
		draw_rect(Rect2(q.position.x + 2, q.end.y, q.size.x - 18, 5), cor)
		_simbolo(g.fase, Vector2(q.position.x + 62, q.get_center().y), 25.0, cor)
		_texto(_forte, f[0], Vector2(q.position.x + 106, q.get_center().y + 16), 46, cor)
		if g.fase == RegraLuz.Fase.VAI:
			_cantiga(w, g.silaba)
		else:
			var txt: String = {RegraLuz.Fase.PREPARO: "90 METROS ATÉ O VOVÔ", RegraLuz.Fase.ATENCAO: "ELE ESTÁ OLHANDO", RegraLuz.Fase.PARA: "NÃO MEXA NADA"}[g.fase]
			if cheguei:
				txt = "VOCÊ CHEGOU EM %dº" % g.fichas[eu]["lugar"] if g.fichas[eu]["lugar"] > 0 else "VOCÊ ESTÁ FORA   R  JOGAR DE NOVO"
			var lo := _forte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 32
			draw_rect(Rect2(w * 0.5 - lo * 0.5, 115, lo, 30), Painel.FUNDO)
			_texto(_forte, txt, Vector2(w * 0.5, 136), 17, Painel.TINTA, true)
		if g.fase == RegraLuz.Fase.PREPARO:
			_linha("Corra enquanto ele canta. Congele quando ele virar.", h * 0.72)
			_linha("Mexeu, está fora!", h * 0.72 + 42)
			if g.dura - g.t_fase < 3.0: # de lado, para não tapar o Vovô nem o boneco
				_texto(_forte, "%d" % ceili(g.dura - g.t_fase), Vector2(w * 0.34, h * 0.50), 130, Painel.AMARELO, true)
	if not _final.is_empty():
		_resultado(w, h)
		return
	# relógio
	var resta := maxf(0.0, RegraLuz.LIMITE - g.t)
	draw_rect(Rect2(36, 32, 132, 46), Painel.FUNDO)
	_texto(_forte, "%d:%02d" % [int(resta) / 60, int(resta) % 60], Vector2(54, 66), 28, Painel.VERMELHO if resta < 10.0 and fmod(_t, 0.5) < 0.3 else Painel.TINTA)
	# corrida: uma linha por pessoa, com as travessias marcadas
	var lista := g.ordem.duplicate()
	lista.sort_custom(func(a, b): return g.progresso(a) > g.progresso(b) if g.fichas[a]["lugar"] == 0 or g.fichas[b]["lugar"] == 0 else g.fichas[a]["lugar"] < g.fichas[b]["lugar"])
	for i in lista.size():
		var j: Jogador = lista[i]
		var ficha := Elenco.achar(j.id_personagem)
		var y := 92.0 + i * 33.0
		draw_rect(Rect2(36, y, 258, 29), Painel.FUNDO)
		draw_rect(Rect2(36, y, 6, 29), ficha["cor"])
		_texto(_forte if j == eu else _media, ficha["nome"], Vector2(52, y + 20), 15, Painel.AMARELO if j == eu else Painel.TINTA)
		var ff: Dictionary = g.fichas[j]
		var r := Rect2(140, y + 11, 148, 8)
		draw_rect(r, Color(1, 1, 1, 0.14))
		draw_rect(Rect2(r.position, Vector2(148.0 * clampf(_barra.get(j, 0.0), 0.0, 1.0), 8)), ficha["cor"])
		if ff["fora"]: # escurece a linha, risca o nome e escreve: dá para entender sem cor
			draw_rect(Rect2(42, y, 252, 29), Color(0.05, 0.05, 0.07, 0.62))
			draw_line(Vector2(50, y + 15), Vector2(130, y + 15), Painel.VERMELHO, 2.0)
			_texto(_forte, "FORA", Vector2(214, y + 20), 15, Painel.VERMELHO, true)
		elif ff["lugar"] > 0:
			draw_rect(Rect2(138, y + 3, 152, 23), Color(ficha["cor"], 0.9))
			_texto(_forte, "CHEGOU EM %dº" % ff["lugar"], Vector2(214, y + 20), 13, Color("15161a"), true)
	# recado grande
	if _faixa_t < _faixa_dura and _final.is_empty():
		var a := clampf((_faixa_dura - _faixa_t) * 4.0, 0.0, 1.0)
		var e := 1.0 + maxf(0.0, 0.12 - _faixa_t) * 3.0
		var tam := int(64 * e)
		var l := maxf(_forte.get_string_size(_faixa, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, _media.get_string_size(_faixa2, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) + 90
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5 - l * 0.5 + 18, h * 0.60), Vector2(w * 0.5 + l * 0.5, h * 0.60), Vector2(w * 0.5 + l * 0.5 - 18, h * 0.60 + 122), Vector2(w * 0.5 - l * 0.5, h * 0.60 + 122)]), Color(Painel.FUNDO, 0.86 * a))
		_texto(_forte, _faixa, Vector2(w * 0.5, h * 0.60 + 68), tam, Color(_faixa_cor, a), true)
		_texto(_media, _faixa2, Vector2(w * 0.5, h * 0.60 + 102), 20, Color(Painel.TINTA, a), true)


## A cantiga sílaba por sílaba: quem joga sem som sabe quanto falta para ele virar
func _cantiga(w: float, agora: int) -> void:
	var total := 0.0
	for p in LETRA:
		total += _forte.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	draw_rect(Rect2(w * 0.5 - total * 0.5 - 18, 113, total + 36, 38), Painel.FUNDO)
	var x := w * 0.5 - total * 0.5
	for i in LETRA.size():
		_texto(_forte, LETRA[i], Vector2(x, 140 - (4 if i == agora else 0)), 24, Painel.AMARELO if i == agora else Painel.TINTA if i < agora else Color(Painel.TINTA, 0.30))
		x += _forte.get_string_size(LETRA[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x


func _linha(s: String, y: float) -> void:
	var l := _forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 40
	draw_rect(Rect2(size.x * 0.5 - l * 0.5, y - 27, l, 38), Painel.FUNDO)
	_texto(_forte, s, Vector2(size.x * 0.5, y), 24, Painel.TINTA, true)


func _resultado(w: float, h: float) -> void:
	var n := _final.size()
	var alto := 130.0 + n * 46.0
	var q := Rect2(w - 660 - 36, h * 0.5 - alto * 0.5, 660, alto) # à direita, para o pódio aparecer
	var meio := q.get_center().x
	draw_rect(q, Color(0.045, 0.05, 0.065, 0.94))
	draw_rect(Rect2(q.position, Vector2(660, 6)), Painel.AMARELO)
	var venceu: bool = _final[0]["lugar"] == 1
	_texto(_forte, "LUZ VERMELHA" if venceu else "NINGUÉM CHEGOU", Vector2(meio, q.position.y + 56), 38, Painel.TINTA if venceu else Painel.VERMELHO, true)
	for i in n:
		if _t_fim < 0.25 + (n - 1 - i) * 0.16: # aparece do último para o primeiro
			continue
		var c: Dictionary = _final[i]
		var ficha := Elenco.achar((c["jogador"] as Jogador).id_personagem)
		var y := q.position.y + 78 + i * 46.0
		var meu := _meu(c["jogador"])
		draw_rect(Rect2(q.position.x + 24, y, 612, 40), Color(ficha["cor"], 0.30 if meu else 0.13))
		draw_rect(Rect2(q.position.x + 24, y, 7, 40), ficha["cor"])
		_texto(_forte, "%dº" % c["lugar"] if c["lugar"] > 0 else "—", Vector2(q.position.x + 48, y + 29), 24, Painel.AMARELO if c["lugar"] > 0 else Color(Painel.TINTA, 0.5))
		_texto(_forte, ficha["nome"], Vector2(q.position.x + 116, y + 28), 21, Painel.TINTA)
		var info := "%.1f s" % c["tempo"] if c["lugar"] > 0 else "parou em %d m" % int(c["progresso"] * RegraLuz.PISTA)
		_texto(_media, info, Vector2(q.position.x + 320, y + 27), 17, Painel.TINTA)
		_texto(_media, "chegou" if c["lugar"] > 0 else "tempo acabou" if c["motivo"] == "tempo" else c["motivo"], Vector2(q.position.x + 490, y + 27), 17, Color(Painel.TINTA, 0.75))
	_texto(_media, "R  jogar de novo      TAB  trocar de boneco      P  modo livre", Vector2(meio, q.end.y - 20), 16, Color(Painel.TINTA, 0.85), true)
