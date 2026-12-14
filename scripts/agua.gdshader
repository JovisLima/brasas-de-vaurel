// Água dos lagos: duas camadas de ondinhas andando em direções diferentes, um pouco de brilho
// do céu no ângulo raso e cor mais escura no fundo do meio. Pintada: pinceladas compridas de tom,
// luz em poucos degraus e acabamento fosco (antes era um espelho liso que mostrava as facetas).
shader_type spatial;
render_mode cull_disabled, depth_draw_always;

uniform vec3 raso : source_color = vec3(0.32, 0.55, 0.6);
uniform vec3 fundo : source_color = vec3(0.14, 0.3, 0.42);
uniform vec3 brilho_ceu : source_color = vec3(0.85, 0.88, 0.9);
// quanto o céu claro clareia a água no ângulo raso, o metálico e a opacidade (o mar usa valores próprios)
uniform float reflexo = 0.55;
uniform float metalico = 0.2;
uniform float opaco = 0.86;

varying vec3 mundo;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float onda(vec2 p) {
	return sin(p.x) * cos(p.y * 0.8) + 0.5 * sin(p.x * 1.7 + p.y * 1.3);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += 0.03 * sin(TIME * 1.3 + mundo.x * 0.6 + mundo.z * 0.4);
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	float e = 0.15;
	vec2 a = p * 1.1 + vec2(t * 0.6, t * 0.35);
	vec2 b = p * 1.9 + vec2(-t * 0.4, t * 0.7);
	float h = onda(a) + 0.6 * onda(b);
	float hx = onda(a + vec2(e, 0.0)) + 0.6 * onda(b + vec2(e, 0.0));
	float hz = onda(a + vec2(0.0, e)) + 0.6 * onda(b + vec2(0.0, e));
	vec3 n = normalize(vec3(-(hx - h) * 0.35, 1.0, -(hz - h) * 0.35));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// pinceladas: manchas compridas no sentido do vento, em poucos degraus de tom
	vec2 q = vec2(p.x * 0.18 + p.y * 0.05, p.y * 0.55 - p.x * 0.12) + vec2(t * 0.03, 0.0);
	float pin = ruido(q * 1.6) * 0.65 + ruido(q * 4.1 + 3.7) * 0.35;
	pin = floor(pin * 4.0) / 4.0;
	vec3 cor = mix(fundo, raso, 0.3 + 0.35 * pin + 0.05 * h);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	cor = mix(cor, brilho_ceu, floor(fres * reflexo * 4.0) / 4.0);
	// risquinhos claros de luz na superfície
	float risco = smoothstep(0.86, 0.95, ruido(vec2(p.x * 0.9 + t * 0.2, p.y * 3.2)));
	cor = mix(cor, brilho_ceu, risco * 0.35);
	ALBEDO = cor;
	ROUGHNESS = 0.45;
	METALLIC = metalico * 0.3;
	SPECULAR = 0.3;
	ALPHA = opaco;
}
