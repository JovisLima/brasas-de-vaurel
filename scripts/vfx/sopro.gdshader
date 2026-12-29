// Jorro de tinta que sai da boca do Silêncio, bate no chão e corre em frente: um tubo sobre uma curva (A, controle, fim), que engorda,
// com cerdas de seda correndo ao longo. Só visual. Uso: vfx_tinta.sopro (_roda: u volta, v ao longo).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec3 de = vec3(0.0);        // mundo; muda enquanto ele treme
uniform vec3 meio = vec3(0.0);      // mundo
uniform vec3 fim = vec3(0.0);       // mundo
uniform vec2 grosso = vec2(0.7, 2.3);  // raio na boca e no fim (m)
uniform float corre = 0.45;         // s até a frente chegar ao fim
uniform float dura = 0.85;          // s de jato
uniform float vida = 0.45;          // s até o resto sumir
uniform float metros = 18.0;
uniform float corpo = 0.94;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_borda : source_color = vec3(0.015, 0.012, 0.03);
uniform vec3 cor_media : source_color = vec3(0.13, 0.1, 0.22);
uniform vec3 cor_luz : source_color = vec3(0.55, 0.42, 0.95);
uniform vec3 cor_miolo : source_color = vec3(0.93, 0.9, 1.0);

varying float v_a;
varying float v_u;
varying vec3 v_n;

vec3 na_curva(float u) {
	return mix(mix(de, meio, u), mix(meio, fim, u), u);
}

void vertex() {
	float frente = clamp(t / corre, 0.0, 1.0);
	float cauda = clamp((t - dura) / corre, 0.0, 1.0);
	v_a = UV.x;
	float u = mix(cauda, frente, UV.y);
	v_u = u;
	vec3 p = na_curva(u);
	vec3 tg = normalize(na_curva(min(1.0, u + 0.01)) - na_curva(max(0.0, u - 0.01)) + vec3(0.0, 1e-4, 0.0));
	vec3 l = normalize(cross(tg, vec3(0.0, 1.0, 0.0)));
	vec3 c = cross(l, tg);
	float a = UV.x * TAU;
	float gomo = sin(u * metros * 0.9 - t * 21.0) * 0.12 + sin(u * metros * 0.37 - t * 13.0 + 1.0) * 0.14;
	float nervo = textureLod(ruidos, vec2(UV.x * 1.0, u * metros * 0.03 - t * 0.9) + semente, 2.0).g;
	float r = mix(grosso.x, grosso.y, pow(u, 0.8)) * (0.86 + gomo + 0.5 * (nervo - 0.4));
	// a cabeça do jato é uma língua comprida, a cauda afina, e no fim o que sobra murcha
	r *= pow(clamp((1.0 - UV.y) / 0.3, 0.0, 1.0), 0.62) * mix(1.0, sqrt(clamp(UV.y / 0.25, 0.0, 1.0)), step(0.001, cauda)) * pow(1.0 - cauda, 0.45);
	vec3 fora = l * cos(a) + c * sin(a);
	p += fora * r;
	// rente ao chão ele se espalha
	float chao = chao_em(p.xz, min(de.y, fim.y));
	float funda = max(0.0, chao + 0.08 - p.y);
	p += l * cos(a) * funda * 0.7;
	p.y = max(p.y, chao + 0.08);
	v_n = (VIEW_MATRIX * vec4(fora, 0.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float m = v_u * metros;
	float torce = v_a + m * 0.012;
	float cerda = texture(ruidos, vec2(torce * 3.0 + semente, m * 0.016 - t * 0.75)).r;
	float feixe = texture(ruidos, vec2(torce * 2.0 + semente * 2.0, m * 0.011 - t * 0.55)).g;
	float some = clamp((t - dura) / (corre * 0.7 + vida), 0.0, 1.0);
	float raso = 1.0 - abs(normalize(v_n).z);
	float grao = cerda * 0.55 + feixe * 0.45;
	// a beira do tubo é de cerdas soltas, e o fim o desfia inteiro
	float corta = 0.12 + some * 0.95 + 0.62 * pow(raso, 2.2);
	float w = fwidth(grao) + 0.03;
	float a = smoothstep(corta, corta + w, grao);
	float seda = smoothstep(0.55, 0.88, grao);
	float fio = smoothstep(0.74, 0.86, feixe) * (0.6 + 0.4 * sin(m * 0.8 - t * 24.0)) * (1.0 - some);
	vec3 cor = mix(cor_borda, cor_media, smoothstep(0.4, 0.8, feixe) * 0.8);
	float cobre = a * corpo;
	ALBEDO = cor * cobre + (cor_luz * (seda * (0.2 + 0.34 * raso) + fio * 0.5) + cor_miolo * fio * fio * 0.18) * a * brilho * (1.0 - 0.6 * some) * smoothstep(0.1, 0.6, t / corre);
	ALPHA = cobre;
}
