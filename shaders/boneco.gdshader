shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Bonecos: pele macia, olho molhado, cabelo e tecido com relevo, metal da cadeira.
// Piscar e falar trocam de recorte na própria textura, como no Show do Buiu.
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 olhos; uniform vec2 olhos_d; uniform vec4 boca; uniform vec2 boca_d;
uniform float pisca = 0.0; uniform float fala = 0.0;
uniform float rolar = 0.0; // giro das rodas da cadeira
uniform float pele_funda = 0.0; // brilho por baixo da pele, só no Alto
uniform vec3 contorno : source_color = vec3(1.0);

bool dentro(vec2 p, vec4 r) { return p.x > r.x && p.y > r.y && p.x < r.x + r.z && p.y < r.y + r.w; }

void vertex() {
	if (UV2.y > 0.5) { // roda: gira em torno do próprio eixo
		vec2 c = vec2(UV2.x, UV2.y - 2.0);
		float s = sin(rolar), k = cos(rolar);
		vec2 d = VERTEX.yz - c;
		VERTEX.yz = c + vec2(d.x * k - d.y * s, d.x * s + d.y * k);
		NORMAL.yz = vec2(NORMAL.y * k - NORMAL.z * s, NORMAL.y * s + NORMAL.z * k);
	}
}

void fragment() {
	vec2 dx = dFdx(UV), dy = dFdy(UV), uv = UV;
	bool fechado = false;
	if (pisca > 0.5 && dentro(UV, olhos)) { uv += olhos_d; fechado = true; }
	else if (fala > 0.5 && dentro(UV, boca)) uv += boca_d;
	vec4 c = textureGrad(cor, uv, dx, dy);
	vec3 m = texture(orm, UV).rgb;
	float pele = fechado ? 1.0 : clamp(1.0 - m.b * 2.0, 0.0, 1.0); // azul: 0 pele, 0,5 comum, 1 metal
	ALBEDO = c.rgb * c.rgb * 0.18 + c.rgb * 0.82; // um pouco mais de profundidade nas sombras pintadas
	NORMAL_MAP = texture(relevo, UV).rgb;
	NORMAL_MAP_DEPTH = fechado ? 0.0 : 1.0;
	ROUGHNESS = fechado ? 0.5 : m.g;
	METALLIC = clamp(m.b * 2.0 - 1.0, 0.0, 1.0);
	SPECULAR = mix(m.g < 0.3 ? 0.55 : 0.30, 0.42, pele);
	AO = mix(1.0, m.r, 0.85);
	AO_LIGHT_AFFECT = 0.35;
	SSS_STRENGTH = pele * pele_funda;
	BACKLIGHT = vec3(0.22, 0.07, 0.04) * pele;
	// contorno de luz de estúdio: separa o boneco do fundo escuro
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * 0.035 + contorno * ALBEDO * f * 0.20;
}
