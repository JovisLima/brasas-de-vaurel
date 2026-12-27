// Redemoinho no chão: braços que rodam para dentro e somem num buraco escuro. O relevo é desenhado (luz vinda do alto à
// esquerda), porque o chão de verdade não afunda. Abre da beira para o meio e, no fim, o buraco engole tudo. Só visual.
// UV 0–1 na grade. Uso: vfx_cortes.redemoinho.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 4.0;     // m
uniform float bracos = 4.0;   // par, para o sorteio fechar a volta
uniform float torce = 1.7;    // quanto os braços se enrolam
uniform float voltas = 0.9;   // por segundo
uniform float abre = 0.25;
uniform float segura = 0.7;
uniform float some = 0.4;
uniform float corpo = 0.96;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cor_luz : source_color = vec3(0.5, 0.35, 0.18);
uniform vec3 cor_borda : source_color = vec3(0.12, 0.08, 0.04);

const float VOLTA = 6.28318;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.z) * raio * 1.12;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.08;
}

float alto(vec2 p, float passo) {
	float r = length(p);
	float s = atan(p.x, p.y) / VOLTA * bracos + torce * log(r + 0.07) + t * voltas * bracos * 0.5;
	float n = em_volta(vec2(s * 0.5, log(r + 0.07) * 0.55 + semente - t * 0.25), r, passo, vec2(bracos * 0.5, 1.0)).b;
	float onda = 0.5 + 0.5 * cos(s * VOLTA + n * 2.4);
	return (0.7 * onda * onda + 0.75 * n) * smoothstep(0.04, 0.55, r) + r * 0.9;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.12;
	float r = length(p);
	float passo = fwidth(r);
	float h = alto(p, passo);
	vec2 inclina = vec2(alto(p + vec2(0.035, 0.0), passo) - h, alto(p + vec2(0.0, 0.035), passo) - h) / 0.035;
	float luz = clamp(0.5 - dot(inclina, vec2(0.45, 0.62)) * 0.085, 0.12, 1.0);
	float grao = texture(ruidos, p * 0.55 + semente).b;
	// a beira é irregular; ele abre da beira para dentro e fecha engolido
	float fim = clamp((t - abre - segura) / some, 0.0, 1.0);
	float fora = mix(1.0, 0.0, fim * fim) - 0.16 * grao;
	float dentro = 1.0 - smoothstep(fora - 0.1, fora + 0.03, r);
	dentro *= smoothstep(1.02 - sai(t / abre) * 1.1, 1.12 - sai(t / abre) * 1.1, r + 0.12 * grao);
	float fundo = smoothstep(0.42, 0.06, r);
	vec3 cor = mix(cor_borda, cor_luz, clamp(luz * (0.35 + 0.75 * h), 0.0, 1.0));
	float molhado = smoothstep(0.62, 0.95, luz * (0.45 + 0.6 * h)) * brilho;
	cor = mix(cor, cor_miolo, molhado * 0.28);
	cor = mix(cor, cor_borda * 0.2, fundo);
	float a = dentro * corpo;
	ALBEDO = cor * a;
	ALPHA = a;
}
