// Pincelada larga que segue uma volta: o sino na ponta da corrente, a mão de sombra, o braço de lodo. A tinta aparece atrás do
// que passa, com a beira de fora firme e a de dentro esfiapada, e se desfaz do começo para o fim. Só visual. Uso: vfx_malhas.crescente.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float de_ang = -1.0;     // rad a partir de +x
uniform float ate_ang = 1.0;
uniform float dura = 0.25;       // s que a volta leva
uniform float raio_de = 3.0;      // m: raio de dentro e de fora
uniform float raio_ate = 8.0;
uniform vec2 alto = vec2(1.0, 1.0);  // m do chão: beira de dentro e de fora
uniform float curva = 0.35;      // m: barriga da pincelada
uniform float vida = 0.45;       // s que a tinta fica depois que passa
uniform float corpo = 0.85;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_borda : source_color = vec3(0.25, 0.14, 0.05);
uniform vec3 cor_po : source_color = vec3(0.45, 0.33, 0.22);

varying float v_u;
varying float v_v;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_u = UV.x;
	v_v = UV.y;
	float a = mix(de_ang, ate_ang, UV.x);
	float r = mix(raio_de, raio_ate, UV.y);
	VERTEX = vec3(cos(a) * r, 0.0, sin(a) * r);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + mix(alto.x, alto.y, UV.y) + curva * 4.0 * UV.y * (1.0 - UV.y);
}

void fragment() {
	float passou = t - v_u * dura;
	float longo = abs(ate_ang - de_ang) * raio_ate;
	// pincel de cerda grossa: poucos riscos, cada um com começo e fim
	float risco = texture(ruidos, vec2(v_v * 0.24 + semente, v_u * longo * 0.045 + semente * 2.0)).r;
	float largo = texture(ruidos, vec2(v_v * 0.13 + semente * 3.0, v_u * longo * 0.02)).g;
	float nuvem = texture(ruidos, vec2(v_u * longo * 0.06, v_v * 0.5 - t * 0.12) + semente).b;
	float idade = clamp(passou / vida, 0.0, 1.0);
	// larga no meio, em ponta no começo; quem passou agora tem a cabeça redonda
	float estreita = pow(1.0 - smoothstep(0.0, 0.45, v_u), 1.6) * 0.75 + smoothstep(0.88, 1.0, v_u) * 0.35;
	float cabeca = 1.0 - smoothstep(0.0, 0.035, passou);
	float v0 = 0.02 + estreita * 0.85 + idade * 0.55 + cabeca * 0.25;
	float a = smoothstep(v0 - 0.1, v0 + 0.34, v_v + (risco - 0.5) * 0.75) * (1.0 - smoothstep(0.93, 1.0, v_v + (largo - 0.5) * 0.09));
	a *= step(0.0, passou) * smoothstep(idade * 1.25 - 0.3, idade * 1.25 - 0.02, risco * 0.55 + largo * 0.25 + nuvem * 0.2 + 0.12 * v_v);
	float beira = smoothstep(0.62, 0.93, v_v + (largo - 0.5) * 0.16);
	float quente = exp(-max(passou, 0.0) * 13.0);
	float fio = beira * smoothstep(0.45, 0.75, risco * 0.7 + nuvem * 0.3 + 0.2 * quente) * (0.1 + 0.9 * quente);
	vec3 cor = mix(cor_borda, cor_po, smoothstep(0.3, 0.7, largo * 0.6 + nuvem * 0.4));
	cor = mix(cor, cor_luz, fio);
	cor = mix(cor, cor_miolo, smoothstep(0.75, 1.0, fio * (0.5 + 0.8 * quente)));
	float cobre = a * corpo * (0.72 + 0.28 * beira);
	ALBEDO = cor * (cobre * (0.8 + 0.2 * fio) + a * fio * 0.5 * brilho);
	ALPHA = clamp(cobre * (1.0 - 0.3 * fio), 0.0, 0.96);
}
