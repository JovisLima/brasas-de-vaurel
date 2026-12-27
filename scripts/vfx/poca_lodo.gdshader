// Poça de lodo: a mancha se espalha, treme com o tombo do que caiu nela, borbulha e seca da beira para dentro.
// Malha: _grade do vfx_malhas, colada no relevo. Só visual. Uso: vfx_malhas.poca; vfx_mundo/festa.poca_viva (a que não seca).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"

uniform float raio = 2.0;
uniform float abre = 0.35;    // s até o tamanho cheio
uniform float vida = 5.0;     // s
uniform float seca = 1.4;     // s finais em que ela some
uniform float bolhas = 0.6;   // 0–1: quantas
uniform float calor = 0.3;
uniform float semente = 0.0;
uniform float viva = 0.0;     // 1 = poça do mapa: já nasce aberta, anda pelo TIME e não seca

varying vec2 v_p;

float hora() {
	return viva > 0.5 ? 30.0 + TIME : t;
}

// inclinação do relevo de uma bolha que incha e estoura em cada célula; w = película (0 fora, 1 em cima)
vec3 bolha(vec2 p) {
	const float LADO = 1.15;
	vec2 cel = floor(p / LADO);
	vec3 r = vec3(0.0);
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = cel + vec2(float(i), float(j));
			float a = acaso(c.x * 7.3 + c.y * 131.7 + semente * 13.0);
			if (a > bolhas) {
				continue;
			}
			float b = acaso(c.x * 31.1 + c.y * 17.9 + 4.0);
			float vez = hora() * (0.35 + 0.4 * b) + b * 7.0;
			float fase = fract(vez);
			vec2 meio = (c + 0.5 + (vec2(acaso(floor(vez) + b * 40.0), acaso(floor(vez) + a * 90.0)) - 0.5) * 0.7) * LADO;
			vec2 q = p - meio;
			float d = length(q);
			float cresce = smoothstep(0.0, 0.8, fase);
			float rb = (0.14 + 0.34 * b) * cresce;
			if (fase < 0.86) {
				float x = d / max(rb, 0.01);
				if (x < 1.0) {
					r += vec3(q / max(d, 0.001) * x * 1.5, 1.0 - x * 0.6);
				}
			} else {
				float anel = (fase - 0.86) / 0.14;
				float x = (d - rb * (1.0 + 1.6 * anel)) / 0.07;
				r.xy += q / max(d, 0.001) * sin(x * 2.2) * exp(-x * x) * (1.0 - anel) * 0.9;
			}
		}
	}
	return r;
}

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_p = VERTEX.xz * (raio * 1.16 + 0.15);  // folga: ao se abrir a mancha passa do raio e volta
	VERTEX = vec3(v_p.x, 0.0, v_p.y);
	vec2 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y = chao_em(m, no.y) - no.y + 0.06;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float d = length(v_p);
	vec2 dir = v_p / max(d, 0.001);
	float contorno = textureLod(ruidos, dir * 0.06 + semente, 2.0).b;
	float miudo = texture(ruidos, v_p * 0.3 + semente * 3.0).b;
	float h = hora();
	float cheia = raio * mix(0.72, 1.0, contorno) * mola(h / abre);
	float some = smoothstep(vida - seca, vida, h) * (1.0 - viva);
	cheia *= 1.0 - 0.35 * some;
	float ate = cheia - d + (miudo - 0.5) * 0.22;      // m até a beira, por dentro
	float a = smoothstep(0.0, 0.07, ate);
	// seca em ilhas, com a crosta clara na frente
	float crosta = texture(ruidos, v_p * 0.12 + semente * 5.0).b + 0.25 * (1.0 - clamp(ate / raio, 0.0, 1.0));
	a *= 1.0 - smoothstep(0.0, 0.12, some * 1.45 - (1.0 - crosta));
	if (a < 0.01) {
		discard;
	}
	vec3 alb;
	vec3 emi;
	// a mancha gira devagar em volta do meio: molhado parado, e não tábua
	float giro = 1.6 / (1.0 + d) + 0.1 * h;
	vec2 q = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * v_p;
	float relevo = lodo(q * 1.4 + semente * 9.0, ABERTO, 0.0, calor * exp(-h * 1.6), alb, emi);
	vec3 b = bolha(v_p) * smoothstep(0.1, 0.5, ate);
	// lábio grosso na beira e ondas em roda do que caiu
	float labio = smoothstep(0.45, 0.0, ate);
	vec2 g = dir * labio * 2.2;
	g += dir * cos(d * 5.0 - h * 11.0) * 0.55 * exp(-h * 1.5) * exp(-d * 0.18);
	g -= b.xy;
	vec3 n = normalize(vec3(g.x, 1.0, g.y));
	alb *= 0.5 + 0.6 * labio * smoothstep(0.0, 0.16, ate);
	alb = mix(alb, cor_b * 1.25, clamp(b.z, 0.0, 1.0) * 0.55);
	alb = mix(alb, cor_b * 1.1, smoothstep(0.0, 0.5, some * 1.45 - (1.0 - crosta) + 0.35) * 0.6);
	NORMAL = dobra(normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * n), VERTEX, relevo, 0.22);
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = 0.42;
	SPECULAR = 0.3;
	ALPHA = a * 0.96;
}
