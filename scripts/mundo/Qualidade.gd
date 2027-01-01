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


static func aplicar(n: Nivel, arena: Node, guardar := true) -> void:
	atual = n
	var alto := n == Nivel.ALTO
	var baixo := n == Nivel.BAIXO
	var v := arena.get_viewport()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][n]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if baixo else Viewport.SCREEN_SPACE_AA_DISABLED
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if baixo else Viewport.SCALING_3D_MODE_BILINEAR
	v.scaling_3d_scale = 0.72 if baixo else 1.0
	v.positional_shadow_atlas_size = [2048, 4096, 8192][n]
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
		e.fog_light_color = Color(0.05, 0.055, 0.075)
		e.fog_density = 0.012
	for l: Light3D in arena.find_children("*", "Light3D", true, false):
		if l.has_meta("sombra") and l.get_meta("sombra"):
			l.shadow_enabled = not baixo or l.light_energy > 16.0
	for j in arena.jogadores:
		(j.get_meta("corpo") as Corpo).rosto.mat.set_shader_parameter("pele_funda", 0.35 if alto else 0.0)
	if guardar:
		var c := ConfigFile.new()
		c.load(ARQUIVO)
		c.set_value("video", "qualidade", int(n))
		c.save(ARQUIVO)
