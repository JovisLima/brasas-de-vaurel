// Parede de água que corre para fora em roda (com vãos por onde dá para passar): sobe, joga o lábio de espuma para a
// frente e desaba no fim. A malha é uma grade u (volta) × v (0 na cauda, LABIO na beira de cima, 1 no pé da frente) e,
// na mesma malha, os respingos que pulam da crista (UV.y >= 2; sorteio em UV2). Só visual. Uso: vfx_elementos.onda.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float r0 = 3.0;          // m, onde a crista nasce
uniform float vel = 9.0;         // m/s
uniform float alcance = 18.0;    // m, onde ela desaba
uniform float altura = 2.6;      // m
uniform float grossa = 2.6;      // m, da crista até a cauda
uniform vec4 vaos = vec4(99.0);  // meio de cada vão (rad); 99 = não tem
uniform float meia = 0.4;        // meia abertura do vão (rad)
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(0.84, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.1, 0.52, 0.86);
uniform vec3 cor_borda : source_color = vec3(0.03, 0.15, 0.3);

const float TOPO = 0.45;   // v no alto da crista
const float LABIO = 0.64;  // v na ponta que cai para a frente

varying vec4 v_i;   // arco (m), v (ou 2 = respingo), altura relativa, quanto já desabou
varying float v_a;
varying vec3 v_n;
varying vec2 v_q;

float longe_do_vao(float a) {
	float d = 9.0;
	for (int i = 0; i < 4; i++) {
		if (vaos[i] < 50.0) {
			float q = abs(mod(a - vaos[i] + 3.14159, 6.28318) - 3.14159);
			d = min(d, q);
		}
	}
	return d;
}

// x = altura da parede (m), y = quanto o vão deixa aparecer
vec2 parede(float volta, float r, float cai) {
	float a = volta * 6.28318;
	float vao = smoothstep(meia, meia + 1.5 / max(r, 1.0) + 0.05, longe_do_vao(a));
	float larga = textureLod(ruidos, vec2(volta * 3.0 + semente, t * 0.1), 5.0).b - 0.5;
	float curta = textureLod(ruidos, vec2(volta * 9.0 - t * 0.12, semente), 4.0).b - 0.5;
	float h = altura * smoothstep(0.0, 0.25, t) * vao * (0.92 + 0.6 * larga + 0.4 * curta) * (1.0 - cai * 0.93);
	return vec2(max(h, 0.0), vao);
}

// Ponto da parede: x = para fora da crista (m), y = altura (m)
vec2 perfil(float v, float h, float volta, float cai) {
	float solta = textureLod(ruidos, vec2(volta * 7.0 + semente * 3.0, t * 0.2), 4.0).b;
	float beico = (0.22 + 0.42 * solta) * (1.0 + 1.6 * cai) * h;
	if (v < TOPO) {
		float k = v / TOPO;
		return vec2(mix(-grossa, 0.0, k), h * k * k * (1.6 - 0.6 * k));
	}
	if (v < LABIO) {
		float k = (v - TOPO) / (LABIO - TOPO);
		return vec2(beico * sin(k * 1.5708), h * (1.0 + 0.03 * sin(k * 3.14159) - 0.22 * k * k));
	}
	float k = (v - LABIO) / (1.0 - LABIO);
	return vec2(mix(beico, 0.34 * h, k) - 0.42 * h * sin(k * 3.14159) * (1.0 - cai), h * 0.78 * (1.0 - k) * (1.0 - 0.25 * k));
}

vec3 ponto(float volta, float v, float r, float cai) {
	vec2 q = perfil(v, parede(volta, r, cai).x, volta, cai);
	float a = volta * 6.28318;
	return vec3(cos(a) * (r + q.x), q.y, sin(a) * (r + q.x));
}

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float r = r0 + vel * t;
	float cai = smoothstep(alcance - vel * 0.32, alcance, r);
	vec3 p;
	v_q = vec2(0.0);
	if (UV.y >= 1.5) {
		// respingo: sai da crista de um instante atrás, anda com ela e cai
		float dura = 0.3 + 0.4 * UV2.y;
		float k = fract(t / dura + UV2.x * 7.0);
		float idade = k * dura;
		float volta = fract(UV.x + 0.37 * floor(t / dura + UV2.x * 7.0));
		vec2 par = parede(volta, max(r - vel * idade, r0), cai);
		float a = volta * 6.28318;
		float rr = r - vel * idade + (vel * (1.0 + 0.5 * UV2.y)) * idade + 0.35 * par.x;
		p = vec3(cos(a) * rr, par.x * 1.02 + (1.4 + 2.6 * UV2.x) * idade - 7.0 * idade * idade, sin(a) * rr);
		vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		p.y = max(p.y, 0.05) + chao_em(m.xz, no.y) - no.y;
		vec2 canto = vec2(mod(UV.y, 2.0) >= 0.9 ? 1.0 : -1.0, UV.y >= 3.9 ? 1.0 : -1.0);
		float tam = (0.07 + 0.15 * UV2.y) * (1.0 - 0.5 * k) * step(0.4, par.x) * par.y;
		p += (INV_VIEW_MATRIX[0].xyz * canto.x + INV_VIEW_MATRIX[1].xyz * canto.y) * tam;
		v_q = canto;
		v_i = vec4(UV2.x * 40.0, 2.0, 1.0, k);
		v_a = tam > 0.001 ? 1.0 : 0.0;
		v_n = VIEW_MATRIX[1].xyz;
	} else {
		float v = UV.y;
		vec2 par = parede(UV.x, r, cai);
		p = ponto(UV.x, v, r, cai);
		vec3 pu = ponto(UV.x + 0.004, v, r, cai) - ponto(UV.x - 0.004, v, r, cai);
		vec3 pv = ponto(UV.x, min(v + 0.03, 1.0), r, cai) - ponto(UV.x, max(v - 0.03, 0.0), r, cai);
		v_n = (VIEW_MATRIX * vec4(normalize(cross(pu, pv) + vec3(0.0, 0.0001, 0.0)), 0.0)).xyz;
		v_i = vec4(UV.x * 6.28318 * r, v, p.y / max(par.x, 0.01), cai);
		v_a = par.y * smoothstep(0.0, 0.2, t);
		vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		p.y += chao_em(m.xz, no.y) - no.y + 0.03;
	}
	VERTEX = p;
}

void fragment() {
	vec3 espuma_cor = mix(cor_miolo, vec3(0.86, 0.94, 0.98), 0.7);
	if (v_i.y > 1.5) {
		float n = texture(ruidos, vec2(v_i.x, v_i.w * 0.3) + v_q * 0.05).b;
		float d = 1.0 - length(v_q) - (n - 0.4) * 0.7;
		if (v_a < 0.5 || d < 0.12) {
			discard;
		}
		ALBEDO = mix(cor_luz, espuma_cor, 0.55 + 0.4 * d);
		EMISSION = cor_luz * 0.08;
		NORMAL = normalize(v_n + VIEW * 0.4);
		ROUGHNESS = 0.7;
		ALPHA = smoothstep(0.12, 0.4, d) * (1.0 - smoothstep(0.7, 1.0, v_i.w));
	} else {
		float v = v_i.y;
		float y = v_i.z;
		float arco_m = v_i.x;
		vec3 nv = normalize(v_n);
		nv = dot(nv, VIEW) < 0.0 ? -nv : nv;
		// a água sobe pela barriga e escorre pelas costas: os riscos sobem para a crista dos dois lados
		float corre = abs(v - LABIO) * 2.2;
		float risco = texture(ruidos, vec2(arco_m * 0.07 + semente, corre * 0.22 + t * 0.35)).g;
		float renda = texture(ruidos, vec2(arco_m * 0.13 + semente * 2.0, corre * 0.42 + t * 0.4)).a;
		float grao = texture(ruidos, vec2(arco_m * 0.21, corre * 0.5 + t * 0.55)).b;
		float nuvem = texture(ruidos, vec2(arco_m * 0.05 + semente, corre * 0.2 + t * 0.2)).b;
		// corpo: fundo escuro embaixo, turquesa onde a parede é fina e a luz atravessa
		vec3 cor = mix(cor_borda, cor_luz, clamp(0.1 + 0.6 * smoothstep(0.15, 1.0, y) + 0.7 * (risco - 0.5), 0.0, 1.0));
		float fina = smoothstep(0.62, 0.98, y) * smoothstep(TOPO - 0.16, TOPO, v);
		cor = mix(cor, mix(cor_luz, cor_miolo, 0.25), fina * 0.45);
		// espuma: no lábio (em cachos), em renda pelas costas e no pé
		float labio = smoothstep(TOPO - 0.05, LABIO, v) * (1.0 - smoothstep(LABIO + 0.01, LABIO + 0.1, v));
		float espuma = smoothstep(0.36, 0.62, labio * 0.5 + (grao - 0.5) * 1.2 + (risco - 0.5) * 0.5);
		espuma *= smoothstep(TOPO - 0.2, LABIO - 0.04, v) * (1.0 - smoothstep(LABIO + 0.08, LABIO + 0.3, v));
		espuma = max(espuma, smoothstep(0.45, 0.8, renda) * smoothstep(0.35, 0.65, nuvem) * 0.55);
		espuma = max(espuma, smoothstep(0.9, 1.0, v + (grao - 0.5) * 0.26) * 0.75);
		espuma = max(espuma, v_i.w * smoothstep(0.3, 0.6, grao * 0.6 + nuvem * 0.5));
		cor = mix(cor, espuma_cor, espuma * 0.92);
		float a = smoothstep(0.0, 0.28, v - (1.0 - nuvem) * 0.16) * smoothstep(0.05, 0.6, v_a);
		// a ponta do lábio é rasgada
		a *= mix(1.0, smoothstep(0.32, 0.5, grao * 0.7 + nuvem * 0.4), smoothstep(LABIO - 0.05, LABIO, v) * (1.0 - smoothstep(LABIO, LABIO + 0.05, v)));
		a *= 1.0 - smoothstep(0.7, 1.0, v_i.w) * (1.0 - espuma * 0.35);
		a *= mix(0.88, 1.0, max(espuma, 1.0 - y));
		if (a < 0.04) {
			discard;
		}
		NORMAL = normalize(nv + vec3((grao - 0.5) * 0.7, (risco - 0.5) * 0.5, 0.0));
		ALBEDO = cor;
		EMISSION = mix(cor_luz, cor_miolo, 0.2) * fina * 0.1 + cor_luz * 0.04;
		ROUGHNESS = mix(0.22, 0.95, espuma);
		SPECULAR = mix(0.6, 0.2, espuma);
		ALPHA = clamp(a, 0.0, 1.0);
	}
}
