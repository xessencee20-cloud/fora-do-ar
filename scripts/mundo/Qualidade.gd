class_name Qualidade
extends RefCounted
## Baixo, Médio e Alto. F1, F2 e F3 trocam na hora; a escolha fica guardada.

enum Nivel { BAIXO, MEDIO, ALTO }
const NOMES := ["BAIXO", "MÉDIO", "ALTO"]
const ARQUIVO := "user://ajustes.cfg"
static var atual := Nivel.MEDIO


static func carregar() -> void:
	var c := ConfigFile.new()
	if c.load(ARQUIVO) == OK:
		atual = clampi(int(c.get_value("video", "qualidade", Nivel.MEDIO)), 0, 2) as Nivel


## O que muda em cada boneco. Chamado também quando um nasce depois da escolha.
static func vestir(c: Corpo) -> void:
	c.rosto.mat.set_shader_parameter("pele_funda", 0.35 if atual == Nivel.ALTO else 0.0)
	c.malha.lod_bias = [0.45, 0.75, 1.0][atual]
	if c.cabelo != null:
		c.cabelo.lod_bias = [0.40, 0.80, 1.1][atual]
		# a cabeça já faz sombra; a do cabelo curto só se nota de perto
		c.cabelo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if atual == Nivel.ALTO or (atual == Nivel.MEDIO and c.cabelo.p["longo"]) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func aplicar(n: Nivel, arena: Node, guardar := true) -> void:
	atual = n
	var alto := n == Nivel.ALTO
	var baixo := n == Nivel.BAIXO
	var v := arena.get_viewport()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][n]
	v.screen_space_aa = [Viewport.SCREEN_SPACE_AA_FXAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_DISABLED][n] # médio: serrilha dos bonecos
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if baixo else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 0.72 if baixo else 1.0
	v.positional_shadow_atlas_size = [2048, 4096, 8192][n]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][n], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][n])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][n])
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 64, 128][n], [48, 64, 96][n])
	RenderingServer.sub_surface_scattering_set_quality(RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM if alto else RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED)
	var e: Environment = arena.ambiente
	if e != null:
		e.ssao_enabled = not baixo
		e.ssil_enabled = alto
		e.ssr_enabled = alto
		e.volumetric_fog_enabled = not baixo
		e.fog_enabled = baixo
		e.fog_light_color = arena.neblina_baixo[0]
		e.fog_density = arena.neblina_baixo[1]
	for l: Light3D in arena.find_children("*", "Light3D", true, false):
		if l.has_meta("sombra") and l.get_meta("sombra"):
			l.shadow_enabled = not baixo or l.light_energy > 16.0
	for j in arena.jogadores:
		vestir(j.get_meta("corpo"))
	if guardar:
		var c := ConfigFile.new()
		c.load(ARQUIVO)
		c.set_value("video", "qualidade", int(n))
		c.save(ARQUIVO)
