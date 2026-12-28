// Coroa de água que espirra: uma folha fina em roda que salta e abre, com dedos de ponta redonda e o lábio de espuma; ela
// se rasga do pé para cima, os dedos se soltam e caem. O recorte é feito aqui (a malha é lisa), então a beira é mole como
// água e não facetada como gelo. Recebe a luz da cena (de noite não acende). Malha _roda do vfx_malhas: UV.x a volta, UV.y
// do pé (0) ao lábio (1). Só visual. Uso: vfx_mundo/agua.gd.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float de = 0.15;      // m: raio do pé ao nascer
uniform float ate = 0.5;      // e quando ela cai
uniform float alto = 0.6;     // m
uniform float abre = 0.45;    // m que o lábio sai para fora
uniform float sobe = 0.1;     // s
uniform float dura = 0.55;    // s
uniform float linguas = 9.0;  // dedos por volta (inteiro)
uniform float semente = 0.0;
uniform vec2 pende = vec2(0.0);  // m: o lábio todo empurrado para um lado
uniform vec3 cor_a : source_color = vec3(0.2, 0.4, 0.42);   // fundo, no pé
uniform vec3 cor_b : source_color = vec3(0.56, 0.76, 0.77);  // corpo
uniform vec3 cor_c : source_color = vec3(0.94, 0.98, 0.98);  // espuma
uniform vec3 cor_luz : source_color = vec3(0.0);             // água acesa (água de magia); preto = água de verdade
uniform float opaco = 1.0;

varying vec3 v_i;   // volta, altura, idade 0–1

void vertex() {
	float k = UV.y;
	float a = UV.x * 6.28318;
	float x = clamp(t / dura, 0.0, 1.0);
	float nasce = sai(t / sobe);
	float mole = 1.0 + 0.16 * sin(a * 2.0 + semente * 17.0) + 0.1 * sin(a * 3.0 - semente * 29.0);
	float r = mix(de, ate, sai(x * 1.2));
	float fora = k * k * abre * mix(0.4, 1.2, x) * mole;
	float h = alto * mole * nasce * (1.0 - x * x * 1.1) * (1.0 - pow(1.0 - k, 1.6));
	vec3 d = vec3(cos(a), 0.0, sin(a));
	VERTEX = d * (r + fora) + vec3(pende.x * k * nasce, max(h, -0.06), pende.y * k * nasce);
	// a folha olha para fora embaixo e para cima no lábio
	NORMAL = normalize(d * mix(1.0, -0.2, k * k) + vec3(0.0, mix(0.3, 1.0, k), 0.0));
	v_i = vec3(UV.x, k, x);
}

void fragment() {
	float k = v_i.y;
	float x = v_i.z;
	float nuvem = texture(ruidos, vec2(v_i.x * 2.0 + semente * 3.0, k * 0.4 - t * 0.5)).b;
	float fio = texture(ruidos, vec2(v_i.x * 3.0 + semente, k * 0.3 - t * 0.7 + semente)).g;
	// dedos: cada um com sua largura e altura; a emenda da volta cai entre dois deles
	float lugar = v_i.x * linguas + 0.42 * (sin(v_i.x * 12.56637 + semente * 40.0) - sin(semente * 40.0)) + 0.3 * (sin(v_i.x * 31.41593 + semente * 23.0) - sin(semente * 23.0));
	float qual = mod(floor(lugar), linguas);
	float c = fract(lugar) * 2.0 - 1.0;
	float s = acaso(qual + semente * 13.0);
	float dedo = sqrt(max(0.0, 1.0 - abs(c * c * c)));
	float fundo = mix(0.74, 0.16, smoothstep(0.08, 0.8, x));
	float topo = fundo + (1.0 - fundo) * mix(0.12, 1.0, s) * dedo * 0.97 + (nuvem - 0.5) * 0.16 + (fio - 0.5) * 0.07;
	float falta = topo - k;
	// o pé se solta e sobe, comendo a folha por baixo
	float pe = smoothstep(0.35, 1.0, x) * (0.95 * topo) + (nuvem - 0.5) * 0.35 * smoothstep(0.2, 0.7, x);
	float tem = smoothstep(0.0, 0.035, falta) * smoothstep(-0.02, 0.05, k - pe + 0.03);
	// buracos que crescem no meio da folha
	tem *= smoothstep(x * 1.05 - 0.34, x * 1.05 - 0.2, nuvem * 0.75 + fio * 0.25 + 0.1 * dedo);
	float labio = smoothstep(0.24, 0.04, falta) + smoothstep(0.16, 0.02, k - pe) * smoothstep(0.3, 0.5, x);
	float veio = smoothstep(0.56, 0.72, fio) * 0.4 * smoothstep(0.1, 0.5, k);
	float espuma = clamp(labio + veio + smoothstep(0.1, 0.0, k) * 0.2, 0.0, 1.0);
	vec3 cor = mix(cor_a, cor_b, smoothstep(-0.05, 0.6, k + (nuvem - 0.5) * 0.4));
	cor = mix(cor, cor_c, espuma);
	cor *= FRONT_FACING ? 1.0 : 0.88;
	ALBEDO = cor;
	EMISSION = cor * 0.06 + cor_luz * (espuma * 0.8 + 0.12);
	ROUGHNESS = 0.5;
	SPECULAR = 0.25;
	ALPHA = clamp(tem * mix(0.62, 0.95, espuma) * opaco, 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, x));
}
