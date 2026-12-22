// Acabamento pictórico fosco das peças do acampamento-forte (muralha, portal, torres, tendas, forja...).
// Usado por scripts/forte_acampamento.gd em todas as peças do kit acf_* (um material só para todas).
//  - Fosco: ROUGHNESS alto (0,85–0,92), SPECULAR baixo (0,10–0,15) e difuso Burley.
//  - Base fincada no chão: gradiente de oclusão + terra/musgo nos primeiros metros de cada peça
//    (a altura conta a partir da base da peça, que fica no chão).
//  - Pintado: a cor do atlas é puxada para uma paleta mais quente e suave, com manchas grandes de
//    variação pelo mundo (pinceladas) e sem detalhe fino demais de longe.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;
#include "res://scripts/clima.gdshaderinc"

uniform sampler2D atlas_cor : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
// Normal do atlas lida como cor comum (não depende do .import marcar a textura como normal map).
uniform sampler2D atlas_normal : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float forca_normal : hint_range(0.0, 2.0) = 0.8;

group_uniforms fosco;
uniform float rugosidade : hint_range(0.85, 0.92) = 0.9;
uniform float especular : hint_range(0.10, 0.15) = 0.12;

group_uniforms pintura;
// Saturação final (o jogo usa cores um pouco desbotadas, sem cara de plástico).
uniform float saturacao : hint_range(0.0, 1.5) = 0.86;
// Quanto a cor é puxada para o tom quente de fim de tarde do jogo.
uniform vec3 tom_quente : source_color = vec3(1.0, 0.94, 0.84);
uniform float forca_tom : hint_range(0.0, 1.0) = 0.35;
// Manchas grandes de luz/sombra pintadas (em metros) e quanto mudam o tom.
uniform float tamanho_mancha = 3.5;
uniform float forca_mancha : hint_range(0.0, 0.5) = 0.12;

group_uniforms base_no_chao;
// Até que altura (m) a base escurece e pega terra/musgo.
uniform float altura_base = 1.1;
uniform float oclusao_base : hint_range(0.0, 1.0) = 0.55;
uniform vec3 cor_terra : source_color = vec3(0.36, 0.28, 0.19);
uniform vec3 cor_musgo : source_color = vec3(0.30, 0.38, 0.17);
uniform float forca_terra : hint_range(0.0, 1.0) = 0.6;
// Musgo também nas faces viradas para cima (topo de pedra, beirais), pouco.
uniform float musgo_topo : hint_range(0.0, 1.0) = 0.18;

varying vec3 pos_mundo;
varying float altura_local;
varying vec3 normal_mundo;

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453);
	float b = fract(sin(dot(i + vec2(1.0, 0.0), vec2(127.1, 311.7))) * 43758.5453);
	float c = fract(sin(dot(i + vec2(0.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	float d = fract(sin(dot(i + vec2(1.0, 1.0), vec2(127.1, 311.7))) * 43758.5453);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	return ruido(p) * 0.55 + ruido(p * 2.13 + 7.1) * 0.3 + ruido(p * 4.7 + 3.3) * 0.15;
}

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a peça tem a base em y = 0 no próprio arquivo: a altura em metros sai direto do modelo
	altura_local = pos_mundo.y - NODE_POSITION_WORLD.y;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 cor = texture(atlas_cor, UV).rgb;
	// paleta pintada: menos saturada, puxada para o tom quente
	float lum = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(lum), cor, saturacao);
	cor = mix(cor, cor * tom_quente * 1.08, forca_tom);
	// manchas grandes, como pinceladas de luz e sombra
	float m = fbm(pos_mundo.xz / tamanho_mancha + pos_mundo.y * 0.07);
	cor *= 1.0 + (m - 0.5) * 2.0 * forca_mancha;

	// base fincada no chão: terra, musgo e oclusão que somem subindo
	float borda = fbm(pos_mundo.xz * 1.7) * 0.45;
	float base = 1.0 - smoothstep(0.0, altura_base * (0.75 + borda), altura_local);
	float qual = smoothstep(0.35, 0.65, fbm(pos_mundo.xz * 0.9 + 11.0));
	vec3 sujeira = mix(cor_terra, cor_musgo, qual);
	cor = mix(cor, sujeira * (0.85 + lum * 0.6), base * forca_terra);
	// musgo nas faces de cima (pedra e beiral), em manchas
	float topo = smoothstep(0.55, 0.95, normal_mundo.y) * smoothstep(0.4, 0.7, fbm(pos_mundo.xz * 2.3 + 5.0));
	cor = mix(cor, cor_musgo * (0.7 + lum), topo * musgo_topo);
	float ao = 1.0 - base * oclusao_base;

	float clima_rug = rugosidade;
	clima_superficie(pos_mundo, normal_mundo, cor, clima_rug);
	ALBEDO = cor * ao;
	NORMAL_MAP = texture(atlas_normal, UV).rgb;
	NORMAL_MAP_DEPTH = forca_normal;
	ROUGHNESS = clima_rug;
	SPECULAR = especular;
	METALLIC = 0.0;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
}
