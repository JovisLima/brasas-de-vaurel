// Onda da Âncora da Maré Funda: parede curva que corre, com a crista tombada para o lado em que vai. UV.x caminho · UV.y corte (0 pé
// de trás, 0,54 crista, 1 pé da frente) · UV2 altura e avanço, em alturas · NORMAL.xy a normal no corte · VERTEX o lugar, a partir
// do centro. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/agua_funda.gdshaderinc"

uniform float altura = 1.0;
uniform float tempo = 0.3;
uniform float some = 0.3;
uniform float espuma = 1.0;
uniform float falha = 0.45;  // quanto a altura varia no caminho
uniform float pontas = 1.0;  // 0 numa volta inteira
uniform float largo = 1.0;
uniform vec2 roda = vec2(1.0);  // vezes o lugar, no começo e no fim

varying vec3 v_n;
varying vec3 v_lado;
varying float v_cai;
varying float v_h;

void vertex() {
	vec3 fora = normalize(VERTEX + vec3(0.0001, 0.0, 0.0));
	// o nível da textura vai com o passo da malha: mais fino, a crista sai em dentes
	float n = textureLod(ruidos, VERTEX.xz * 0.11 * max(roda.x, 1.0) + semente, 4.6).b * 0.6 + textureLod(ruidos, VERTEX.xz * 0.31 * max(roda.x, 1.0) - semente, 5.8).b * 0.4;
	n = smoothstep(0.24, 0.76, n);
	v_cai = clamp((t - tempo) / some, 0.0, 1.0);
	// sobe num arranco e desaba cada vez mais depressa
	float h = altura * mix(1.0 - falha, 1.0 + falha * 0.35, n) * mix(0.35, 1.0, sai(t / (tempo * 0.5))) * (1.0 - v_cai * v_cai);
	float para = roda.x > roda.y ? -1.0 : 1.0;
	float k = clamp(t / (tempo + some * 0.4), 0.0, 1.0);
	float r = mix(roda.x, roda.y, 1.0 - pow(1.0 - k, 1.7)) * (1.0 + (n - 0.5) * 0.09);
	vec3 p = VERTEX * r + fora * (UV2.y * h * largo * para * (1.0 + 0.8 * v_cai * smoothstep(0.4, 0.62, UV.y)));
	p.y = UV2.x * h;
	vec3 no = MODEL_MATRIX[3].xyz;
	p.y += chao_em((MODEL_MATRIX * vec4(p, 1.0)).xz, no.y) - no.y;
	VERTEX = p;
	mat3 gira_ = mat3(MODEL_MATRIX);
	v_n = gira_ * (fora * NORMAL.x * para / largo + vec3(0.0, NORMAL.y, 0.0));
	v_lado = gira_ * vec3(fora.z, 0.0, -fora.x);
	v_h = h;
}

void fragment() {
	float u = UV.x * metros;
	float v = UV.y;
	float corre = v * altura * 2.4 - t * 1.5;
	vec3 ver = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 i = ruga(vec2(u, corre));
	vec3 n0 = normalize(v_n);
	vec3 n = normalize(n0 + v_lado * i.x * 1.6 + cross(v_lado, n0) * i.y * 1.6);
	float crista = smoothstep(0.32, 0.54, v) * (1.0 - smoothstep(0.6, 0.78, v));
	float fina = smoothstep(0.24, 0.54, v) * (1.0 - 0.8 * smoothstep(0.62, 0.9, v));
	float esp = renda(vec2(u, corre), (0.08 + 0.55 * crista + 0.2 * v_cai) * espuma) * smoothstep(0.1, 0.4, v);
	// some em buracos redondos, primeiro nas pontas e atrás
	float furo = texture(ruidos, vec2(u * 0.25 + semente, corre * 0.22)).b * 0.6 + texture(ruidos, vec2(u * 0.75, corre * 0.6) + semente * 2.0).b * 0.4;
	float ponta = pontas * (1.0 - smoothstep(0.0, 0.2, UV.x) * smoothstep(1.0, 0.8, UV.x));
	float corte = ponta * 0.75 + v_cai * (1.2 - 0.35 * v) - 0.12;
	float vivo = smoothstep(corte, corte + 0.1, furo);
	esp = max(esp, (1.0 - smoothstep(corte + 0.06, corte + 0.3, furo)) * renda(vec2(u, corre) * 2.0, 0.75) * smoothstep(0.05, 0.3, v_cai + ponta) * 0.8 * espuma);
	float pe = smoothstep(0.0, 0.34, v + (furo - 0.5) * 0.16);
	vec4 c = agua(n, ver, max(fina, 1.0 - pe), esp);
	c = filtra(c.rgb, c.a * pe * (1.0 - 0.7 * smoothstep(0.88, 1.0, v)) * vivo * corpo);
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
