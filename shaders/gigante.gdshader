shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// O Vovô. A estampa é calculada no espaço do próprio objeto, então não precisa de textura nem de desdobrar a malha.
uniform int tipo = 0; // 0 pele, 1 camisa xadrez, 2 jeans, 3 couro, 4 metal, 5 cueca, 6 remendo, 7 chinelo, 8 tira, 9 boca, 10 olho
uniform vec3 origem = vec3(0.0); // onde o eixo da peça fica no corpo inteiro
uniform vec2 olhar = vec2(0.0);
uniform float aceso = 0.0; // olhos brilhando quando vira
varying vec3 p;
varying vec3 n;

void vertex() { p = VERTEX + origem; n = NORMAL; }

float h(vec3 q) { return fract(sin(dot(q, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float ruido(vec3 q) {
	vec3 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float mancha(vec3 q, vec3 c, float r) { return smoothstep(r, r * 0.25, length(q - c)); }

void fragment() {
	vec3 c = vec3(0.5);
	float asp = 0.7, metal = 0.0, esp = 0.35, luz = 0.0;
	float gr = ruido(p * 3.0) * 0.6 + ruido(p * 9.0) * 0.4;
	float ao = COLOR.r;
	vec3 a = abs(n);
	if (tipo == 0) {
		c = vec3(0.72, 0.38, 0.255) * mix(0.88, 1.08, gr);
		float verm = mancha(p, vec3(0.0, 7.22, 2.25), 0.75) + 0.8 * (mancha(p, vec3(1.0, 7.1, 1.5), 0.75) + mancha(p, vec3(-1.0, 7.1, 1.5), 0.75)) + 0.5 * (mancha(p, vec3(1.9, 7.4, 0.0), 0.6) + mancha(p, vec3(-1.9, 7.4, 0.0), 0.6));
		c = mix(c, vec3(0.78, 0.25, 0.19), clamp(verm, 0.0, 1.0) * 0.75 * step(5.0, p.y));
		c = mix(c, c * vec3(0.72, 0.52, 0.42), smoothstep(0.62, 0.78, ruido(p * 5.0 + 7.0)) * 0.35 * step(8.2, p.y)); // pintas da careca
		asp = mix(0.50, 0.30, smoothstep(8.6, 9.2, p.y)); // careca lustrosa
		esp = 0.45;
	} else if (tipo == 1) {
		float u = a.x > a.z ? p.z : p.x;
		vec2 q = vec2(u, p.y) * 1.15;
		float fx = smoothstep(0.02, 0.0, abs(fract(q.x) - 0.5) - 0.25), fy = smoothstep(0.02, 0.0, abs(fract(q.y) - 0.5) - 0.25);
		c = mix(vec3(0.52, 0.040, 0.030), vec3(0.055, 0.045, 0.06), (fx + fy) * 0.44);
		float l = max(smoothstep(0.035, 0.02, abs(fract(q.x + 0.5) - 0.5)), smoothstep(0.035, 0.02, abs(fract(q.y + 0.5) - 0.5)));
		c = mix(c, vec3(0.80, 0.68, 0.42), l * 0.75);
		c *= 0.82 + 0.3 * gr;
		asp = 0.92;
	} else if (tipo == 2) {
		float t = sin((p.x + p.y) * 60.0) * sin((p.x - p.y) * 60.0);
		c = vec3(0.06, 0.105, 0.22) * (0.85 + 0.12 * t) * mix(0.7, 1.45, smoothstep(0.35, 0.75, gr));
		asp = 0.9;
	} else if (tipo == 3) { c = vec3(0.20, 0.095, 0.045) * (0.7 + gr * 0.6); asp = 0.45; }
	else if (tipo == 4) { c = vec3(0.80, 0.62, 0.28); metal = 1.0; asp = 0.32; }
	else if (tipo == 5) {
		float u = a.x > a.z ? p.z : p.x;
		vec2 q = vec2(u * 2.4, p.y * 2.4 + step(1.0, mod(floor(u * 2.4), 2.0)) * 0.5);
		c = mix(vec3(0.86, 0.84, 0.78), vec3(0.80, 0.10, 0.12), smoothstep(0.24, 0.20, length(fract(q) - 0.5)));
		asp = 0.95;
	} else if (tipo == 6) {
		c = mix(vec3(0.75, 0.50, 0.12), vec3(0.88, 0.70, 0.30), step(0.5, fract((p.x + p.y) * 2.2))) * (0.8 + gr * 0.3);
		asp = 0.95;
	} else if (tipo == 7) { c = vec3(0.10, 0.26, 0.62) * (0.8 + gr * 0.3); asp = 0.75; }
	else if (tipo == 8) { c = vec3(0.90, 0.86, 0.74); asp = 0.6; }
	else if (tipo == 9) { c = vec3(0.10, 0.015, 0.02); asp = 0.4; }
	else if (tipo == 10) {
		vec3 d = normalize(n);
		vec2 e = d.xy - olhar * vec2(0.45, 0.35);
		float r = length(e) + step(d.z, 0.0) * 9.0;
		c = vec3(0.86, 0.82, 0.76);
		c = mix(c, vec3(0.75, 0.28, 0.20), smoothstep(0.55, 1.0, length(d.xy)) * 0.35);
		vec3 iris = mix(vec3(0.16, 0.34, 0.42), vec3(0.95, 0.10, 0.04), aceso);
		c = mix(c, iris, smoothstep(0.47, 0.43, r));
		c = mix(c, vec3(0.01), smoothstep(0.25, 0.21, r));
		luz = smoothstep(0.47, 0.43, r) * smoothstep(0.20, 0.26, r) * aceso;
		c += vec3(0.9) * smoothstep(0.10, 0.07, length(d.xy - olhar * vec2(0.45, 0.35) - vec2(0.16, 0.18)));
		asp = 0.08;
		esp = 0.6;
	}
	ALBEDO = c * mix(0.45, 1.0, ao);
	ROUGHNESS = asp;
	METALLIC = metal;
	SPECULAR = esp;
	AO = ao;
	AO_LIGHT_AFFECT = 0.4;
	if (tipo == 0) BACKLIGHT = vec3(0.18, 0.05, 0.03);
	EMISSION = vec3(1.0, 0.12, 0.05) * luz * 2.5 + ALBEDO * 0.03;
}
