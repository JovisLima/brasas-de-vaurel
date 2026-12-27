// Cúpula muda: uma casca preta que incha até o raio e estoura sem barulho. Nasce lisa; ao parar, o alto se rasga primeiro e a
// tinta escorre em cerdas até a beira, onde um fio frio corre no chão. Só visual. Uso: vfx_tinta.cupula (_roda: u volta, v do alto à beira).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 12.5;
uniform float abre = 0.24;    // s até chegar ao raio
uniform float vida = 0.7;     // s até acabar de se desfazer
uniform float alto = 0.62;    // altura, em raios
uniform float corpo = 0.93;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_borda : source_color = vec3(0.015, 0.012, 0.03);
uniform vec3 cor_media : source_color = vec3(0.12, 0.09, 0.2);
uniform vec3 cor_luz : source_color = vec3(0.55, 0.42, 0.95);
uniform vec3 cor_miolo : source_color = vec3(0.93, 0.9, 1.0);

varying float v_a;
varying float v_v;
varying vec3 v_n;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float abriu = sai(t / abre);
	float r = raio * abriu;
	v_a = UV.x;
	v_v = UV.y;
	float a = UV.x * TAU;
	float f = UV.y * PI * 0.5;
	// a barriga da casca passa um pouco do raio e volta
	float gordo = 1.0 + 0.05 * sin(clamp(t / abre, 0.0, 1.6) * PI) * sin(f * 2.0);
	vec3 p = vec3(cos(a) * sin(f) * gordo, cos(f) * alto, sin(a) * sin(f) * gordo);
	v_n = (VIEW_MATRIX * vec4(normalize(vec3(p.x, p.y / (alto * alto), p.z)), 0.0)).xyz;
	vec3 q = vec3(p.x * r, 0.0, p.z * r);
	vec2 xz = no.xz + q.xz;
	q.y = mix(0.0, chao_em(xz, no.y) - no.y, UV.y * UV.y) + p.y * r;
	VERTEX = q;
}

void fragment() {
	float solto = clamp((t - abre * 0.8) / vida, 0.0, 1.0);
	float voltas = 5.0;
	// cerdas do alto até a beira, torcidas
	float torce = v_a + v_v * 0.06;
	float cerda = texture(ruidos, vec2(torce * voltas * 0.8 + semente, v_v * 0.1 - t * 0.05)).r;
	float feixe = texture(ruidos, vec2(torce * voltas * 0.4 + semente * 2.0, v_v * 0.06)).g;
	float nuvem = texture(ruidos, vec2(torce * voltas * 0.4, v_v * 0.5 + semente)).b;
	float grao = cerda * 0.5 + feixe * 0.35 + nuvem * 0.25;
	// rasga do alto para a beira
	float corta = solto * 1.9 - v_v * 0.75;
	float m = fwidth(grao) + 0.03;
	float a = smoothstep(corta, corta + m, grao);
	float rasgo = a * (1.0 - smoothstep(corta + m, corta + m + 0.09, grao)) * step(0.01, solto);
	float raso = 1.0 - abs(normalize(v_n).z);
	float pele = pow(raso, 2.5);
	// o fio que corre no chão: de pincel, falhado, some antes da tinta
	float chao = smoothstep(0.96, 0.985, v_v) * (1.0 - smoothstep(0.99, 1.0, v_v)) * smoothstep(0.3, 0.55, feixe) * (1.0 - solto) * (1.0 - solto);
	float novo = exp(-t * 5.0);
	// seda: a luz fria corre nas cerdas, mais de um lado do que do outro
	float seda = smoothstep(0.52, 0.86, cerda * 0.55 + feixe * 0.45) * (0.45 + 0.55 * sin(v_a * TAU + 2.4)) * smoothstep(0.02, 0.3, v_v);
	vec3 cor = mix(cor_borda, cor_media, smoothstep(0.45, 0.85, feixe * 0.6 + cerda * 0.4) * 0.6 + pele * 0.4);
	float cobre = a * corpo * mix(0.82, 1.0, pele);
	ALBEDO = cor * cobre + (cor_luz * (pele * (0.25 + 0.75 * cerda) * 0.4 * (0.35 + novo) + seda * 0.34 + rasgo * 0.5 * (1.0 - solto)) + mix(cor_luz, cor_miolo, 0.3 + 0.4 * novo) * chao * (0.4 + novo)) * a * brilho;
	ALPHA = cobre;
}
