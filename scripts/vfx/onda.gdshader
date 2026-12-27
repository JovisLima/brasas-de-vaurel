// Parede de água que corre para fora em roda (com vãos por onde dá para passar): sobe, enrola na crista e desaba no fim.
// A malha é uma grade u (volta) × v (0 atrás, 1 no pé da frente). Só visual. Uso: vfx_elementos.onda.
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

varying vec4 v_i;   // volta (m de arco), v, altura relativa, quanto já desabou
varying float v_a;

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

void vertex() {
	float a = UV.x * 6.28318;
	float v = UV.y;
	vec3 no = MODEL_MATRIX[3].xyz;
	float r = r0 + vel * t;
	float cai = smoothstep(alcance - vel * 0.32, alcance, r);
	float nasce = smoothstep(0.0, 0.22, t);
	float vao = smoothstep(meia, meia + 0.9 / max(r, 1.0) + 0.05, longe_do_vao(a));
	float n = textureLod(ruidos, vec2(UV.x * 5.0 + semente, t * 0.22), 0.0).b;
	float n2 = textureLod(ruidos, vec2(UV.x * 13.0 - t * 0.3, semente), 0.0).b;
	float h = altura * nasce * vao * (0.72 + 0.4 * n + 0.22 * (n2 - 0.5)) * (1.0 - cai * 0.94);
	// perfil: cauda comprida, crista que enrola para a frente, pé recuado
	float s;
	float y;
	if (v < 0.55) {
		float k = v / 0.55;
		s = mix(-grossa, 0.0, k);
		y = pow(k, 1.9);
	} else {
		float k = (v - 0.55) / 0.45;
		float enrola = 0.62 + 0.5 * n + cai * 1.3;
		s = sin(k * 3.14159 * 0.92) * enrola * (0.35 + 0.65 * h / max(altura, 0.01));
		y = 1.0 - pow(k, 1.55);
	}
	s *= mix(0.25, 1.0, vao);
	float rr = r + s;
	vec3 p = vec3(cos(a) * rr, 0.0, sin(a) * rr);
	vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	p.y = chao_em(m.xz, no.y) - no.y + y * h + 0.03;
	VERTEX = p;
	v_i = vec4(a * r, v, y, cai);
	v_a = vao * nasce;
}

void fragment() {
	float v = v_i.y;
	float arco_m = v_i.x;
	vec3 nv = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	nv = dot(nv, VIEW) < 0.0 ? -nv : nv;
	float fio = texture(ruidos, vec2(arco_m * 0.085 + semente, v * 0.5 - t * 0.55)).g;
	float fino = texture(ruidos, vec2(arco_m * 0.2 + semente * 2.0, v * 0.7 - t * 0.9)).r;
	float n = texture(ruidos, vec2(arco_m * 0.11, v * 0.6 - t * 0.35)).b;
	float corpo = 0.18 + 0.75 * fio * smoothstep(0.0, 0.5, v_i.z);
	vec3 cor = mix(cor_borda, cor_luz, corpo);
	// espuma: na crista, em fios pela barriga e no pé
	float crista = smoothstep(0.46, 0.57, v) * (1.0 - smoothstep(0.6, 0.78, v));
	float espuma = smoothstep(0.6, 0.88, crista * 0.62 + fino * 0.5 + n * 0.14);
	espuma = max(espuma, smoothstep(0.86, 1.0, v + (n - 0.5) * 0.3) * 0.9);
	espuma = max(espuma, smoothstep(0.62, 0.82, fio) * 0.45);
	espuma = max(espuma, v_i.w * smoothstep(0.35, 0.6, n + fino * 0.3));
	cor = mix(cor, mix(cor_miolo, vec3(0.9, 0.97, 1.0), 0.6), espuma * 0.9);
	float a = smoothstep(0.0, 0.3, v - (1.0 - n) * 0.2) * smoothstep(0.02, 0.5, v_a);
	a *= 1.0 - smoothstep(0.75, 1.0, v_i.w) * (1.0 - espuma * 0.4);
	a *= mix(0.93, 1.0, espuma);
	if (a < 0.03) {
		discard;
	}
	NORMAL = normalize(nv + vec3((fino - 0.5) * 0.35, (fio - 0.5) * 0.3, 0.0));
	ALBEDO = cor;
	EMISSION = cor_luz * (0.05 + 0.13 * corpo) + cor_miolo * espuma * 0.06;
	ROUGHNESS = mix(0.32, 0.9, espuma);
	SPECULAR = 0.45;
	ALPHA = clamp(a, 0.0, 1.0);
}
