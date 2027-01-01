// Balanço do cabelo: quatro lados da cabeça (frente, esquerda, trás, direita), cada um com uma mola no meio da mecha e outra na ponta.
// A raiz tem peso zero e nunca sai do lugar. Os valores vêm de Cabelo.gd, já no espaço da cabeça em repouso.
uniform vec3 mola[8];
uniform vec3 eixo = vec3(0.0, 1.13, 0.0);
uniform float longo = 0.0;

vec3 balanco(vec3 p, float flex, float fase) {
	if (flex <= 0.0) return p;
	vec3 d = p - eixo;
	vec2 h = normalize(d.xz + vec2(0.0001, 0.0));
	vec4 z = vec4(max(h.y, 0.0), max(h.x, 0.0), max(-h.y, 0.0), max(-h.x, 0.0));
	z *= z;
	vec3 meio = mola[0] * z.x + mola[1] * z.y + mola[2] * z.z + mola[3] * z.w;
	vec3 ponta = mola[4] * z.x + mola[5] * z.y + mola[6] * z.z + mola[7] * z.w;
	float f = min(flex, 1.25);
	vec3 o = mix(meio, ponta, clamp(f + (fase - 0.5) * 0.35, 0.0, 1.0)) * f;
	vec3 q = p + o;
	// cabelo comprido gira em torno da raiz em vez de esticar
	vec3 piv = vec3(p.x, max(eixo.y, p.y), p.z);
	float r = length(p - piv);
	if (longo > 0.5 && r > 0.01) q = piv + normalize(q - piv) * r;
	return q;
}
