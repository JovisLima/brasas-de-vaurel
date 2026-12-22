// Água dos lagos: duas camadas de ondinhas andando em direções diferentes, um pouco de brilho
// do céu no ângulo raso e cor mais escura no fundo do meio. Pintada: pinceladas compridas de tom,
// luz em poucos degraus e acabamento fosco (antes era um espelho liso que mostrava as facetas).
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "res://scripts/clima.gdshaderinc"

uniform vec3 raso : source_color = vec3(0.36, 0.5, 0.5);
uniform vec3 fundo : source_color = vec3(0.2, 0.31, 0.35);
uniform vec3 brilho_ceu : source_color = vec3(0.85, 0.88, 0.9);
// quanto o céu claro clareia a água no ângulo raso, o metálico e a opacidade (o mar usa valores próprios)
uniform float reflexo = 0.55;
uniform float metalico = 0.0;
uniform float opaco = 0.86;

varying vec3 mundo;
// 1 no meio do lago, 0 na beira (lagos: _disco_irregular); riachos sem cor ficam com 1
varying float dentro;
uniform vec3 lama : source_color = vec3(0.4, 0.42, 0.34);
// fundo da cena atrás da água: a beira some onde a água fica rasa (o encontro com o chão em grade de
// 2 m fazia a margem em linhas retas)
uniform sampler2D prof : hint_depth_texture, filter_nearest;
uniform bool beira_rasa = true;
// quanto a água desce (m) quando o calor seca o lago (a bacia tem ~1 m)
uniform float seca_desce = 1.12;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float onda(vec2 p) {
	return sin(p.x) * cos(p.y * 0.8) + 0.5 * sin(p.x * 1.7 + p.y * 1.3);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dentro = COLOR.r;
	VERTEX.y += 0.03 * sin(TIME * 1.3 + mundo.x * 0.6 + mundo.z * 0.4) * (1.0 - clima_agua.x) * (1.0 - clima_agua.y);
	// clima: o calor baixa o nível até sobrar um filete no fundo
	VERTEX.y -= seca_desce * clima_agua.y;
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	float e = 0.15;
	vec2 a = p * 1.1 + vec2(t * 0.6, t * 0.35);
	vec2 b = p * 1.9 + vec2(-t * 0.4, t * 0.7);
	float h = onda(a) + 0.6 * onda(b);
	float hx = onda(a + vec2(e, 0.0)) + 0.6 * onda(b + vec2(e, 0.0));
	float hz = onda(a + vec2(0.0, e)) + 0.6 * onda(b + vec2(0.0, e));
	vec3 n = normalize(vec3(-(hx - h) * 0.35, 1.0, -(hz - h) * 0.35));
	NORMAL = (VIEW_MATRIX * vec4(n, 0.0)).xyz;
	// pinceladas: manchas compridas no sentido do vento, em poucos degraus de tom
	vec2 q = vec2(p.x * 0.18 + p.y * 0.05, p.y * 0.55 - p.x * 0.12) + vec2(t * 0.03, 0.0);
	float pin = ruido(q * 1.6) * 0.65 + ruido(q * 4.1 + 3.7) * 0.35;
	pin = floor(pin * 4.0) / 4.0;
	vec3 cor = mix(fundo, raso, 0.3 + 0.35 * pin + 0.05 * h);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	cor = mix(cor, brilho_ceu, floor(fres * reflexo * 4.0) / 4.0);
	// risquinhos claros de luz na superfície
	float risco = smoothstep(0.86, 0.95, ruido(vec2(p.x * 0.9 + t * 0.2, p.y * 3.2)));
	cor = mix(cor, brilho_ceu, risco * 0.12);
	// beira: a água fica rasa e barrenta e some no chão, com a linha tremida (sem facetas)
	float nb = ruido(p * 0.8) * 0.6 + ruido(p * 2.6 + 7.1) * 0.4;
	float beira = smoothstep(0.0, 1.0, dentro + (nb - 0.5) * 0.45);
	vec4 fv = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(prof, SCREEN_UV).r, 1.0);
	fv.xyz /= fv.w;
	// espessura da água na linha do olhar (metros entre a superfície e o fundo atrás dela)
	float espessura = clamp((VERTEX.z - fv.z) / 0.6 + (nb - 0.5) * 0.4, 0.0, 1.0);
	if (beira_rasa) {
		beira = min(beira, espessura);
	}
	cor = mix(mix(lama, cor, 0.35), cor, smoothstep(0.35, 0.95, beira));
	if (beira_rasa) {
		// degrau de água clara e rasa antes do fundo, com um fio de espuma quebrado na linha da margem
		cor = mix(cor, raso * 1.12, (1.0 - smoothstep(0.55, 1.0, beira)) * smoothstep(0.25, 0.5, beira) * 0.5);
		float fio = smoothstep(0.2, 0.28, beira) * (1.0 - smoothstep(0.3, 0.42, beira)) * smoothstep(0.4, 0.6, ruido(p * 1.7 + t * 0.1));
		cor = mix(cor, brilho_ceu, fio * 0.45);
	}
	ALBEDO = cor;
	ROUGHNESS = 0.8;
	METALLIC = metalico * 0.3;
	SPECULAR = 0.15;
	ALPHA = opaco * smoothstep(0.05, 0.55, beira);
	// ---- clima (clima.gdshaderinc)
	if (clima_agua.z > 0.02) {
		// pingos de chuva
		vec3 pg = clima_pingos(p, TIME) * clima_agua.z;
		ALBEDO += brilho_ceu * pg.z * 0.3;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(pg.x * 0.4, 0.0, pg.y * 0.4, 0.0)).xyz);
	}
	if (clima_agua.y > 0.01) {
		// o que resta vira barro e, no riacho (sem bacia), some
		ALBEDO = mix(ALBEDO, lama * 0.55, clima_agua.y * 0.75);
		if (!beira_rasa) {
			ALPHA *= 1.0 - smoothstep(0.3, 0.9, clima_agua.y + (nb - 0.5) * 0.4);
		}
	}
	if (clima_agua.x > 0.01) {
		// gelo: placas que se formam da beira para o meio, com trincas claras e neve por cima
		vec2 rn = vec2(texture(fosco_ruido, p * 0.09).r, texture(fosco_ruido, p * 0.33 + 0.4).r);
		float placa = smoothstep(-0.12, 0.12, clima_agua.x * 1.35 - 0.12 - rn.x * 0.75 - 0.25 * smoothstep(0.0, 1.0, dentro));
		vec3 gelo = mix(vec3(0.2, 0.36, 0.45), vec3(0.43, 0.58, 0.64), floor((rn.x * 0.6 + rn.y * 0.4) * 5.0) / 5.0 + 0.1);
		float t1 = abs(texture(fosco_ruido, p * 0.06 + 0.13).r - 0.5);
		float t2 = abs(texture(fosco_ruido, p * 0.13 + 0.61).r - 0.47);
		float trinca = max(1.0 - smoothstep(0.0, 0.014, t1), 0.6 * (1.0 - smoothstep(0.0, 0.012, t2)));
		gelo = mix(gelo, vec3(0.78, 0.86, 0.9), trinca * 0.8);
		float po = smoothstep(0.5, 0.68, rn.x * 0.5 + rn.y * 0.5 + clima_estado.x * 0.12);
		gelo = mix(gelo, clima_cor_neve(rn), po * 0.85);
		ALBEDO = mix(ALBEDO, gelo, placa);
		ALPHA = mix(ALPHA, smoothstep(0.02, 0.2, beira) * 0.95, placa);
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, placa));
		ROUGHNESS = mix(ROUGHNESS, mix(0.42, 0.95, po), placa);
	}
}
