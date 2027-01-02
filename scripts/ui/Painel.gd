class_name Painel
extends Control
## Interface da arena de teste: recarga do empurrão, mãos, aviso de estado e lista de teclas.

const TINTA := Color("f4efe4")
const FUNDO := Color(0.055, 0.06, 0.075, 0.82)
const AMARELO := Color("ffc62e")
const VERMELHO := Color("ff4d4d")

var jogador: Jogador
var modo_robo := "PARADO"
var ajuda := true
var na_prova := false # na prova não se agarra, e o empurrão trava no aviso
var travado := false
var _forte: FontVariation
var _media: FontVariation
var _brilho := 0.0
var _estava := false
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_forte = _peso(900)
	_media = _peso(600)


func _peso(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Montserrat.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f


func _process(delta: float) -> void:
	_t += delta
	_brilho = maxf(0.0, _brilho - delta * 3.0)
	if jogador != null:
		var pronto := jogador.t_recarga <= 0.0
		if pronto and not _estava:
			_brilho = 1.0
			Sons.tocar("pronto", jogador.global_position, 0.5)
		_estava = pronto
	queue_redraw()


func _texto(f: Font, s: String, p: Vector2, tam: int, cor: Color, meio := false) -> void:
	var x := p.x - (f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * 0.5 if meio else 0.0)
	draw_string(f, Vector2(x, p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


func _draw() -> void:
	if jogador == null:
		return
	if Sons.mostra > 0.0:
		var m := Vector2(size.x * 0.5, size.y - 150)
		draw_rect(Rect2(m.x - 150, m.y - 24, 300, 44), FUNDO)
		_texto(_forte, "SOM" if not Sons.mudo else "MUDO", Vector2(m.x - 134, m.y + 5), 17, TINTA)
		for i in 10:
			draw_rect(Rect2(m.x - 66 + i * 20, m.y - 9, 15, 15), AMARELO if i < Sons.volume and not Sons.mudo else Color(1, 1, 1, 0.16))
	var w := size.x
	var h := size.y
	var ficha := Elenco.achar(jogador.id_personagem)
	# Crachá inclinado com o nome
	var cr := PackedVector2Array([Vector2(36, h - 92), Vector2(330, h - 92), Vector2(312, h - 36), Vector2(36, h - 36)])
	draw_colored_polygon(cr, FUNDO)
	draw_rect(Rect2(36, h - 92, 8, 56), ficha["cor"])
	_texto(_forte, str(ficha["nome"]).to_upper(), Vector2(60, h - 52), 34, TINTA)
	# Empurrar e agarrar
	if na_prova:
		_mostrador(Vector2(w * 0.5, h - 70), "EMPURRAR" if not travado else "ESPERE", (1.0 - jogador.t_recarga / Jogador.EMP_RECARGA) if not travado else 0.0, AMARELO, _brilho)
		return
	_mostrador(Vector2(w * 0.5 - 52, h - 70), "EMPURRAR" if jogador.carga == null else "ARREMESSAR", 1.0 - jogador.t_recarga / Jogador.EMP_RECARGA, AMARELO, _brilho)
	_mostrador(Vector2(w * 0.5 + 52, h - 70), "AGARRAR" if jogador.carga == null else "SOLTAR", 1.0 - jogador._t_repegar / Jogador.PEGAR_RECARGA, TINTA, 0.0)
	# Aviso
	if jogador.estado == Jogador.Estado.CARREGADO:
		_aviso("APERTE PULAR PARA SE SOLTAR", VERMELHO, clampf(jogador.luta, 0.0, 1.0))
	if ajuda:
		var l := [["WASD", "andar"], ["SHIFT", "correr"], ["ESPAÇO", "pular"], ["CTRL", "agachar (segura o tranco)"], ["CLIQUE ESQ.", "empurrar / arremessar"], ["CLIQUE DIR.", "agarrar / soltar"], ["TAB", "trocar Buiu e Essency"], ["R", "robô: " + modo_robo.to_lower()], ["F1 F2 F3", "gráficos: " + Qualidade.NOMES[Qualidade.atual].to_lower()], ["P", "prova: Luz Vermelha"], ["−  +  M", "volume e silêncio"], ["V", "acabamento: " + ("novo" if Visual.novo else "antigo")], ["H", "esconder isto"]]
		draw_rect(Rect2(36, 32, 372, 30 + l.size() * 29), FUNDO)
		for i in l.size():
			_texto(_forte, l[i][0], Vector2(54, 68 + i * 29), 16, AMARELO)
			_texto(_media, l[i][1], Vector2(180, 68 + i * 29), 16, TINTA)
	draw_rect(Rect2(w - 274, 32, 238, 30), FUNDO)
	_texto(_media, "ESTÚDIO 7   %s   %d QPS" % [ProjectSettings.get_setting("application/config/version"), Engine.get_frames_per_second()], Vector2(w - 262, 52), 15, Color(TINTA, 0.75))


func _mostrador(c: Vector2, nome: String, cheio: float, cor: Color, brilho: float) -> void:
	cheio = clampf(cheio, 0.0, 1.0)
	draw_circle(c, 30.0 + brilho * 5.0, FUNDO)
	draw_arc(c, 25.0, 0, TAU, 48, Color(1, 1, 1, 0.14), 7.0, true)
	draw_arc(c, 25.0 + brilho * 4.0, -PI * 0.5, -PI * 0.5 + TAU * cheio, 48, cor if cheio >= 1.0 else Color(cor, 0.55), 7.0, true)
	if cheio >= 1.0:
		draw_circle(c, 9.0 + brilho * 6.0, cor)
	_texto(_forte, nome, c + Vector2(0, 50), 12, TINTA, true)


func _aviso(s: String, cor: Color, cheio: float) -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.72)
	var l := _forte.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 56
	draw_rect(Rect2(c.x - l * 0.5, c.y - 30, l, 52), FUNDO)
	draw_rect(Rect2(c.x - l * 0.5, c.y + 22, l * cheio, 6), cor)
	_texto(_forte, s, c + Vector2(0, 6), 26, TINTA if fmod(_t, 0.4) < 0.25 else cor, true)
