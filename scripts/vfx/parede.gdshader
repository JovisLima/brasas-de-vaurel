// Lodo que se ergue do chão numa peça só: coroa de respingo, parede empurrada, vagalhão que dobra a crista, jorro em pé.
// Malha _roda(96, 18) do vfx_malhas: UV.x ao longo; UV.y do pé da frente (0) à crista (0,5) e ao pé de trás (1). No jorro,
// do pé (0) à ponta (1). Só visual. Uso: vfx_malhas.coroa, vagalhao e jorro.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"

uniform bool em_pe = false;          // jorro
uniform float arco = 3.14159;        // rad de cada lado do rumo (PI = a volta inteira); 0 = frente reta
uniform vec2 largo = vec2(4.0, 5.0); // m de meia largura no começo e no fim (só na frente reta)
uniform float de = 0.6;              // m do pé da parede ao centro, ao nascer (no jorro: o raio)
uniform float ate = 1.6;             // e onde ela para
uniform float vel = 0.0;             // m/s; 0 = salta e freia em `abre` s
uniform float abre = 0.35;
uniform float alto = 2.5;            // m da parede esticada
uniform float grosso = 0.3;          // m de meia espessura no pé
uniform float sobe = 0.16;           // s
uniform float cai = 0.4;             // s em que começa a desabar
uniform float vida = 1.0;            // s em que já não sobra nada
uniform vec2 curva = vec2(0.2, 0.9); // rad que ela dobra do pé à crista: ao nascer e ao desabar (+ = para a frente)
uniform float dedos = 0.6;           // 0 crista lisa, 1 pontas soltas
uniform float n_dedos = 14.0;
uniform float raiz = 0.35;           // de que altura (0–1) em diante os dedos se separam
uniform float cauda = 0.2;           // rampa de trás, em alturas
uniform float recua = 0.0;           // m que as beiras ficam para trás do meio
uniform float calor = 0.4;
uniform float semente = 0.0;

varying vec2 v_uv;
varying float v_k;       // 0 pé, 1 crista
varying float v_fora;    // 1 lado da frente, 0 de trás

float dedo(float u) {
	// larguras bem desiguais: igual demais vira pétala de flor
	float x = u * n_dedos + 0.62 * sin(TAU * u * 2.0 + semente * 20.0) + 0.42 * sin(TAU * u * 5.0 + semente * 33.0) + 0.24 * sin(TAU * u * 9.0 + semente * 51.0);
	float f = sin(3.14159 * fract(x));
	float q = acaso(mod(floor(x), n_dedos) + semente * 31.0);
	return f * sqrt(f) * mix(0.25, 1.25, q * q);
}

// quanto da altura já subiu e ainda não caiu; cada trecho no seu tempo
float folego(float u, out float queda) {
	float ti = max(0.0, t - 0.05 * (0.5 + 0.5 * sin(TAU * u * 3.0 + semente * 11.0)));
	queda = clamp((ti - cai) / max(vida - cai, 0.01), 0.0, 1.0);
	return mola(ti / sobe) * (1.0 - queda * queda);
}

vec3 parede(float u, float v) {
	float lado = v < 0.5 ? 1.0 : -1.0;
	float kv = 1.0 - abs(v * 2.0 - 1.0);
	float k = kv;
	float queda;
	float f = folego(u, queda);
	float ponta = arco < 3.1 ? sqrt(smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.82, u)) : 1.0;
	float l = alto * f * mix(0.2, 1.0, ponta);
	float d = dedo(u) * dedos;
	k += (d - 0.5 * dedos) * smoothstep(raiz, 1.0, k);  // só a crista se parte em dedos: o corpo da onda segue inteiro
	float curso = vel > 0.0 ? clamp(t * vel / max(abs(ate - de), 0.01), 0.0, 1.0) : sai(t / abre);
	float frente = mix(de, ate, curso) - (1.0 - ponta) * recua;
	float th = mix(curva.x, curva.y, smoothstep(sobe, vida, t)) + 0.16 * sin(TAU * u * 4.0 + semente * 17.0) * dedos;
	float a = th * k;
	float r = l / (abs(th) < 0.02 ? 0.02 : th);
	vec2 c = vec2(r * (1.0 - cos(a)), r * sin(a));
	float voltas = max(1.0, floor(n_dedos * 0.25 + 0.5));
	float caroco = textureLod(ruidos, vec2(u * voltas + semente, k * l * 0.05 - t * 0.22), 3.0).b - 0.5;
	// a gota que se junta na ponta de cada dedo
	float gota = exp(-pow((kv - 0.88) / 0.1, 2.0)) * d;
	float w = grosso * (mix(1.0, 0.24, pow(kv, 0.6)) + 0.9 * pow(1.0 - kv, 5.0) + caroco * 0.9 * (1.0 - 0.7 * kv) + 0.4 * gota);
	w *= sqrt(max(0.0, 1.0 - pow(kv, 9.0))) * clamp(f * 1.7, 0.0, 1.0);
	c += vec2(cos(a), -sin(a)) * lado * w;
	c.x -= lado < 0.0 ? cauda * l * (1.0 - kv) * (1.0 - kv) : 0.0;
	c.y = max(c.y, 0.0) - 0.12;
	if (arco < 0.01) {
		return vec3(frente + c.x, c.y, (u * 2.0 - 1.0) * mix(largo.x, largo.y, curso));
	}
	float ang = (u * 2.0 - 1.0) * arco;
	return vec3(cos(ang), 0.0, sin(ang)) * max(frente + c.x, 0.02) + vec3(0.0, c.y, 0.0);
}

vec3 jorro(float u, float v) {
	float queda;
	float f = folego(0.0, queda);
	float h = alto * f;
	// largo no pé, fino no meio, e a cabeça que se abre conforme perde força
	float perfil = mix(1.9, 0.72, smoothstep(0.0, 0.26, v)) + smoothstep(0.55, 0.88, v) * (0.2 + 0.9 * smoothstep(sobe * 0.6, vida, t));
	perfil *= sqrt(max(0.0, 1.0 - pow(v, 4.0)));
	float caroco = textureLod(ruidos, vec2(u + semente, v * h * 0.05 - t * 0.9), 3.0).b - 0.5;
	float r = de * (perfil + caroco * 0.95 * smoothstep(0.02, 0.2, v)) * mix(1.0, 0.55, queda * smoothstep(0.0, 0.5, v)) * clamp(t / 0.05, 0.0, 1.0);
	float ang = u * TAU;
	vec2 bambo = vec2(sin(t * 6.0 + v * 4.0 + semente * 9.0), cos(t * 5.1 + v * 3.4)) * de * 0.28 * v;
	return vec3(cos(ang) * max(r, 0.0) + bambo.x, h * v - 0.12, sin(ang) * max(r, 0.0) + bambo.y);
}

vec3 lugar(float u, float v) {
	return em_pe ? jorro(u, v) : parede(u, v);
}

void vertex() {
	const vec2 e = vec2(0.012, 0.03);
	vec3 p = lugar(UV.x, UV.y);
	vec3 du = lugar(UV.x + e.x, UV.y) - lugar(UV.x - e.x, UV.y);
	vec3 dv = lugar(UV.x, min(UV.y + e.y, 1.0)) - lugar(UV.x, max(UV.y - e.y, 0.0));
	vec3 n = cross(dv, du);
	NORMAL = length(n) > 1e-6 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	float no = MODEL_MATRIX[3].y;
	vec2 m = (MODEL_MATRIX * vec4(p, 1.0)).xz;
	VERTEX = p + vec3(0.0, chao_em(m, no) - no, 0.0);
	v_k = em_pe ? UV.y : 1.0 - abs(UV.y * 2.0 - 1.0);
	v_fora = em_pe ? 1.0 : 1.0 - smoothstep(0.47, 0.53, UV.y);
	float volta = em_pe ? TAU * de * 1.2 : arco < 0.01 ? largo.y * 2.0 : 2.0 * arco * max(de, ate);
	// medida inteira no período da textura: a volta fecha sem emenda
	v_uv = vec2(UV.x * max(1.0, floor(volta * 0.12 + 0.5)) / 0.12, p.y - t * (em_pe ? 9.0 : 3.0));
}

void fragment() {
	vec3 alb;
	vec3 emi;
	float fino = smoothstep(0.55, 1.0, v_k);
	float relevo = lodo(v_uv, fino, calor * exp(-t * 3.0) * (1.0 - v_k) * (1.0 - v_k) * (1.4 - v_fora), alb, emi);
	// desaba rasgando da crista para baixo, em gotas
	float rasga = smoothstep(cai + 0.35 * (vida - cai), vida, t);
	if (texture(ruidos, v_uv * vec2(0.36, 0.3) + semente).b < rasga * 1.2 * smoothstep(0.0, 0.8, v_k) - 0.05) {
		discard;
	}
	alb *= mix(0.55, 1.0, smoothstep(0.0, 0.35, v_k)) * mix(0.68, 1.0, v_fora);
	NORMAL = dobra(normalize(NORMAL), VERTEX, relevo, 0.16);
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = 0.74;
	SPECULAR = 0.28;
}
