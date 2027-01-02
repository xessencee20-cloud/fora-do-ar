shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Mechas: três tons tirados da pintura de cada um, fios finos, brilho esticado ao longo do fio e raiz escura.
#include "res://shaders/balanco.gdshaderinc"
uniform sampler2D fios : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 escuro : source_color;
uniform vec3 medio : source_color;
uniform vec3 claro : source_color;
uniform float aspereza = 0.54;
uniform float brilho_fio = 0.28;
uniform vec3 contorno : source_color = vec3(1.0);

void vertex() {
	VERTEX = balanco(VERTEX, UV2.x, UV2.y);
}

void fragment() {
	vec3 f = texture(fios, UV).rgb; // r tom do fio, g inclinação
	float tom = clamp(COLOR.r * 0.55 + (f.r - 0.5) * 1.1 + COLOR.b * 0.30 + 0.06, 0.0, 1.0);
	vec3 c = mix(escuro, medio, smoothstep(0.0, 0.5, tom));
	c = mix(c, claro, smoothstep(0.55, 1.15, tom));
	c = mix(vec3(0.030, 0.014, 0.010), c, COLOR.a);
	ALBEDO = c * mix(0.55, 1.0, COLOR.g) * 0.80;
	NORMAL_MAP = vec3(f.g, 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.55 * COLOR.a;
	ROUGHNESS = max(aspereza + (0.5 - f.r) * 0.25, 0.46);
	SPECULAR = 0.20;
	ANISOTROPY = -brilho_fio * COLOR.a; // alfa 0: haste dos óculos, sem fio
	AO = COLOR.g;
	AO_LIGHT_AFFECT = 0.45;
	BACKLIGHT = c * 0.18;
	float k = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = c * 0.03 + contorno * c * k * 0.25 * COLOR.g;
}
