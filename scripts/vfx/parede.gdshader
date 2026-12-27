// Lodo que se ergue do chão numa peça só: coroa de respingo, parede empurrada, vagalhão que dobra a crista, jorro em pé.
// O corte é fechado: frente côncava, lábio que dobra e se estica em línguas desiguais, costas em rampa. Desaba murchando.
// Malha _roda(n, m) do vfx_malhas: UV.x ao longo; UV.y do pé da frente (0) ao lábio (0,5) e ao pé de trás (1). No jorro,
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
uniform float alto = 2.5;            // m
uniform float sobe = 0.16;           // s
uniform float cai = 0.4;             // s em que começa a desabar
uniform float vida = 1.0;            // s em que já não sobra nada
uniform vec2 curva = vec2(0.2, 0.9); // quanto o lábio dobra, ao nascer e ao desabar: 0 em pé, 1 enrolado (negativo: para trás)
uniform float linguas = 0.6;         // alturas que as línguas do lábio se esticam
uniform float largura = 0.8;         // m entre uma língua e outra
uniform float beira = 0.06;          // meia grossura do rolo da beira, em alturas
uniform float varia = 0.5;           // 0 crista reta, 1 trechos bem mais altos que outros
uniform float cauda = 0.4;           // rampa de trás, em alturas
uniform vec2 tomba = vec2(0.0);      // m que a ponta do jorro pende
uniform float recua = 0.0;           // m que as beiras ficam para trás do meio
uniform float calor = 0.4;
uniform float semente = 0.0;

varying vec2 v_uv;       // m ao longo (casas inteiras) e m de altura
varying float v_volta;   // casas de 1 m na volta
varying float v_k;       // altura: 0 pé, 1 crista
varying float v_labio;   // 1 na ponta do lábio
varying float v_fora;    // 1 lado da frente, 0 de trás

// quanto da altura já subiu e ainda não caiu; cada trecho no seu tempo
float folego(float u, out float queda) {
	float ti = max(0.0, t - 0.05 * (0.5 + 0.5 * sin(TAU * u * 3.0 + semente * 11.0)));
	queda = clamp((ti - cai) / max(vida - cai, 0.01), 0.0, 1.0);
	return mola(ti / sobe) * (1.0 - queda * queda);
}

float casas() {
	float m = em_pe ? TAU * de * 1.2 : arco < 0.01 ? largo.y * 2.0 : 2.0 * arco * mix(de, ate, 0.75);
	return max(2.0, floor(m * 0.5 + 0.5) * 2.0);  // par: o lodo liga metade delas
}

// Uma língua por casa, cada uma de um tamanho, com o vão entre elas sempre aberto e o espaço sem regra.
float lingua_em(float u, float n) {
	float volta = max(3.0, floor(n / largura + 0.5));
	float x = u * volta + 0.7 * (liso(vec2(u * volta, semente * 60.0), volta) - 0.5) + 0.07 * volta * sin(TAU * u * 2.0 + semente * 20.0);
	float q = acaso(mod(floor(x), volta) * 0.37 + semente * 31.0);
	float w = min(abs(fract(x) * 2.0 - 1.0) * (1.12 + 0.5 * q), 1.0);
	return sqrt(1.0 - w * w) * mix(0.08, 1.3, q * q);
}

vec2 bezier(vec2 a, vec2 b, vec2 c, vec2 d, float s) {
	float q = 1.0 - s;
	return a * q * q * q + b * 3.0 * q * q * s + c * 3.0 * q * s * s + d * s * s * s;
}

vec3 parede(float u, float v) {
	float queda;
	float f = folego(u, queda);
	float n = casas();
	float ponta = arco < 3.1 ? sqrt(smoothstep(0.0, 0.18, u) * smoothstep(1.0, 0.82, u)) : 1.0;
	float l = alto * f * ponta * mix(1.0, 0.35 + 1.3 * liso(vec2(u * n * 0.5, semente * 50.0), n * 0.5), varia);
	// a onda que corre só fecha no fim do caminho, um trecho antes do outro; a que salta já nasce dobrando
	float dobrou = smoothstep(sobe, vida, vel > 0.0 ? t + 0.16 * sin(TAU * u * 1.5 + semente * 7.0) : t);
	float c = max(0.0, mix(abs(curva.x), abs(curva.y), vel > 0.0 ? dobrou * dobrou : dobrou) + 0.2 * (liso(vec2(u * n, semente * 31.0), n) - 0.5));
	float lingua = lingua_em(u, n) * linguas * (0.4 + 0.8 * min(t / cai, 1.4));
	vec2 miolo = vec2(-0.16 + 0.12 * c, 0.84 + 0.18 * c);
	vec2 labio = vec2(0.1 + 0.8 * c, 1.0 - 0.5 * c * c);
	vec2 sai_para = normalize(labio - miolo);
	labio += sai_para * lingua;
	labio.y -= 0.4 * c * lingua * lingua;
	float achata = 1.0 + 0.7 * queda;  // o pé se espalha enquanto ela murcha
	vec2 p;
	if (v < 0.5) {
		p = bezier(vec2(0.34 * achata, 0.0), vec2(-0.26, 0.02), miolo, labio, v * 2.0);
	} else {
		float s = v * 2.0 - 1.0;
		p = bezier(labio, vec2(0.02 + 0.34 * c, 1.16 + 0.06 * c), vec2(-0.2 - 0.5 * cauda, 0.72), vec2((-0.25 - cauda) * achata, 0.0), s);
		// pregas do lodo que vem se amontoando
		p.y += 0.05 * min(1.0, cauda) * sin(s * 15.0 + t * 7.0) * smoothstep(0.2, 0.5, s) * smoothstep(1.0, 0.75, s);
	}
	// a beira do lodo é um rolo gordo, e não um corte
	float d = min(abs(v * 2.0 - 1.0) / 0.34, 1.0);
	p += vec2(sai_para.y, -sai_para.x) * (v < 0.5 ? 1.0 : -1.0) * beira * sqrt(d * (2.0 - d)) * (1.0 - 0.75 * smoothstep(0.35, 1.0, d));
	// gomos que sobem com o lodo
	float gomo = liso(vec2(u * n + semente * 9.0, p.y * l * 0.6 - t * 1.6), n) ;
	p += vec2(0.2 * (v < 0.5 ? 1.0 : -1.0), 0.1) * gomo * smoothstep(0.0, 0.3, p.y) * d;
	p *= l * vec2(curva.y < 0.0 ? -1.0 : 1.0, 1.0);
	p.y -= 0.12;
	float curso = vel > 0.0 ? clamp(t * vel / max(abs(ate - de), 0.01), 0.0, 1.0) : sai(t / abre);
	float frente = mix(de, ate, curso) - (1.0 - ponta) * recua;
	if (arco < 0.01) {
		return vec3(frente + p.x, p.y, (u * 2.0 - 1.0) * mix(largo.x, largo.y, curso));
	}
	float ang = (u * 2.0 - 1.0) * arco;
	return vec3(cos(ang), 0.0, sin(ang)) * max(frente + p.x, 0.02) + vec3(0.0, p.y, 0.0);
}

vec3 jorro(float u, float v) {
	float queda;
	float f = folego(0.0, queda);
	v = 1.0 - pow(1.0 - v, 1.7);  // mais anéis perto da cabeça, que é redonda
	float ang = u * TAU;
	float h = alto * f;
	// largo no pé, fino no meio, e a cabeça que incha conforme perde força
	float perfil = mix(1.9, 0.66, smoothstep(0.0, 0.3, v)) + smoothstep(0.42, 0.82, v) * (0.25 + 0.75 * smoothstep(sobe * 0.6, vida, t));
	perfil *= sqrt(max(0.0, 1.0 - pow(v, 8.0)));
	// caindo, o fio estrangula em gotas
	float conta = 0.5 + 0.5 * cos(TAU * (v * 2.6 + t * 1.4 + semente));
	perfil *= mix(1.0, 0.2 + 1.0 * conta, smoothstep(0.05, 0.7, queda) * smoothstep(0.08, 0.35, v));
	float n = casas();
	float gomo = liso(vec2(u * n * 0.5, v * h * 0.45 - t * 2.6 + semente * 40.0), n * 0.5) - 0.5;
	float r = max(0.0, de * perfil * (1.0 + gomo * 0.9 * smoothstep(0.02, 0.2, v)) * clamp(t / 0.05, 0.0, 1.0));
	vec2 eixo = tomba * v * v * (0.6 + 0.6 * smoothstep(0.0, vida, t))
			+ vec2(sin(t * 6.0 + v * 4.0 + semente * 9.0), cos(t * 5.1 + v * 3.4)) * de * 0.22 * v;
	return vec3(cos(ang) * r + eixo.x, h * v - 0.12, sin(ang) * r + eixo.y);
}

vec3 lugar(float u, float v) {
	return em_pe ? jorro(u, v) : parede(u, v);
}

void vertex() {
	const vec2 e = vec2(0.006, 0.03);
	// anéis juntos no lábio, onde a forma muda
	float v = em_pe ? UV.y : 0.5 + sign(UV.y - 0.5) * 0.5 * pow(abs(UV.y * 2.0 - 1.0), 1.35);
	vec3 p = lugar(UV.x, v);
	// de cada lado do lábio, só o seu lado
	float antes = em_pe || v <= 0.5 ? max(v - e.y, 0.0) : max(v - e.y, 0.5);
	float depois = em_pe || v > 0.5 ? min(v + e.y, 1.0) : min(v + e.y, 0.5);
	vec3 du = lugar(UV.x + e.x, v) - lugar(UV.x - e.x, v);
	vec3 dv = lugar(UV.x, depois) - lugar(UV.x, antes);
	vec3 n = cross(dv, du);  // dobrada para trás, a malha espelha e a Godot já vira a normal da face
	NORMAL = length(n) > 1e-6 ? normalize(n) : vec3(0.0, 1.0, 0.0);
	float no = MODEL_MATRIX[3].y;
	vec2 m = (MODEL_MATRIX * vec4(p, 1.0)).xz;
	VERTEX = p + vec3(0.0, chao_em(m, no) - no, 0.0);
	if (IN_SHADOW_PASS) {
		VERTEX -= NORMAL * 0.12;  // folha fina: sem isto, a sombra dela mesma salpica a face de cima
	}
	v_k = clamp((p.y + 0.12) / max(alto, 0.01), 0.0, 1.2);
	v_labio = em_pe ? smoothstep(0.7, 1.0, v) : 1.0 - smoothstep(0.0, 0.2, abs(v - 0.5));
	v_fora = em_pe ? 1.0 : 1.0 - smoothstep(0.47, 0.53, v);
	v_volta = casas();
	v_uv = vec2(UV.x * v_volta, v * alto * (em_pe ? 1.0 : 2.0 + cauda));
}

void fragment() {
	// perto do lábio, onde a frente e as costas se encostam, ele se rasga em renda
	float renda = 1.0;
	if (!em_pe && linguas > 0.0) {
		float casa = max(2.0, floor(v_volta / largura * 0.5 + 0.5)) * 2.0;
		renda = liso(vec2(UV.x * casa * 1.5, v_uv.y / largura * 1.1 - t * 2.0 + semente * 40.0), casa * 1.5) + 0.8 - v_labio * (0.95 + 0.8 * smoothstep(cai * 0.5, vida, t));
		if (renda < 0.0) {
			discard;
		}
	}
	vec3 alb;
	vec3 emi;
	float relevo = lodo(v_uv + vec2(0.0, -t * (em_pe ? 6.0 : 2.4) + semente * 20.0), v_volta, v_labio * 0.4, calor * exp(-t * 2.6) * (1.0 - min(v_k, 1.0)) * (1.0 - v_fora), alb, emi);
	alb *= mix(0.55, 1.0, smoothstep(0.0, 0.3, v_k)) * mix(1.0, 0.8, v_fora * (1.0 - v_labio));
	// o lábio fino deixa passar a brasa de dentro, e esfria
	emi += cor_luz * calor * brilho * 0.9 * exp(-t * 3.5) * v_labio * v_labio;
	NORMAL = dobra(dobra(normalize(NORMAL), VERTEX, relevo, 0.6), VERTEX, sqrt(clamp(renda / 0.35, 0.0, 1.0)), 0.12);
	ALBEDO = alb;
	EMISSION = emi + borda_fria(NORMAL, VIEW);
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
}
