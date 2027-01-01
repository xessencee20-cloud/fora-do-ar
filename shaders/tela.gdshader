shader_type spatial;
render_mode specular_schlick_ggx;
// Tela de tubo. No modo olho, todas as TVs mostram pedaços da mesma imagem: o rosto do apresentador.
uniform int modo = 0; // 0 olho, 1 chuvisco, 2 barras, 3 desligada
uniform vec2 centro = vec2(0.0, 3.0); // centro do olho no mundo (x, y)
uniform vec2 olhar = vec2(0.0); // para onde a pupila vai, -1 a 1
uniform vec4 palpebras = vec4(1.0, 1.0, 0.0, 0.0); // cima, baixo, inclinação (brava), riso
uniform float pupila = 1.0;
uniform vec3 onda = vec3(0.0, 0.0, 9.0); // onde começou e há quanto tempo: anel de chuvisco que corre pelas TVs
uniform vec3 cor : source_color = vec3(1.0, 0.16, 0.08);
uniform float semente = 0.0;
uniform float forca = 1.9;
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

vec3 olho(vec2 p) {
	// formas grandes e simples, para o rosto ser lido mesmo picado entre as telas
	p.y -= palpebras.w * 1.2;
	float arco = 1.0 - pow(abs(p.x) / 4.3, 2.0);
	float cima = 1.95 * arco * palpebras.x - palpebras.z * 0.85 * (1.0 - abs(p.x) / 4.3) * step(0.0, arco); // brava: o meio desce
	float baixo = -1.95 * arco * palpebras.y + (1.0 - palpebras.y) * 0.9 * arco;
	float dentro = smoothstep(0.0, 0.12, cima - p.y) * smoothstep(0.0, 0.12, p.y - baixo);
	float borda = (smoothstep(0.30, 0.0, abs(cima - p.y)) + smoothstep(0.24, 0.0, abs(p.y - baixo)) * 0.8) * step(abs(p.x), 4.4);
	vec2 q = p - vec2(olhar.x * 1.7, olhar.y * 0.5);
	float r = length(q), a = atan(q.y, q.x);
	float fibra = ruido(vec2(a * 12.0, r * 2.0 - TIME * 0.4));
	vec3 c = vec3(0.15, 0.155, 0.20) * (1.0 - 0.55 * smoothstep(1.4, 3.8, abs(p.x))); // branco apagado: quem brilha é a íris
	c = mix(c, cor * (0.95 + fibra * 0.75), smoothstep(1.95, 1.87, r));
	c = mix(c, vec3(1.0, 0.62, 0.18) * 1.1, smoothstep(0.34, 0.0, abs(r - 1.22 * pupila)) * (0.5 + fibra * 0.5));
	c = mix(c, vec3(0.0), smoothstep(1.04 * pupila, 1.04 * pupila - 0.06, r));
	c += vec3(1.3, 1.2, 1.1) * smoothstep(0.34, 0.25, length(q - vec2(-0.52, 0.58)));
	return mix(vec3(0.012, 0.004, 0.008), c, dentro) + cor * borda * 1.1;
}

void fragment() {
	float t = TIME + semente * 13.0;
	vec2 p = mundo.xy;
	// de vez em quando a imagem rasga para o lado
	float salto = step(0.965, h(vec2(floor(t * 3.0), semente))) * (h(vec2(floor(p.y * 24.0), floor(t * 20.0))) - 0.5) * 0.35;
	vec2 px = floor(vec2(p.x + salto, p.y) * 130.0) / 130.0;
	float chuva = h(px + fract(t * 7.13) * 61.0);
	vec3 c;
	if (modo == 0) {
		float ab = 0.018;
		c = vec3(olho(px - centro + vec2(ab, 0)).r, olho(px - centro).g, olho(px - centro - vec2(ab, 0)).b);
		float an = smoothstep(0.55, 0.0, abs(length(px - centro - onda.xy) - onda.z * 11.0)) * smoothstep(0.75, 0.2, onda.z);
		c = mix(c, vec3(chuva * 0.9 + 0.35) * vec3(1.0, 0.9, 0.8), an * 0.8);
		c = mix(c, vec3(chuva) * 0.6, 0.035 + 0.25 * step(0.97, h(vec2(floor(t * 2.0), semente + 3.0))));
	} else if (modo == 1) {
		float faixa = smoothstep(0.25, 0.0, abs(fract(p.y * 0.55 - t * 0.35) - 0.5));
		c = vec3(0.62, 0.72, 0.85) * (chuva * 0.75 + faixa * 0.18);
	} else if (modo == 2) {
		float k = floor(fract(p.x * 1.05 + 0.5) * 7.0);
		c = vec3(mod(floor((6.0 - k) / 2.0) , 2.0) , step(3.0, 6.0 - k), mod(6.0 - k, 2.0)) * 0.62 + 0.03;
		c = mix(c, vec3(chuva), 0.08);
	} else c = vec3(0.004);
	float linha = 0.72 + 0.28 * sin(p.y * 480.0);
	float rola = 1.0 - 0.14 * smoothstep(0.12, 0.0, abs(fract(p.y * 0.4 + t * 0.17) - 0.5));
	ALBEDO = vec3(0.012);
	ROUGHNESS = 0.07;
	SPECULAR = 0.6;
	EMISSION = c * linha * rola * forca;
}
