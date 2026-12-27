// O chão soa: o pó dança e para em linhas, como areia numa chapa de bronze tocada (figuras de Chladni). A frente do som passa,
// levanta as linhas, troca de figura a cada toque e o pó assenta. Areia em relevo, que recebe a luz da cena; só a frente acende.
// Só visual. Uso: vfx_malhas.vibra.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec2 meio = vec2(5.0, 5.0);
uniform vec2 onde = vec2(0.0);     // centro da malha a partir do nó
uniform float raio = 5.0;          // roda; na faixa, o comprimento
uniform vec2 faixa = vec2(0.0);    // > 0: meia largura no começo e no fim
uniform float vel = 26.0;          // m/s da frente do som
uniform float dura = 1.4;          // s em cada ponto
uniform float figura = 1.0;        // qual desenho (comum: toque)
uniform float passo = 0.0;         // s entre uma figura e a seguinte (0 = uma só)
uniform float escala = 5.0;        // m de meia placa
uniform float linha = 0.25;        // m de meia crista
uniform float torto = 0.0;         // 1 = sino rachado: a figura entorta e escorrega
uniform float corpo = 0.9;
uniform float luz = 1.0;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.15, 0.1, 0.05);
uniform vec3 cor_po : source_color = vec3(0.7, 0.6, 0.45);

varying vec2 v_p;
varying vec2 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_p = VERTEX.xz * meio + onde;
	VERTEX = vec3(v_p.x, 0.0, v_p.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.06;
	v_m = m.xz;
}

// x: crista (0–1), yz: para que lado ela desce
vec3 crista(vec2 q, float n, float fina) {
	vec3 f = toque(q, n);
	float g = max(length(f.yz), 0.35);
	float d = abs(f.x) / g * escala;
	return vec3(1.0 - smoothstep(fina * 0.25, fina, d), f.yz / g * sign(f.x));
}

void fragment() {
	float d = length(v_p);
	vec4 n = texture(ruidos, v_m * 0.11 + semente);
	float grao = texture(ruidos, v_m * 0.31 + semente).b;
	float anda = faixa.x > 0.0 ? v_p.x : d;
	float passou = t - anda / vel + (n.b - 0.5) * 0.6 / vel;
	float beira;
	if (faixa.x > 0.0) {
		float w = mix(faixa.x, faixa.y, clamp(v_p.x / raio, 0.0, 1.0));
		beira = (1.0 - smoothstep(w * 0.72, w, abs(v_p.y) + (n.b - 0.5) * 0.7)) * smoothstep(-0.2, 0.9, v_p.x) * (1.0 - smoothstep(raio * 0.86, raio, v_p.x + (n.b - 0.5) * 1.6));
	} else {
		beira = 1.0 - smoothstep(raio * 0.74, raio * 0.95, d + (n.b - 0.5) * raio * 0.18);
	}
	if (passou < 0.0 || beira <= 0.002) {
		discard;
	}
	// a figura treme enquanto o som é forte e entorta se o sino é rachado
	vec2 q = (v_p + (n.rg - 0.5) * 0.16) / escala;
	q += torto * vec2(sin(v_p.y * 0.55 + t * 2.3 + semente * 9.0), cos(v_p.x * 0.48 - t * 1.9)) * 0.13;
	q += vec2(sin(t * 190.0), cos(t * 173.0)) * 0.012 * exp(-passou * 4.0);
	float fina = linha * (0.65 + 0.7 * n.b) * mix(1.25, 0.8, smoothstep(0.0, 0.3, passou));
	vec3 c;
	if (passo > 0.0) {
		float k = passou / passo;
		float troca = smoothstep(0.0, 0.25, fract(k));
		vec3 nova = crista(q, figura + floor(k), fina);
		vec3 velha = floor(k) < 0.5 ? vec3(0.0) : crista(q, figura + floor(k) - 1.0, fina);
		c = vec3(max(nova.x * troca, velha.x * (1.0 - troca)), mix(velha.yz, nova.yz, troca));
	} else {
		c = crista(q, figura, fina);
		c.x *= smoothstep(0.0, 0.1, passou);
	}
	// no fim o pó assenta: as linhas se abrem em falhas
	float fim = smoothstep(dura * 0.6, dura, passou);
	float vivo = smoothstep(fim * 1.15 - 0.2, fim * 1.15 + 0.05, n.b * 0.5 + grao * 0.5) * (1.0 - smoothstep(0.85, 1.0, fim));
	float alto = c.x * vivo * beira * (0.6 + 0.4 * smoothstep(0.25, 0.5, grao));
	float varrido = beira * (1.0 - fim) * 0.26 * smoothstep(0.0, 0.08, passou) * smoothstep(0.2, 0.55, n.b + 0.1);
	float quente = exp(-passou * 5.0);
	float frente = exp(-passou * vel * 2.6) * beira;
	float a = clamp(alto * corpo + varrido * (1.0 - alto), 0.0, 0.95);
	vec3 cor = mix(cor_borda * 0.22, cor_po * (0.8 + 0.4 * grao), smoothstep(0.05, 0.6, alto));
	// relevo da crista: a luz da cena bate de um lado e o outro fica na sombra
	float flanco = 4.0 * c.x * (1.0 - c.x);
	vec3 nm = normalize(vec3(c.y * flanco * 1.5, 1.0, c.z * flanco * 1.5));
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(nm, 0.0)).xyz);
	ALBEDO = cor * a;
	EMISSION = (mix(cor_luz, cor_miolo, quente * 0.6) * alto * quente * 0.9 + cor_luz * frente * smoothstep(0.3, 0.7, grao) * 0.35) * luz * brilho;
	ALPHA = clamp(a, 0.0, 0.96);
}
