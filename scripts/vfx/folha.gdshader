// Folhas e penas que se soltam: saem num sopro, freiam no ar e descem balançando de um lado para o outro até pousar. Uma
// cópia por folha, todas num desenho só, e recebem a luz da cena. INSTANCE_CUSTOM: velocidade inicial (xyz, m/s) e sorteio.
// Malha: grade de 1 m deitada (o y dela é a curva da folha). Só visual. Uso: vfx_mundo/bichos.gd (folhas, penas) e
// vfx_mundo/coleta.gd (copa das árvores: raminho de pinheiro e floco de cinza).
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;
stencil_mode write, compare_always, 1;  // passa na frente de quem bateu na árvore: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"

uniform int forma = 0;          // 0 folha, 1 pena, 2 pétala, 3 raminho de pinheiro, 4 floco de cinza
uniform float acesa = 0.0;      // 0–1: a beira do floco nasce em brasa e apaga
uniform float cai = 0.9;        // m/s depois de solta
uniform float chao = 1.2;       // m abaixo do nó onde ela pousa
uniform float piso = -9999.0;   // y do chão no mundo; vale no lugar de `chao` para folhas que saem de alturas diferentes
uniform float balanca = 0.34;   // m para cada lado
uniform float freio = 4.0;
uniform float vida = 2.4;       // s
uniform vec3 cor_a : source_color = vec3(0.24, 0.3, 0.12);
uniform vec3 cor_b : source_color = vec3(0.52, 0.56, 0.24);

varying vec3 v_i;  // sorteio, sorteio 2, idade

void vertex() {
	float s = INSTANCE_CUSTOM.w;
	float s2 = acaso(s * 13.7 + 0.3);
	float ti = max(0.0, t - s2 * 0.1);
	vec3 v0 = INSTANCE_CUSTOM.xyz;
	float vt = cai * mix(0.75, 1.3, s);
	float desce = piso > -9000.0 ? MODEL_MATRIX[3].y - piso : chao;
	float pousa = 0.45 + (desce + v0.y / freio) / vt;  // s até o chão
	float tv = min(ti, pousa);
	vec3 p = v0 * (1.0 - exp(-freio * tv)) / freio;
	float solta = max(0.0, tv - 0.12);
	p.y -= vt * (solta - (1.0 - exp(-3.0 * solta)) / 3.0);
	float no_chao = smoothstep(pousa - 0.3, pousa, ti);
	float f = mix(3.0, 4.6, s2) * tv + s * 40.0;
	float amp = balanca * mix(0.6, 1.3, s2) * smoothstep(0.05, 0.6, tv);
	float ang = s * 18.85;
	vec3 lado = vec3(cos(ang), 0.0, sin(ang));
	vec3 eixo = vec3(-lado.z, 0.0, lado.x);
	// pêndulo: vai para o lado e sobe um pouco nas pontas; tomba para onde vai
	p += lado * sin(f) * amp;
	p.y += amp * 0.4 * sin(f) * sin(f) * (1.0 - no_chao);
	p.y = max(p.y, -desce + 0.03);
	float tomba = cos(f) * 0.95 * (1.0 - no_chao) + exp(-ti * 3.5) * (s - 0.5) * 14.0;
	float some = 1.0 - smoothstep(vida - 0.35, vida, ti);
	float esc = length(MODEL_MATRIX[0].xyz);
	vec3 v = VERTEX;
	v.y = (forma == 1 ? 0.22 : 0.3) * (v.z * v.z * 1.6 - v.x * v.x * 1.2);
	vec3 n = normalize(vec3(v.x * 0.7, 1.0, -v.z * 0.9));
	float giro = s2 * 6.28 + tv * (s - 0.5) * 2.4;
	v = gira(gira(v, vec3(0.0, 1.0, 0.0), giro), eixo, tomba);
	NORMAL = gira(gira(n, vec3(0.0, 1.0, 0.0), giro), eixo, tomba);
	VERTEX = v * some * step(0.0001, ti) + p / esc;
	v_i = vec3(s, s2, ti);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float y = UV.y;
	float larga;
	if (forma == 1) {
		// pena: lâmina comprida, com um ou dois rasgos na barba e o cabo fino no pé
		larga = 0.3 * smoothstep(0.0, 0.3, y) * smoothstep(1.02, 0.7, y) + 0.05;
		float dente = abs(fract(y * 5.0 + UV.x * 1.6 + v_i.y) - 0.5) * 2.0;
		larga -= 0.12 * smoothstep(0.86, 1.0, dente) * step(0.4, y);
	} else if (forma == 2) {
		larga = 0.72 * pow(sin(3.14159 * clamp(y * 0.92 + 0.04, 0.0, 1.0)), 0.6);
	} else if (forma == 3) {
		// raminho: haste no meio e agulhas inclinadas para a ponta, mais curtas em cima
		float agulha = abs(fract(y * 5.5 - x * 1.7 + v_i.y) - 0.5) * 2.0;
		larga = x < 0.09 ? 1.0 - step(0.97, y) : 0.62 * smoothstep(0.0, 0.12, y) * (1.05 - 0.75 * y) * step(0.34, agulha);
	} else if (forma == 4) {
		larga = 0.78 * sqrt(max(0.0, 1.0 - (2.0 * y - 1.0) * (2.0 * y - 1.0))) * (0.62 + 0.38 * sin(y * 11.0 + UV.x * 7.0 + v_i.x * 20.0));
	} else {
		larga = 0.6 * pow(sin(3.14159 * clamp(y, 0.0, 1.0)), 0.85) * (1.15 - 0.55 * y);
	}
	if (x > larga) {
		discard;
	}
	vec3 cor = mix(cor_a, cor_b, v_i.x);
	float nervo = smoothstep(0.1, 0.02, x);
	float ripa = 0.5 + 0.5 * sin((y * 9.0 - x * 3.0) * 6.28318);
	cor *= 1.0 - 0.14 * ripa * (forma == 2 ? 0.3 : 1.0);
	cor = mix(cor, cor * 1.45 + 0.05, nervo * 0.7);
	cor = mix(cor, cor_a * 0.7, smoothstep(0.75, 1.0, y) * (forma == 1 ? 0.8 : 0.25));
	cor *= FRONT_FACING ? 1.0 : 0.86;
	ALBEDO = cor;
	// só um pedaço da beira ainda queima, e em metade dos flocos
	float brasa = smoothstep(larga - 0.34, larga, x) * smoothstep(0.35, 0.7, y + (v_i.x - 0.5) * 0.5) * step(0.45, v_i.y);
	EMISSION = cor * 0.07 + vec3(1.0, 0.2, 0.02) * acesa * brasa * exp(-v_i.z * 1.5) * 1.5;
	ROUGHNESS = 1.0;
}
