// Friso de sino gravado no chão: faixas de letras e fios em volta do golpe, que acendem quando o som passa por elas e
// esfriam. Cada faixa fecha uma volta inteira de letras. Só visual. Uso: vfx_malhas.friso.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec2 meio = vec2(5.0, 5.0);
uniform float raio = 5.0;
uniform float vel = 20.0;        // m/s com que o som corre
uniform float dura = 1.2;        // s acesa em cada ponto
uniform float meio_ang = 3.1416; // rad para cada lado de +x
uniform float torto = 0.0;       // 0 = sino afinado; 1 = letras fora de lugar, riscos quebrados
uniform float letra = 0.9;       // altura das letras (m)
uniform vec3 faixas = vec3(0.34, 0.63, 0.93);  // raio de cada faixa (fração)
uniform float brilho = 1.0;
uniform float luz_frente = 1.0;  // força da onda clara que corre com o som; 0 = só as letras acendem
uniform float semente = 0.0;
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.15, 0.1, 0.05);

varying vec2 v_p;
varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	v_p = VERTEX.xz;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.07;
	v_m = m;
}

float risco(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a;
	float k = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return 1.0 - smoothstep(w * 0.55, w, length(p - a - ab * k));
}

// uma letra inventada: haste e dois ou três traços sorteados
float runa(vec2 p, float n) {
	float w = 0.2;
	float x = (acaso(n) - 0.5) * 0.5;
	float r = risco(p, vec2(x, -0.72), vec2(x, 0.72), w);
	float s = acaso(n + 3.1);
	float lado = s > 0.5 ? 1.0 : -1.0;
	r = max(r, risco(p, vec2(x, 0.68), vec2(x + 0.5 * lado, 0.15 + 0.4 * acaso(n + 1.7)), w));
	if (acaso(n + 5.3) > 0.35) {
		r = max(r, risco(p, vec2(x, -0.1), vec2(x - 0.5 * lado, -0.6 * acaso(n + 9.1)), w));
	}
	if (acaso(n + 7.7) > 0.55) {
		r = max(r, risco(p, vec2(x - 0.4, -0.7), vec2(x + 0.4, -0.7), w));
	}
	return r;
}

void fragment() {
	float d = length(v_p);
	float grao = texture(ruidos, v_m.xz * 0.19).b;
	float a = atan(v_p.y, v_p.x) + torto * (grao - 0.5) * 0.5;
	float dd = d + torto * (texture(ruidos, v_m.xz * 0.05 + 0.3).b - 0.5) * 2.2;
	float des = 0.0;
	float w = max(fwidth(d), 0.012);
	for (int i = 0; i < 3; i++) {
		float r = faixas[i] * raio;
		float h = letra * (i == 2 ? 1.0 : 0.78) * 0.5;
		if (r < h * 1.5) {
			continue;
		}
		float v = (dd - r) / h;
		float n = floor(6.28318 * r / (h * 1.55));
		float u = (a / 6.28318 + 0.5) * n;
		if (abs(v) < 1.0) {
			des = max(des, runa(vec2(fract(u) * 2.0 - 1.0, v * 1.15), floor(u) + float(i) * 31.0 + floor(semente * 97.0)));
		}
		// dois fios de cada lado da faixa
		float fio = min(abs(abs(dd - r) - h * 1.35), abs(abs(dd - r) - h * 1.7) + 0.02);
		des = max(des, (1.0 - smoothstep(0.045, 0.045 + w * 1.5, fio)) * 0.85);
	}
	float passou = t - d / vel;
	float aqui = step(0.0, passou) * (1.0 - smoothstep(raio * 0.985, raio, d));
	float setor = meio_ang > 3.1 ? 1.0 : 1.0 - smoothstep(meio_ang - 0.12, meio_ang, abs(atan(v_p.y, v_p.x)));
	aqui *= setor;
	float gasto = smoothstep(0.18, 0.5, grao);          // falhas: gravado em terra, não impresso
	des *= mix(0.35, 1.0, gasto);
	float quente = exp(-max(passou, 0.0) * 7.0);
	float vivo = (1.0 - smoothstep(dura * 0.35, dura, passou)) * aqui;
	float frente = luz_frente * exp(-max(passou, 0.0) * vel * 1.6) * aqui * (1.0 - smoothstep(raio * 0.75, raio, d) * 0.7);
	vec3 cor = mix(cor_luz, cor_miolo, quente);
	float luz = des * vivo * (0.3 + 1.1 * quente);
	ALBEDO = cor * (luz + frente * 0.55 * (0.5 + 0.6 * grao)) * brilho;
	ALPHA = clamp(des * vivo * 0.62 + frente * 0.25, 0.0, 1.0);
	ALBEDO += cor_borda * 0.3 * ALPHA;
}
