shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Material do cenário: textura que repete + tinta + quina gasta (cor do vértice R) + sombra de contato (G)
// + sujeira em escala de mundo, para duas peças iguais não parecerem iguais.
uniform sampler2D t_cor : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t_orm : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sujeira : filter_linear_mipmap, repeat_enable;
uniform vec3 tinta : source_color = vec3(1.0);
uniform float escala = 0.5; // repetições por metro
uniform float relevo = 1.0;
uniform float aspereza = 1.0;
uniform float metal = -1.0; // menor que zero: usa a textura
uniform vec3 quina_cor : source_color = vec3(0.55);
uniform float quina_metal = 0.0;
uniform float quina = 0.0;
uniform float sujo = 0.35;
uniform vec3 brilho : source_color = vec3(0.0);
uniform float brilho_forca = 0.0;
uniform float translucido = 0.0;
varying vec3 mundo;
varying vec3 normal_m;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_m = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 uv = UV * escala;
	vec3 c = texture(t_cor, uv).rgb * tinta;
	vec3 o = texture(t_orm, uv).rgb;
	vec3 a = abs(normal_m);
	vec2 pm = a.y > max(a.x, a.z) ? mundo.xz : (a.x > a.z ? mundo.zy : mundo.xy);
	vec3 s = texture(sujeira, pm * 0.23).rgb;
	vec3 s2 = texture(sujeira, pm * 1.3).rgb;
	float oc = mix(1.0, COLOR.g, 0.9);
	// encardido: nas frestas, no pé das coisas e escorrendo pelas paredes
	float pe = (1.0 - smoothstep(0.0, 0.7, mundo.y)) * (1.0 - a.y);
	float e = clamp((1.0 - oc) * 1.2 + (s.r - 0.45) * 1.1 + pe * 0.5 + (a.y < 0.5 ? (s.b - 0.55) * 0.8 : 0.0), 0.0, 1.0) * sujo;
	c = mix(c, c * vec3(0.34, 0.28, 0.22), e);
	// pó em cima das coisas
	float po = smoothstep(0.75, 1.0, normal_m.y) * smoothstep(0.25, 1.05, s2.r * 0.55 + s.g * 0.5) * sujo * 0.42;
	c = mix(c, vec3(0.36, 0.33, 0.29), po);
	float q = smoothstep(0.35, 0.75, COLOR.r * (0.45 + s2.r * 0.75)) * quina;
	c = mix(c, quina_cor, q);
	ALBEDO = c;
	NORMAL_MAP = texture(t_relevo, uv).rgb;
	NORMAL_MAP_DEPTH = relevo * (1.0 - q * 0.5);
	float m = metal < 0.0 ? o.b : metal;
	METALLIC = mix(m * (1.0 - e * 0.6) * (1.0 - po), quina_metal, q);
	ROUGHNESS = clamp(mix(o.g * aspereza + e * 0.22 + po * 0.5, 0.42, q * quina_metal), 0.06, 1.0);
	SPECULAR = 0.5;
	AO = oc * o.r;
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = brilho * brilho_forca;
	BACKLIGHT = c * translucido;
}
