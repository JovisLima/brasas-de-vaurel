// Laje da ponte de magia dos colossos (scripts/ponte_magica.gd): pedra escura que nasce da luz, uma de cada vez, da margem
// de cá até a outra terra. A beira fica acesa, as do meio têm uma letra de sino gravada e de vez em quando uma onda de luz
// corre pela ponte. No fim elas se soltam na mesma ordem, caem e se desfazem. Só visual: quem segura os pés é a caixa.
// COLOR.r beira chanfrada, COLOR.g lado · INSTANCE_CUSTOM: hora de nascer (s), semente, tipo (0 laje, 1 com letra, 2 marco),
// lugar na ponte (0 a margem de cá, 1 a de lá).
shader_type spatial;
render_mode skip_vertex_transform, specular_disabled, shadows_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float cai = -1.0;     // t em que a ponte começou a se desfazer (< 0: inteira)
uniform float demora = 0.9;   // s entre a primeira laje que cai e a última
uniform float comprimento = 40.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.92, 0.7);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.2);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.12, 0.05);
uniform vec3 pedra : source_color = vec3(0.1, 0.085, 0.09);

varying vec3 v_m;        // lugar no mundo, para o grão da pedra
varying vec2 v_face;     // m, no tampo da laje
varying vec2 v_tam;      // m, metade do tampo
varying vec4 v_custom;
varying float v_calor;   // 1 recém-nascida → 0 fria
varying float v_some;    // 0 inteira → 1 desfeita

void vertex() {
	float nasce = t - INSTANCE_CUSTOM.x;
	float k = clamp(nasce / 0.42, 0.0, 1.0);
	float e = mola(k);
	float s = INSTANCE_CUSTOM.y;
	vec3 centro = MODEL_MATRIX[3].xyz;
	mat3 b = mat3(MODEL_MATRIX);
	vec3 p = b * VERTEX * mix(0.25, 1.0, e) * step(0.0, nasce);
	vec3 n = normalize(b * (NORMAL / vec3(dot(b[0], b[0]), dot(b[1], b[1]), dot(b[2], b[2]))));
	vec3 eixo = normalize(vec3(acaso(s * 7.0) - 0.5, 0.15, acaso(s * 13.0) - 0.5));
	float ang = (1.0 - e) * (1.6 + s);
	float y = -(1.0 - e) * (2.2 + 2.0 * s);
	// boia de leve depois de pronta
	y += sin(t * 1.3 + s * 31.0) * 0.035 * k;
	float q = 0.0;
	if (cai >= 0.0) {
		q = max(0.0, t - cai - INSTANCE_CUSTOM.w * demora - s * 0.18);
		y -= q * q * 5.5;
		ang += q * (1.2 + 1.8 * s);
	}
	p = gira(p, eixo, ang);
	n = gira(n, eixo, ang);
	v_m = centro + p;
	v_tam = vec2(length(b[0]), length(b[2])) * 0.5;
	v_face = VERTEX.xz * v_tam * 2.0;
	v_custom = INSTANCE_CUSTOM;
	v_calor = exp(-max(nasce, 0.0) * 2.4);
	v_some = clamp(q / 0.85, 0.0, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(centro + p + vec3(0.0, y, 0.0), 1.0)).xyz;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
}

float risco(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a;
	return 1.0 - smoothstep(w * 0.5, w, length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)));
}

// a mesma letra inventada do friso (friso.gdshader)
float runa(vec2 p, float n) {
	float w = 0.15;
	float x = (acaso(n) - 0.5) * 0.4;
	float lado = acaso(n + 3.1) > 0.5 ? 1.0 : -1.0;
	float r = risco(p, vec2(x, -0.72), vec2(x, 0.72), w);
	r = max(r, risco(p, vec2(x, 0.68), vec2(x + 0.5 * lado, 0.15 + 0.4 * acaso(n + 1.7)), w));
	r = max(r, risco(p, vec2(x, -0.1), vec2(x - 0.5 * lado, -0.6 * acaso(n + 9.1)), w));
	return max(r, step(0.5, acaso(n + 7.7)) * risco(p, vec2(x - 0.4, -0.7), vec2(x + 0.4, -0.7), w));
}

void fragment() {
	vec4 g = texture(ruidos, v_m.xz * 0.16 + v_custom.y);
	vec4 g2 = texture(ruidos, v_m.xz * 0.47 + v_m.y * 0.3 + v_custom.y * 3.0);
	if (v_some > 0.0 && g.b * 0.65 + g2.b * 0.35 < v_some * 1.15 - 0.1) {
		discard;
	}
	float desfaz = v_some > 0.0 ? smoothstep(0.16, 0.0, g.b * 0.65 + g2.b * 0.35 - (v_some * 1.15 - 0.1)) : 0.0;
	float beira = COLOR.r;
	float lado = COLOR.g;
	// a pedra: tinta fosca com o fio da cor por dentro dos veios
	vec3 c = mix(pedra * 0.55, pedra * 1.6, g.b * 0.75 + g2.b * 0.4);
	c = mix(c, c * 0.4, smoothstep(0.7, 0.92, g2.a) * 0.7);
	c = mix(c, cor_borda, 0.18 * g2.b);
	float veio = smoothstep(0.62, 0.9, g.a) * (1.0 - lado);
	// a onda que corre pela ponte
	float onda = fract(v_custom.w * comprimento / 26.0 - t * 0.42);
	onda = smoothstep(0.0, 0.55, onda) * smoothstep(1.0, 0.72, onda);
	onda = onda * onda;
	float letra = 0.0;
	if (v_custom.z > 0.5 && v_custom.z < 1.5 && beira + lado < 0.1) {
		float m = min(v_tam.x, v_tam.y) * 0.82;
		float d = length(v_face) / m;
		letra = runa(v_face / (m * 0.62), floor(v_custom.y * 97.0)) * step(d, 0.8);
		letra = max(letra, smoothstep(0.035, 0.012, abs(d - 0.9)));
		letra = max(letra, 0.7 * smoothstep(0.03, 0.01, abs(d - 1.02)));
	}
	float marco = step(1.5, v_custom.z);
	float luz = beira * (0.4 + 0.5 * onda) * (0.75 + 0.5 * g2.b) + veio * (0.05 + 0.6 * onda) + letra * (0.55 + 0.5 * onda);
	luz = mix(luz, 0.16 + 0.22 * beira + 0.5 * onda, marco);
	luz += v_calor * (0.6 + 0.7 * g.b) + desfaz * 1.4;
	luz = max(luz - lado * 0.25 * (1.0 - v_calor), 0.0);
	vec3 brasa = mix(cor_luz, cor_miolo, clamp(luz * 1.1 - 0.8 + v_calor * 0.15, 0.0, 0.75));
	ALBEDO = mix(c, cor_borda, clamp(luz, 0.0, 0.7));
	EMISSION = brasa * luz * brilho;
	ROUGHNESS = 1.0;
}
