shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_back;
// Paredão de estúdio pintado à mão: céu, nuvens de desenho, serras e roça, com emenda, escorrido e compensado aparecendo.
uniform sampler2D sujeira : filter_linear_mipmap, repeat_enable;
uniform sampler2D madeira : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float alto = 30.0;
varying vec3 w;
varying vec3 nm;

void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; nm = mat3(MODEL_MATRIX) * NORMAL; }

float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
float serra(float u, float s, float a, float b) { return a + b * (sin(u * 0.045 * s + s * 3.0) + 0.5 * sin(u * 0.11 * s + s) + 0.18 * sin(u * 0.31 * s)); }

// nuvem de bolas: devolve (dentro, sombra)
vec2 nuvem(vec2 p, vec2 cel, float semente) {
	vec2 id = floor(p / cel);
	vec2 r = vec2(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = id + vec2(float(k) - step(fract(p.x / cel.x), 0.5) , 0.0);
		float s = h(q + semente);
		if (s < 0.35) continue;
		vec2 c = (q + vec2(0.5 + (h(q + 3.1) - 0.5) * 0.4, 0.5 + (h(q + 7.7) - 0.5) * 0.35)) * cel;
		float t = mix(0.7, 1.3, h(q + 9.0));
		float d = 9.0, e = 9.0;
		for (int i = 0; i < 6; i++) {
			float fi = float(i) - 2.5;
			vec2 o = vec2(fi * 1.45 * t, (1.0 - fi * fi * 0.12) * 0.9 * t * (0.6 + 0.7 * h(q + float(i))));
			float ra = (1.9 - abs(fi) * 0.32) * t;
			d = min(d, length(p - c - o) - ra);
			e = min(e, length(p - c - o - vec2(-0.45, 0.55) * t) - ra);
		}
		d = max(d, (c.y - 0.3 * t) - p.y);
		if (d < 0.0) r = vec2(1.0, smoothstep(-0.1, 0.15, e));
	}
	return r;
}

void fragment() {
	float u = abs(nm.x) > 0.5 ? w.z * sign(nm.x) : -w.x * sign(nm.z) + 170.0;
	float y = w.y;
	vec2 p = vec2(u, y);
	float risco = n2(vec2(u * 0.9, y * 7.0)) * 0.6 + n2(vec2(u * 3.0, y * 22.0)) * 0.4; // pincelada deitada
	vec3 c = mix(vec3(0.72, 0.84, 0.86), vec3(0.16, 0.42, 0.72), smoothstep(6.0, 27.0, y + risco * 2.5));
	c = mix(c, vec3(0.97, 0.80, 0.58), (1.0 - smoothstep(4.0, 11.5, y + risco * 1.5)) * 0.65);
	vec2 v = nuvem(p + vec2(0.0, -12.0) + (risco - 0.5) * 0.25, vec2(17.0, 8.5), 2.0);
	c = mix(c, mix(vec3(0.97, 0.95, 0.90), vec3(0.66, 0.76, 0.84), v.y), v.x * step(12.0, y));
	float bo = (risco - 0.5) * 0.30;
	float a1 = serra(u, 1.0, 7.4, 1.7), a2 = serra(u + 40.0, 1.7, 5.0, 1.1), a3 = serra(u, 2.9, 3.0, 0.45);
	c = mix(c, vec3(0.36, 0.55, 0.58) * (0.94 + risco * 0.14), step(y + bo, a1));
	c = mix(c, vec3(0.30, 0.50, 0.32) * (0.90 + risco * 0.22), step(y + bo, a2));
	// árvores redondas na segunda serra
	float cu = floor(u / 3.1);
	vec2 ar = vec2((cu + 0.5 + (h(vec2(cu, 1.0)) - 0.5) * 0.7) * 3.1, 0.0);
	ar.y = serra(ar.x + 40.0, 1.7, 5.0, 1.1) + 0.25;
	float rd = length((p - ar) * vec2(1.0, 0.85)) - mix(0.5, 1.15, h(vec2(cu, 5.0)));
	if (h(vec2(cu, 8.0)) > 0.35 && y > a3 - 0.2) c = mix(c, mix(vec3(0.16, 0.36, 0.20), vec3(0.34, 0.54, 0.26), smoothstep(-0.2, 0.5, dot(p - ar, vec2(-0.5, 0.8)))), step(rd + bo, 0.0));
	// roça dourada
	vec3 tr = mix(vec3(0.80, 0.58, 0.20), vec3(0.93, 0.76, 0.36), n2(vec2(u * 9.0, y * 1.2)));
	tr *= 0.82 + 0.18 * smoothstep(0.0, 3.0, y);
	c = mix(c, tr, step(y + bo + n2(vec2(u * 12.0, 1.0)) * 0.35, a3));
	// obra: placas de 4 x 5 m, massa na emenda, parafuso, infiltração e lascas
	vec3 s = texture(sujeira, p * 0.045).rgb;
	vec3 s2 = texture(sujeira, p * 0.22).rgb;
	vec2 pl = vec2(fract(u / 4.0) * 4.0, fract(y / 5.0) * 5.0);
	vec2 b = min(pl, vec2(4.0, 5.0) - pl);
	float em = min(b.x, b.y);
	c *= 0.94 + 0.08 * h(floor(vec2(u / 4.0, y / 5.0)));
	c = mix(c, c * 0.42, smoothstep(0.035, 0.012, em));
	c = mix(c, c * 1.10, smoothstep(0.16, 0.05, em) * step(0.035, em) * 0.6);
	float esc = smoothstep(0.50, 0.95, s.b) * (0.4 + 0.6 * smoothstep(8.0, 30.0, y)) + smoothstep(1.4, 0.0, y) * 0.5;
	c = mix(c, c * vec3(0.55, 0.46, 0.34), clamp(esc, 0.0, 1.0) * 0.42);
	float las = smoothstep(0.80, 0.84, s2.r * 0.6 + s.g * 0.42 + smoothstep(0.35, 0.0, em) * 0.13);
	c = mix(c, texture(madeira, p * 0.22).rgb * vec3(1.15, 1.0, 0.80) + 0.10, las * 0.9);
	ALBEDO = pow(c, vec3(1.85)) * (0.9 + risco * 0.12);
	ROUGHNESS = 0.95;
}
