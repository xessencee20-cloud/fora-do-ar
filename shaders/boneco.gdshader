shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Bonecos: pele macia, olho molhado, cabelo e tecido com relevo, metal da cadeira.
// O rosto é um só: a pintura é deformada no lugar (olhar, sobrancelha, sorriso, lábio que abre) e a pálpebra é desenhada por cima.
#include "res://shaders/balanco.gdshaderinc"
uniform sampler2D cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, repeat_disable;
// rosto parado na pintura: centro e raio de cada olho, centro e meia largura da boca
uniform vec4 olho_e; uniform vec4 olho_d; uniform vec3 boca;
uniform vec3 palp_e1 : source_color; uniform vec3 palp_e2 : source_color;
uniform vec3 palp_d1 : source_color; uniform vec3 palp_d2 : source_color;
// rosto agora
uniform vec2 fecha = vec2(0.0); // pálpebra de cada olho: 0 aberta, 1 fechada
uniform vec4 olhar = vec4(0.0); // desvio da íris de cada olho, -1 a 1
uniform float arregala = 0.0;
uniform vec4 sobranc = vec4(0.0); // altura e inclinação (positivo = brava) de cada lado
uniform float sorriso = 0.0;
uniform vec2 abre = vec2(0.0, 1.0); // boca: abertura e largura
uniform float rolar = 0.0; // giro das rodas da cadeira
uniform mat4 quadril; uniform mat4 quadril_inv;
uniform mat4 cabeca; uniform mat4 cabeca_inv;
uniform float pele_funda = 0.0; // brilho por baixo da pele, só no Alto
uniform vec3 contorno : source_color = vec3(1.0);

void vertex() {
	if (UV2.y > 0.5) { // roda: gira em torno do próprio eixo, mesmo com a cadeira tombada
		vec3 p = (quadril_inv * vec4(VERTEX, 1.0)).xyz, n = mat3(quadril_inv) * NORMAL;
		vec2 c = vec2(UV2.x, UV2.y - 2.0);
		float s = sin(rolar), k = cos(rolar);
		vec2 d = p.yz - c;
		p.yz = c + vec2(d.x * k - d.y * s, d.x * s + d.y * k);
		n.yz = vec2(n.y * k - n.z * s, n.y * s + n.z * k);
		VERTEX = (quadril * vec4(p, 1.0)).xyz;
		NORMAL = mat3(quadril) * n;
	}
	if (longo > 0.5 && COLOR.r > 0.002) { // a base do cabelo comprido vai junto com as mechas
		vec3 p = (cabeca_inv * vec4(VERTEX, 1.0)).xyz;
		VERTEX = (cabeca * vec4(balanco(p, COLOR.r, 0.5), 1.0)).xyz;
	}
}

// devolve cor da pálpebra e quanto ela cobre
vec4 palpebra(vec2 d, float f, vec3 c1, vec3 c2, float lado, out float fio) {
	fio = 0.0;
	float r = length(d * vec2(0.90, 0.94));
	float dentro = 1.0 - smoothstep(1.02, 1.16, r);
	if (f < 0.02 || dentro <= 0.0) return vec4(0.0);
	float arco = sqrt(max(0.0, 1.0 - min(d.x * d.x * 0.82, 1.0)));
	float cima = mix(-1.10, 0.46, f) * arco + 0.10 * f * d.x * lado; // borda da pálpebra de cima
	float baixo = mix(1.20, cima / max(arco, 0.05), smoothstep(0.55, 1.0, f)) * arco;
	float a = fwidth(d.y) * 1.2 + 0.01;
	float cobre = max(smoothstep(a, -a, d.y - cima), smoothstep(-a, a, d.y - baixo));
	vec3 c = mix(c1, c2, smoothstep(-0.9, 0.9, d.y));
	c *= 1.0 - 0.16 * smoothstep(0.42, 0.0, abs(d.y - cima)) * step(d.y, cima); // volume perto da borda
	c *= 1.0 - 0.14 * smoothstep(0.10, 0.0, abs(d.y + 0.78 * arco)) * (1.0 - f * 0.5); // dobra
	float grosso = 0.060 + 0.050 * smoothstep(0.2, 1.0, d.x * lado);
	fio = smoothstep(grosso + a, grosso - a, abs(d.y - cima - 0.02)) * (1.0 - smoothstep(0.96, 1.10, r)) * smoothstep(0.02, 0.10, f);
	return vec4(c, cobre * dentro);
}

void fragment() {
	vec2 dx = dFdx(UV), dy = dFdy(UV), uv = UV;
	vec4 palp = vec4(0.0);
	float fio = 0.0, dentro_boca = 0.0;
	vec3 cor_boca = vec3(0.0);
	float raio = olho_e.z;
	if (UV.x < 0.47 && UV.x > olho_e.x - raio * 2.4 && UV.x < olho_d.x + raio * 2.4 && UV.y > olho_e.y - raio * 3.6 && UV.y < boca.y + raio * 2.6) {
		bool esq = UV.x < (olho_e.x + olho_d.x) * 0.5;
		vec4 o = esq ? olho_e : olho_d;
		float lado = esq ? -1.0 : 1.0; // +1 aponta para fora do rosto
		vec2 d = (UV - o.xy) / o.zw;
		// sobrancelha: sobe, desce e inclina, levando a pele junto
		vec2 sb = esq ? sobranc.xy : sobranc.zw;
		vec2 q = (UV - vec2(o.x, o.y - raio * 1.72)) / (raio * vec2(1.75, 1.05));
		float w = exp(-dot(q, q) * 1.15) * smoothstep(-0.98, -1.62, d.y);
		uv.y += (sb.x + sb.y * d.x * lado * 0.55) * raio * 0.42 * w;
		// olho arregalado e olhar
		float r = length(d);
		uv = mix(uv, o.xy + (uv - o.xy) / (1.0 + 0.16 * arregala), 1.0 - smoothstep(0.8, 1.55, r));
		vec2 v = esq ? olhar.xy : olhar.zw;
		uv -= v * o.zw * vec2(0.27, 0.20) * (1.0 - smoothstep(0.52, 0.98, r));
		palp = palpebra(d, esq ? fecha.x : fecha.y, esq ? palp_e1 : palp_d1, esq ? palp_e2 : palp_d2, lado, fio);
		// boca
		vec2 b = (UV - boca.xy) / boca.z;
		float lon = exp(-dot(b * vec2(0.62, 0.95), b * vec2(0.62, 0.95)));
		uv.y += sorriso * (b.x * b.x - 0.28) * 0.20 * boca.z * lon;
		uv.x -= sorriso * b.x * 0.10 * boca.z * lon;
		if (abre.x > 0.01) {
			b.y += sorriso * (b.x * b.x - 0.28) * 0.20;
			float x = b.x / abre.y;
			float ar = sqrt(max(0.0, 1.0 - x * x));
			float meio = 0.10 * (1.0 - min(b.x * b.x, 1.0));
			float alto = abre.x * ar;
			float t0 = meio - alto * 0.30, t1 = meio + alto * 0.70;
			float a = fwidth(b.y) + 0.004;
			if (b.y < t0) uv.y += alto * 0.30 * boca.z * smoothstep(t0 - 0.55, t0, b.y);
			else uv.y -= alto * 0.70 * boca.z * smoothstep(t1 + 1.25, t1, max(b.y, t1));
			dentro_boca = smoothstep(-a, a, b.y - t0) * smoothstep(a, -a, b.y - t1) * step(abs(x), 1.0) * smoothstep(0.02, 0.07, alto);
			float h = (b.y - t0) / max(alto, 0.001);
			cor_boca = mix(vec3(0.085, 0.012, 0.018), vec3(0.030, 0.004, 0.008), ar);
			float lingua = smoothstep(0.05, -0.05, length(vec2(x * 0.95, (h - 1.02) * 1.25)) - 0.55);
			cor_boca = mix(cor_boca, vec3(0.52, 0.10, 0.11), lingua);
			float dente = smoothstep(a * 2.0, -a * 2.0, b.y - t0 - min(0.15, abre.x * 0.30) * ar * ar) * smoothstep(0.90, 0.80, abs(x));
			cor_boca = mix(cor_boca, vec3(0.82, 0.78, 0.72), dente);
		}
	}
	vec4 c = textureGrad(cor, uv, dx, dy);
	vec3 m = texture(orm, uv).rgb;
	float pele = clamp(1.0 - m.b * 2.0, 0.0, 1.0); // azul: 0 pele, 0,5 comum, 1 metal
	float novo = max(palp.a, fio);
	c.rgb = mix(c.rgb, palp.rgb, palp.a);
	c.rgb = mix(c.rgb, vec3(0.018, 0.011, 0.010), fio * 0.92);
	c.rgb = mix(c.rgb, cor_boca, dentro_boca);
	pele = mix(pele, 1.0, palp.a) * (1.0 - dentro_boca);
	float liso = max(novo, dentro_boca);
	ALBEDO = c.rgb * c.rgb * 0.18 + c.rgb * 0.82; // um pouco mais de profundidade nas sombras pintadas
	ALBEDO *= 0.86; // debaixo do refletor a pele não pode estourar
	NORMAL_MAP = texture(relevo, uv).rgb;
	NORMAL_MAP_DEPTH = 1.0 - liso;
	ROUGHNESS = mix(m.g, 0.5, liso);
	METALLIC = clamp(m.b * 2.0 - 1.0, 0.0, 1.0);
	SPECULAR = mix(ROUGHNESS < 0.3 ? 0.55 : 0.30, 0.42, pele);
	AO = mix(1.0, m.r, 0.85);
	AO_LIGHT_AFFECT = 0.35;
	SSS_STRENGTH = pele * pele_funda;
	BACKLIGHT = vec3(0.22, 0.07, 0.04) * pele;
	// contorno de luz de estúdio: separa o boneco do fundo escuro
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = ALBEDO * 0.035 + contorno * ALBEDO * f * 0.20;
}
