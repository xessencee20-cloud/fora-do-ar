shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Chão da prova: grama falsa dos lados, terra batida no meio de tanto todo mundo correr, e cal nas linhas.
uniform sampler2D sujeira : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float largada = 45.0;
uniform float chegada = -45.0;
uniform float meia = 15.5;
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float faixa(float z, float a, float l, float g) { return smoothstep(l, l - 0.035, abs(z - a)) * smoothstep(0.30, 0.48, g); }
void fragment() {
	vec2 p = w.xz;
	vec3 s = texture(sujeira, p * 0.035).rgb, s2 = texture(sujeira, p * 0.19).rgb, s3 = texture(sujeira, p * 0.9).rgb;
	float perto = 1.0 - smoothstep(10.0, 45.0, -VERTEX.z);
	float fio = n2(p * vec2(38.0, 17.0)) * 0.6 + n2(p * 61.0) * 0.4;
	fio = mix(0.5, fio, perto);
	// terra: dois tons, pedrinha, marca de pé
	vec3 te = mix(vec3(0.235, 0.125, 0.058), vec3(0.385, 0.225, 0.110), s.r * 0.7 + s2.g * 0.45 - 0.1);
	float pe = n2(p * vec2(3.1, 2.3) + 9.0);
	te *= 0.90 + 0.16 * smoothstep(0.35, 0.65, pe) + (s3.r - 0.5) * 0.22;
	float ped = smoothstep(0.80, 0.90, n2(p * 9.0)) * perto;
	te = mix(te, vec3(0.42, 0.34, 0.26), ped * 0.6);
	// grama de mentira, cortada em faixas
	float cor = step(0.5, fract(p.y / 12.0));
	vec3 gr = mix(vec3(0.060, 0.165, 0.022), vec3(0.095, 0.230, 0.032), cor) * (0.72 + fio * 0.62) * (0.85 + s.g * 0.35);
	gr = mix(gr, vec3(0.27, 0.25, 0.07), smoothstep(0.55, 0.85, s2.b) * 0.35);
	float trilha = smoothstep(0.85, 0.20, abs(p.x) / meia + (s.r - 0.5) * 0.9 + (s2.r - 0.5) * 0.45);
	trilha = max(trilha, smoothstep(5.0, 1.0, abs(p.y - largada) + (s2.g - 0.5) * 5.0) * 0.9 * step(abs(p.x), meia));
	float mi = smoothstep(0.40, 0.62, trilha + (fio - 0.5) * 0.55);
	vec3 c = mix(gr, te, mi);
	// cal
	float gasto = s2.r * 0.55 + s3.g * 0.45 + 0.12;
	float l = 0.0;
	float dentro = step(abs(p.x), meia);
	l = max(l, faixa(p.y, largada, 0.17, gasto + 0.15) * dentro);
	for (float z = -35.0; z < 45.0; z += 10.0) l = max(l, faixa(p.y, z, 0.05, gasto - 0.05) * dentro * 0.75);
	l = max(l, faixa(abs(p.x), meia, 0.08, gasto) * step(chegada, p.y) * step(p.y, largada));
	c = mix(c, vec3(0.70, 0.68, 0.62), l * 0.9);
	// chegada quadriculada
	float q = step(abs(p.y - chegada), 1.0) * dentro;
	float xd = mod(floor(p.x) + floor(p.y - chegada), 2.0);
	c = mix(c, mix(vec3(0.48, 0.022, 0.018), vec3(0.72, 0.69, 0.62), xd), q * smoothstep(0.22, 0.40, gasto + 0.05));
	ALBEDO = c;
	float rel = mix(fio, n2(p * 21.0) * 0.5 + pe * 0.5, mi);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	float hx = dFdx(rel), hy = dFdy(rel);
	vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx);
	float det = dot(dx, r1);
	vec3 gd = sign(det) * (hx * r1 + hy * r2);
	NORMAL = normalize(abs(det) * NORMAL - gd * 0.014 * perto);
	ROUGHNESS = mix(0.80, 0.95, mi);
	SPECULAR = 0.25;
	AO = mix(0.75 + 0.25 * fio, 1.0, mi);
	AO_LIGHT_AFFECT = 0.5;
}
