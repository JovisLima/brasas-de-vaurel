// Crosta de basalto quebrada, com a lava viva só dentro das rachaduras (Montante da Caldeira), na área exata do golpe: leque, faixa ou
// roda. O desenho das rachaduras é o da cratera (vfx_cratera.png, lido como em fenda.gdshader). A crosta recebe a luz e a sombra da
// cena; só a lava tem luz própria. Só visual.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"

uniform sampler2D desenho : filter_linear_mipmap, repeat_disable;
uniform vec2 meio = vec2(2.0);   // meio-tamanho da malha (m); +x é o rumo do golpe
uniform vec2 crava = vec2(0.0);  // de onde as rachaduras saem (m)
uniform float roda = 3.0;        // m que o desenho delas alcança
uniform float giro = 0.0;
uniform vec3 leque = vec3(0.0, 2.0, 7.0);  // x do bico (m), raio (m), rad de cada lado do rumo
uniform vec2 faixa = vec2(0.0);  // meio comprimento e meia largura (m); 0 = é leque
uniform float abre = 0.16;       // s para chegar à beira
uniform float vida = 1.0;        // s inteira
uniform float some = 0.6;
uniform float esfria = 0.55;
uniform float alfa = 0.94;
uniform float abertura = 1.0;
uniform float rude = 0.75;       // m que a beira entra e sai
uniform float viva = 0.0;        // abre as rachaduras perto do golpe (na faixa, perto do eixo), seja qual for o sorteio
varying vec2 v_p;
varying vec3 v_m;
void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	v_p = VERTEX.xz;
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(v_m.xz, no.y) - no.y + 0.06;
}
vec3 ler(vec2 p) {
	vec2 d = (p - crava) / roda;
	d = vec2(d.x * cos(giro) - d.y * sin(giro), d.x * sin(giro) + d.y * cos(giro));
	return texture(desenho, clamp(d * 0.5 + 0.5, vec2(0.002), vec2(0.998))).rgb;
}
// m ate a beira do que o golpe fere (negativo = fora)
float ate_a_beira(vec2 p) {
	if (faixa.y > 0.0) {
		vec2 q = abs(p) - faixa + faixa.y * 0.5;
		return faixa.y * 0.5 - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
	}
	vec2 l = p - vec2(leque.x, 0.0);
	float r = length(l);
	float d = leque.y - r;
	return leque.z > 3.1 ? d : min(d, r * sin(clamp(leque.z - abs(atan(l.y, l.x)), -1.5, 1.5)));
}
void fragment() {
	float grao = texture(ruidos, v_m.xz * 0.37).b;
	float fino = texture(ruidos, v_m.xz * 1.3).b;
	float nuvem = texture(ruidos, v_m.xz * 0.1 + giro).b;
	// beirada roida: o desenho treme alguns centimetros
	vec2 p = v_p + (vec2(fino, grao) - 0.5) * 0.13;
	vec3 a = ler(p);
	float longe = length(v_p - crava) / roda;
	float ir = clamp((t - vida) / some, 0.0, 1.0);
	// a quebra corre aos trancos, cada ramo no seu tempo
	float ja = smoothstep(0.0, 0.12, t / abre * 1.2 - longe - (a.b - 0.5) * 0.2);
	float beira = ate_a_beira(v_p) + 0.06 + rude * ((grao - 0.5) * 0.7 + (fino - 0.5) * 0.3 + (a.b - 0.5) * 0.35);
	// esfarela aos pedacos, a beira antes
	float resta = 1.0 - smoothstep(-0.12, 0.12, ir * 1.5 - 0.3 - a.b * 0.45 - fino * 0.35 - clamp(beira, 0.0, 1.5) * 0.12);
	float casca = smoothstep(0.0, 0.1, beira) * ja * resta;
	float fuligem = smoothstep(-0.55, 0.15, beira) * ja * (1.0 - ir);
	float calor = exp(-max(t - longe * abre - 0.18, 0.0) / esfria);
	nuvem = max(nuvem, viva - 0.45 * (faixa.y > 0.0 ? abs(v_p.y) / faixa.y : longe));
	float boca = abertura * mix(0.3, 1.3, smoothstep(0.3, 0.68, nuvem)) * mix(0.8, 1.15, a.b) * mix(0.55, 1.0, smoothstep(0.05, 0.3, longe)) * ja * (1.0 - 0.4 * smoothstep(0.3, 1.0, longe)) * (1.0 - 0.7 * ir);
	float q = 1.0 / max(a.r, 0.004) - 1.0;
	float aa = max(fwidth(q), 0.02);
	float buraco = (1.0 - smoothstep(boca - aa, boca + aa, q)) * step(0.02, boca);
	// a lava fica embaixo da crosta: a mesma rachadura, deslocada pelo olhar
	vec3 olho = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 des = olho.xz / max(olho.y, 0.35) * 0.05;
	des = (vec4(des.x, 0.0, des.y, 0.0) * MODEL_MATRIX).xz;
	float q2 = 1.0 / max(ler(p - des).r, 0.004) - 1.0;
	float fundo = 1.0 - smoothstep(boca * 0.35, boca * 1.1, q2);
	// a lava tem pele: manchas ja mais frias que andam devagar
	float pele = smoothstep(0.25, 0.65, texture(ruidos, v_m.xz * 0.6 + vec2(t * 0.05, -t * 0.09)).b);
	float quente = calor * mix(0.55, 1.1, pele);
	vec3 lava = mix(cor_luz, cor_miolo, smoothstep(0.35, 1.0, quente * fundo)) * (0.1 + 2.4 * quente) * brilho;
	// placas: altas no meio, tombadas para as rachaduras e chamuscadas na beira delas, com trincas finas por cima
	float dorso = smoothstep(0.98, 0.66, a.g);
	float trinca = smoothstep(0.66, 0.95, texture(ruidos, v_m.xz * 0.42 + 0.31).a);
	vec3 pedra = mix(cor_a, cor_b, clamp(0.1 + 0.9 * fino + 0.6 * (grao - 0.5), 0.0, 1.0)) * mix(0.35, 1.0, dorso) * (1.0 - 0.65 * trinca);
	NORMAL = dobra(normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), VERTEX, dorso + fino * 0.2 - trinca * 0.2, 0.13);
	float lume = smoothstep(0.72, 1.0, a.g) * calor * calor * (0.3 + 0.9 * trinca);
	float aberta = buraco * max(casca, smoothstep(-0.3, 0.0, beira) * ja * resta);
	ALBEDO = mix(cor_a * 0.5, pedra, casca) * (1.0 - aberta);
	EMISSION = mix(cor_luz * lume * brilho * casca, mix(cor_luz * 0.3 * calor * brilho, lava, fundo), aberta);
	ROUGHNESS = 1.0;
	ALPHA = clamp(max(max(casca * alfa, aberta), fuligem * 0.45), 0.0, 1.0);
}
