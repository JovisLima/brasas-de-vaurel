// Água em pé da Âncora da Maré Funda, torneada em volta do +Y: folha aberta (coroa) ou jato (pico). UV.x volta, UV.y pé → alto. Só
// visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/agua_funda.gdshaderinc"

uniform float raio = 0.6;
uniform float alto = 3.0;
uniform float pe = 1.45;
uniform float cintura = 0.75;
uniform float boca = 1.2;
uniform float labio = 0.8;
uniform float rasga = 0.6;
uniform float torce = 0.0;  // rad, do pé ao alto
uniform float pico = 0.0;   // 1: jato, com um chapéu em cima
uniform float espuma = 1.0;
uniform float sobe = 0.12;
uniform float tempo = 0.24;
uniform float some = 0.36;

varying vec3 v_n;
varying vec3 v_lado;
varying float v_cai;

vec3 lugar(float u, float v) {
	// cada gomo tem a sua altura e a sua hora
	float g = textureLod(ruidos, vec2(u + semente, semente * 3.0), 4.0).b * 0.55 + textureLod(ruidos, vec2(u * 3.0 + semente * 2.0, 0.4), 3.5).b * 0.45;
	g = clamp((g - 0.5) * 2.4 + 0.5, 0.0, 1.0);
	float ti = max(0.0, t - 0.03 * (1.0 - g));
	float s = sai(ti / sobe);
	float q = clamp((ti - tempo) / some, 0.0, 1.0);
	if (pico > 0.5) {
		// jato: sobe pela cintura e, no alto, abre num chapéu que tomba em volta; no fim desaba dentro do pé
		float k = min(v / 0.6, 1.0);
		float aba = max(v - 0.6, 0.0) / 0.4;
		float abre = sai(max(ti - sobe * 0.45, 0.0) / (tempo + some * 0.5));
		float lombo = (textureLod(ruidos, vec2(u + semente, v * 0.3 - t * 0.7), 4.0).b - 0.5) * 0.9;
		float y = alto * mix(0.82, 1.08, g) * s * (1.0 - pow(1.0 - k, 1.3) + 0.14 * aba - (0.1 + 0.62 * abre) * aba * aba);
		float r = raio * (mix(pe, cintura, smoothstep(0.0, 0.42, k)) * (1.0 + lombo) + boca * aba * (0.35 + 0.9 * abre) * (0.6 + 0.8 * g));
		r *= mix(0.55, 1.0, s) * (1.0 + 0.45 * q);
		float c = u * 6.28318 + torce * v * (0.5 + 0.5 * s + t);
		return vec3(sin(c) * r, max(y * (1.0 - 0.9 * q * q), 0.02), cos(c) * r);
	}
	float h = alto * mix(0.6, 1.1, g) * s;
	float y = h * (1.0 - pow(1.0 - v, 1.35)) * (1.0 - 0.5 * q * q) - h * 0.8 * v * v * q * q;
	float r = raio * (mix(pe, cintura, smoothstep(0.0, 0.32, v)) + (boca - cintura) * v * v);
	r += labio * pow(v, 2.6) * (0.35 + 0.5 * g) * (s * 0.55 + 1.6 * q);
	r *= mix(0.6, 1.0, s) + 0.22 * q;
	float a = u * 6.28318 + torce * pow(v, 1.2) * (0.5 + 0.5 * s + 1.5 * t);
	return vec3(sin(a) * r, max(y, 0.02), cos(a) * r);
}

void vertex() {
	vec3 p = lugar(UV.x, UV.y);
	vec3 du = lugar(UV.x + 0.02, UV.y) - lugar(UV.x - 0.02, UV.y);
	vec3 dv = lugar(UV.x, min(UV.y + 0.06, 1.0)) - lugar(UV.x, max(UV.y - 0.06, 0.0));
	mat3 gira_ = mat3(MODEL_MATRIX);
	v_n = gira_ * normalize(cross(dv, du) + vec3(0.0, 1e-4, 0.0));
	v_lado = gira_ * normalize(du);
	vec3 no = MODEL_MATRIX[3].xyz;
	p.y += chao_em((MODEL_MATRIX * vec4(p, 1.0)).xz, no.y) - no.y;
	VERTEX = p;
	v_cai = clamp((t - tempo) / some, 0.0, 1.0);
}

void fragment() {
	float u = UV.x * metros;
	float v = UV.y;
	// línguas: cada uma acaba na sua altura e serpenteia no caminho
	float torto = u + (texture(ruidos, vec2(u * 0.25 + semente, v * alto * 0.16 - t * 0.35)).b - 0.5) * 1.1 * v;
	float lingua = texture(ruidos, vec2(torto * 0.5 + semente, 0.17 + t * 0.12)).b * 0.6 + texture(ruidos, vec2(torto * 1.25 + semente, 0.6 + t * 0.2)).b * 0.4;
	float w = v / (1.0 - rasga * 0.7 * (1.0 - smoothstep(0.2, 0.75, lingua)));
	float corre = v * alto - t * mix(3.4, 0.6, clamp(t / (tempo + some), 0.0, 1.0));
	vec3 ver = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 i = ruga(vec2(u, corre * 0.45));
	vec3 n0 = normalize(v_n);
	vec3 n = normalize(n0 + v_lado * i.x * 2.2 + cross(v_lado, n0) * i.y * 1.2);
	float beira = smoothstep(0.62, 0.96, w);
	float esp = renda(vec2(torto, corre * 0.45), (0.2 + 0.45 * beira + 0.2 * v_cai) * espuma);
	esp = max(esp, (1.0 - smoothstep(0.02, 0.16, v)) * renda(vec2(u, v * 2.0 - t), 0.7) * 0.8);
	// a ponta e, na queda, o corpo todo se desfazem em gotas compridas
	float furo = texture(ruidos, vec2(torto * 0.75 + semente, corre * 0.25)).b * 0.6 + texture(ruidos, vec2(torto * 1.75, corre * 0.5) + semente * 2.0).b * 0.4;
	float corte = beira * (0.3 + rasga * 0.45) + v_cai * mix(0.7, 1.15, v) - 0.1;
	float vivo = smoothstep(corte, corte + 0.09, furo) * (1.0 - smoothstep(0.96, 1.0, w));
	esp = max(esp, (1.0 - smoothstep(corte + 0.05, corte + 0.25, furo)) * renda(vec2(torto, corre) * 2.0, 0.55) * smoothstep(0.1, 0.5, v_cai + beira) * 0.55);
	vec4 c = agua(n, ver, max(smoothstep(0.1, 0.85, w), 0.42 * pico), esp);
	c = filtra(c.rgb, c.a * vivo * smoothstep(0.0, 0.06, v + 0.02) * corpo);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
