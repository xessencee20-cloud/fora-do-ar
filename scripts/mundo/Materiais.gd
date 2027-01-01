class_name Materiais
extends RefCounted
## Tabela de materiais do cenário. Os nomes vêm dos modelos do Blender (tools/cenario/modelos.py).

const PASTA := "res://assets/materiais/"
# nome: [textura, tinta, repetições por metro, opções]
const TAB := {
	"concreto": ["concreto", "ffffff", 0.17, {"sujo": 0.45}],
	"piso": ["concreto", "b9b4ac", 0.17, {"sujo": 0.36, "relevo": 0.30, "aspereza": 0.60}], # chão de estúdio: pintado, liso e meio brilhante
	"palco": ["palco", "ffffff", 0.62, {"quina": 0.8, "quina_cor": "7a5532", "sujo": 0.25}],
	"tijolo": ["tijolo", "ffffff", 0.36, {"sujo": 0.5}],
	"compensado": ["compensado", "f2dcc0", 0.7, {"sujo": 0.35}],
	"compensado_preto": ["pintado", "26282e", 1.0, {"aspereza": 1.5, "sujo": 0.3}],
	"madeira": ["compensado", "7a4a2c", 0.9, {"aspereza": 0.72, "quina": 0.7, "quina_cor": "a8754a"}],
	"madeira_clara": ["compensado", "ffe2b8", 0.9, {"quina": 0.5, "quina_cor": "d8b083"}],
	"papel": ["papel", "ffffff", 0.55, {"sujo": 0.45}],
	"espuma": ["espuma", "ffffff", 0.9, {"sujo": 0.3}],
	"estofado": ["estofado", "b4522e", 2.2, {"quina": 0.55, "quina_cor": "c9774f", "sujo": 0.4}],
	"bola": ["estofado", "c92a2a", 3.0, {"sujo": 0.35}],
	"lona": ["estofado", "27407a", 3.0, {"sujo": 0.3}],
	"saco": ["estofado", "4d4437", 2.5, {"sujo": 0.4}],
	"veludo": ["veludo", "8c1420", 0.8, {"sujo": 0.5, "translucido": 0.10}],
	"metal_preto": ["pintado", "1b1d22", 1.2, {"quina": 1.0, "quina_cor": "8d9198", "quina_metal": 1.0, "metal": 0.15, "sujo": 0.25}],
	"metal_cinza": ["pintado", "757a83", 1.2, {"quina": 1.0, "quina_cor": "c0c4ca", "quina_metal": 1.0, "metal": 0.75, "aspereza": 0.9, "sujo": 0.3}],
	"metal_amarelo": ["pintado", "e0a015", 1.2, {"quina": 1.0, "quina_cor": "5c5752", "quina_metal": 1.0, "metal": 0.0, "sujo": 0.5}],
	"metal_vermelho": ["pintado", "b01c1c", 1.2, {"quina": 1.0, "quina_cor": "9a948c", "quina_metal": 1.0, "metal": 0.0, "aspereza": 0.8, "sujo": 0.45}],
	"metal_portao": ["pintado", "47606b", 0.6, {"quina": 0.8, "quina_cor": "7d5a40", "metal": 0.2, "sujo": 0.75}],
	"aluminio": ["pintado", "b9bec6", 1.5, {"metal": 1.0, "aspereza": 0.75, "quina": 0.4, "quina_cor": "e0e2e5", "quina_metal": 1.0, "sujo": 0.3}],
	"galvanizado": ["ferrugem", "b8bcc2", 0.35, {"sujo": 0.5}],
	"ferrugem": ["ferrugem", "ffffff", 0.5, {"sujo": 0.3}],
	"latao": ["pintado", "c9973f", 1.5, {"metal": 1.0, "aspereza": 0.7, "sujo": 0.35}],
	"plastico_preto": ["pintado", "17181b", 1.5, {"aspereza": 1.1, "quina": 0.35, "quina_cor": "3a3c40", "metal": 0.0, "sujo": 0.3, "relevo": 0.4}],
	"plastico_bege": ["pintado", "c2b08c", 1.5, {"aspereza": 1.0, "metal": 0.0, "quina": 0.3, "quina_cor": "ded0b0", "sujo": 0.55, "relevo": 0.4}],
	"plastico_laranja": ["pintado", "d5601a", 1.5, {"aspereza": 0.8, "metal": 0.0, "sujo": 0.4, "relevo": 0.4}],
	"ceramica": ["pintado", "c9cfc8", 1.5, {"aspereza": 0.4, "metal": 0.0, "sujo": 0.3, "relevo": 0.3}],
	"borracha": ["pintado", "111214", 2.0, {"aspereza": 2.0, "metal": 0.0, "sujo": 0.3, "relevo": 0.4}],
	"branco": ["pintado", "e4ddd0", 1.2, {"aspereza": 1.2, "metal": 0.0, "quina": 0.9, "quina_cor": "8d7355", "sujo": 0.45}],
	"creme": ["pintado", "f4dfae", 1.2, {"aspereza": 1.0, "metal": 0.0, "sujo": 0.35, "brilho": "ff9a30", "brilho_forca": 0.35}],
	"folha": ["veludo", "3f7a35", 2.0, {"aspereza": 0.6, "sujo": 0.25, "translucido": 0.5}],
	"pelucia": ["veludo", "4b4c52", 4.0, {"relevo": 2.0, "sujo": 0.2}],
	"cupula": ["estofado", "e8c890", 3.0, {"brilho": "ffb060", "brilho_forca": 1.1, "translucido": 0.5}],
}
## Acesos: cor e força
const LUZ := {
	"vidro_luz": ["fff0d0", 7.0], "lampada": ["ffc46a", 5.0], "luz_vermelha": ["ff1a10", 9.0], "letreiro": ["fff2e6", 4.0],
	"acrilico_vermelho": ["ff1408", 0.45], "tela_mini": ["8fd0ff", 1.0],
}
static var _shader: Shader
static var _feitos := {}


static func pegar(nome: String) -> Material:
	if _feitos.has(nome):
		return _feitos[nome]
	var m: Material
	if TAB.has(nome):
		m = _gasto(TAB[nome])
	elif LUZ.has(nome):
		m = aceso(Color(LUZ[nome][0]), LUZ[nome][1])
	elif nome == "vidro_olho":
		var v := StandardMaterial3D.new()
		v.albedo_color = Color(0.02, 0.01, 0.03)
		v.roughness = 0.03
		v.metallic = 0.6
		v.emission_enabled = true
		v.emission = Color(1.0, 0.06, 0.03)
		v.emission_energy_multiplier = 0.0
		m = v
	else:
		push_error("material sem tabela: " + nome)
		m = StandardMaterial3D.new()
	_feitos[nome] = m
	return m


static func aceso(cor: Color, forca: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor * 0.3
	m.roughness = 0.25
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = forca
	return m


static func _gasto(l: Array) -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/cenario.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("t_cor", Textura.ler(PASTA + l[0] + "_cor.webp"))
	m.set_shader_parameter("t_relevo", Textura.ler(PASTA + l[0] + "_relevo.png"))
	m.set_shader_parameter("t_orm", Textura.ler(PASTA + l[0] + "_orm.webp"))
	m.set_shader_parameter("sujeira", Textura.ler(PASTA + "sujeira.webp"))
	m.set_shader_parameter("tinta", Color(str(l[1])))
	m.set_shader_parameter("escala", l[2])
	for k in l[3]:
		var v = l[3][k]
		m.set_shader_parameter(k, Color(v) if v is String else v)
	return m


## Troca os materiais do Blender pelos da tabela, pelo nome
static func vestir(no: Node) -> void:
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var n := mi.mesh.surface_get_material(i)
			if n != null and n.resource_name != "tela":
				mi.set_surface_override_material(i, pegar(n.resource_name))
