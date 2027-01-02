shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
// Peça de madeira recortada e pintada: dois tons, contorno à mão e borda de compensado. A cor vem do vértice; UV.x = distância da borda.
uniform vec3 claro : source_color = vec3(1.0);
uniform vec3 escuro : source_color = vec3(0.6);
uniform vec3 traco : source_color = vec3(0.1);
uniform int estampa = 0; // 1 bolinhas, 2 listras
varying vec3 l;
varying vec3 n;
void vertex() { l = VERTEX; n = NORMAL; }
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 45758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	float r = n2(l.xy * vec2(1.3, 6.0)) * 0.6 + n2(l.xy * vec2(5.0, 19.0)) * 0.4;
	vec3 c = mix(escuro, claro, clamp(UV.y + (r - 0.5) * 0.45, 0.0, 1.0));
	if (estampa == 1) c = mix(c, vec3(0.80, 0.10, 0.10), smoothstep(0.25, 0.22, length(fract(l.xy * 1.6) - 0.5)));
	if (estampa == 2) c = mix(c, vec3(0.16, 0.30, 0.62), step(0.5, fract(l.x * 1.3)));
	c = mix(c, traco, smoothstep(0.13, 0.08, UV.x + (r - 0.5) * 0.05) * 0.85);
	if (n.z < 0.5) c = vec3(0.48, 0.34, 0.20) * (0.7 + 0.5 * n2(l.xy * vec2(2.0, 30.0)));
	ALBEDO = c * (0.90 + r * 0.15);
	ROUGHNESS = 0.92;
}
