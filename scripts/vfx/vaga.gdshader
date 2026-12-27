// Onda que rola: parede curva de água ou lodo, com a crista tombada, a costa em rampa e espuma no alto. Sobe na saída e
// desaba no fim. Só visual. UV.x ao longo da onda · UV.y pelo corte (0 pé de trás, 0,5 crista, 0,64 lábio, 1 pé da
// frente) · UV2 altura e avanço do ponto, em alturas da onda. Uso: scripts/vfx_cortes.gd (vaga).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float metros = 3.0;    // m ao longo da onda
uniform float largura = 1.5;   // m, metade da frente
uniform float altura = 1.2;    // m
uniform float tempo = 0.45;    // s rolando
uniform float some = 0.32;     // s desabando
uniform float espuma = 1.0;    // 0 lodo liso, 1 água com crista branca
uniform float corpo = 1.0;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec2 roda = vec2(0.0);  // > 0: a onda é um anel que abre (ou fecha) de roda.x a roda.y (m), VERTEX é a direção
uniform vec3 cor_miolo : source_color = vec3(0.9, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.1, 0.5, 0.9);
uniform vec3 cor_borda : source_color = vec3(0.03, 0.15, 0.3);

varying float v_m;
varying float v_cai;
varying float v_segue;

// relevo do lodo: caroços grandes com outros menores em cima
float caroco(vec2 q) {
	return texture(ruidos, q, 1.5).b * 0.75 + texture(ruidos, q * 2.3 + 0.37, 1.5).b * 0.25;
}

void vertex() {
	float lodo = 1.0 - smoothstep(0.35, 0.7, espuma);
	float u = UV.x;
	v_m = u * metros;
	v_cai = smoothstep(tempo * 0.85, tempo + some, t);
	float n = textureLod(ruidos, vec2(v_m * 0.11 + semente, t * 0.2 + semente * 1.7), 0.0).b;
	float anel = step(0.001, roda.y);
	// em roda, o sorteio também fecha a volta
	n = mix(n, textureLod(ruidos, VERTEX.xz * 0.21 + semente + t * 0.05, 3.5).b, anel);
	float h = altura * mix(pow(max(0.0, sin(3.14159 * u)), 0.5), 1.0, anel) * (0.62 + 0.75 * n);
	h *= mix(0.2, 1.0, sai(t / (tempo * 0.4))) * (1.0 - mix(0.72, 0.95, lodo) * v_cai);
	// a crista do lodo é rasgada em línguas grossas
	h *= 1.0 + lodo * 0.8 * (textureLod(ruidos, vec2(v_m * 0.17 + semente * 2.0, 0.3 + t * 0.25), 3.0).b - 0.45) * smoothstep(0.3, 1.0, UV2.x);
	float vai = UV2.y * h * (1.0 + 1.1 * v_cai * smoothstep(0.4, 0.6, UV.y));
	vec3 p = VERTEX * largura;
	p.z += vai;
	if (anel > 0.5) {
		float k = clamp(t / tempo, 0.0, 1.0);
		vai *= mix(0.5, 1.0, step(0.0, UV2.y));  // a costa fica curta: atrás da onda se vê o chão
		vai *= roda.x > roda.y ? -1.0 : 1.0;  // anel que fecha tomba para o meio
		p = VERTEX * max(0.05, mix(roda.x, roda.y, 1.0 - (1.0 - k) * (1.0 - k)) + vai);
	}
	p.y = UV2.x * h;
	vec3 no = MODEL_MATRIX[3].xyz;
	p.y += (chao_em((MODEL_MATRIX * vec4(p, 1.0)).xz, no.y) - no.y) * anel;
	v_segue = anel;
	VERTEX = p;
}

void fragment() {
	float u = UV.x;
	float v = UV.y;
	vec2 rola = vec2(v_m * 0.36 + semente, v * 0.5 - t * 1.1);
	float fino = texture(ruidos, rola * vec2(0.6, 0.55)).r;
	float largo = texture(ruidos, rola * vec2(0.42, 0.5)).g;
	float nuvem = texture(ruidos, vec2(v_m * 0.2 + semente * 3.0, v * 0.45 - t * 0.8)).b;
	// lodo: massa em caroços com luz de um lado e sombra do outro, não riscos
	float lodo = 1.0 - smoothstep(0.35, 0.7, espuma);
	vec2 onde = vec2(v_m * 0.12 + semente, v * 0.5 - t * 0.55);
	float bolo = caroco(onde);
	float relevo = clamp(0.45 + (caroco(onde + vec2(0.0, 0.05)) - bolo) * 1.5 + (caroco(onde + vec2(0.03, 0.0)) - bolo) * 0.9, 0.0, 1.0);
	largo = mix(largo, bolo, lodo);
	fino = mix(fino, bolo, lodo * 0.8);
	float topo = exp(-pow((v - 0.55) / 0.15, 2.0));
	// a espuma é renda: bolhas claras com o azul nos vãos, nunca uma mancha branca lisa
	vec2 q = vec2(v_m * 0.5 + semente * 5.0, v * 1.5 - t * 0.9);
	float renda = texture(ruidos, q).b * 0.6 + texture(ruidos, q * 2.1 + 0.31).b * 0.4;
	float branco = smoothstep(0.55, 0.85, topo * (0.3 + 0.75 * nuvem) + (fino - 0.5) * 0.3 + (renda - 0.5) * 0.9 + v_cai * 0.1);
	vec3 neve = mix(mix(cor_luz, cor_miolo, 0.35), cor_miolo, smoothstep(0.38, 0.72, renda)) * (0.72 + 0.28 * smoothstep(0.3, 0.7, renda));
	// costa: rampa clara e riscada; frente: a barriga da onda, funda e escura
	float barriga = smoothstep(0.62, 1.0, v);
	float tom = v < 0.55 ? 0.02 + 1.15 * largo + 0.25 * (nuvem - 0.5) : mix(0.8, 0.08, barriga) + 0.45 * (largo - 0.4);
	vec3 cor = mix(cor_borda, cor_luz, clamp(tom, 0.0, 1.0));
	cor = mix(cor, cor_miolo, smoothstep(0.7, 1.0, fino) * smoothstep(0.1, 0.5, v) * (1.0 - barriga) * 0.22 * (1.0 - lodo));  // fios de luz na costa
	cor = mix(cor, neve, branco * mix(0.1, 0.92, espuma) * (1.0 - lodo));
	vec3 barro = mix(cor_borda, cor_luz, relevo * (0.35 + 0.65 * smoothstep(0.05, 0.5, v)) * (1.0 - 0.75 * barriga));
	barro = mix(barro, cor_miolo, smoothstep(0.66, 0.95, relevo) * smoothstep(0.32, 0.55, v) * (1.0 - barriga) * 0.3);
	cor = mix(cor, barro, lodo);
	float cobre = smoothstep(0.0, 0.34, v + (nuvem - 0.5) * 0.3) * (1.0 - 0.45 * smoothstep(0.86, 1.0, v));
	cobre *= mix(0.62 + 0.45 * fino, 1.0, max(branco, barriga * 0.6));
	// some em rasgos: das pontas para o meio e de trás para a frente
	float beira = mix(smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.8, u), 1.0, v_segue);
	float corte = (1.0 - beira) * 0.62 + v_cai * (1.25 - 0.3 * v);
	// na água, rasgos arredondados: os riscos deitados recortavam a onda em blocos retos
	float rasgo = texture(ruidos, vec2(v_m * 0.15 + semente, v * 0.32 - t * 0.25)).b * 0.62 + texture(ruidos, vec2(v_m * 0.43, v * 0.9 - t * 0.5) + semente * 2.0).b * 0.38;
	float vivo = smoothstep(corte - 0.12, corte + 0.08, mix(rasgo, largo * 0.45 + nuvem * 0.6, lodo) + 0.08);
	float a = clamp(cobre, 0.0, 1.0) * vivo * corpo;
	ALBEDO = cor * a * (1.0 + 0.12 * brilho * branco * espuma);
	ALPHA = clamp(a, 0.0, 1.0);
}
