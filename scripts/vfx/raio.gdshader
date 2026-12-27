// Raio e fio: risco quebrado entre dois pontos, sempre de frente para a câmera. O raio muda de desenho 20 vezes por
// segundo e pisca; o fio ("calmo") só ondula. Só visual. Vai em MultiMesh: a coluna z da instância é o vetor inteiro do
// começo ao fim. INSTANCE_CUSTOM = (atraso, sorteio, meia largura em m, quanto entorta em m). Uso: vfx_cortes.raios.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 0.24;
uniform float calmo = 0.0;      // 0 raio, 1 fio
uniform float corre = 0.0;      // >0: o risco sai do começo e chega ao fim (fração da duração)
uniform float anda = 0.0;       // m que o risco inteiro corre na direção dele (chuva)
uniform float repete = 0.0;     // > 0: o risco volta a sair a cada tantos segundos, até `ate`
uniform float ate = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.6, 0.7, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.1, 0.1, 0.3);

varying float v_k;
varying float v_pisca;

vec2 sorte(float n) {
	return vec2(acaso(n), acaso(n + 41.7)) - 0.5;
}

// Linha quebrada: retas entre sorteios, `n` gomos no comprimento.
vec2 quebra(float u, float n, float s) {
	float x = u * n;
	return mix(sorte(floor(x) + s), sorte(floor(x) + 1.0 + s), fract(x));
}

// O raio soma três tamanhos de quebra; o fio só tem uma curva larga.
vec2 desvio(float u, float s, float passo) {
	vec2 larga = (textureLod(ruidos, vec2(u * 0.35 + s, passo * 0.31 + s * 3.7), 0.0).ba - 0.5) * 1.3;
	float k = s * 97.0 + passo * 13.0;
	vec2 torta = quebra(u, 4.0, k) * 0.85 + quebra(u, 10.0, k + 200.0) * 0.5 + quebra(u, 28.0, k + 500.0) * 0.2;
	return mix(torta, larga, calmo) * sin(3.14159 * clamp(u, 0.0, 1.0));
}

void vertex() {
	float idade = t - INSTANCE_CUSTOM.x;
	if (repete > 0.0 && idade > 0.0) {
		float vez = min(floor(idade / repete), max(0.0, floor((ate - INSTANCE_CUSTOM.x) / repete)));
		idade -= vez * repete;
	}
	float k = clamp(idade / dura, 0.0, 1.0);
	v_k = idade < 0.0 ? 1.0 : k;
	float passo = mix(floor(idade * 20.0), idade * 1.6, calmo);
	v_pisca = mix(0.55 + 0.45 * step(0.35, acaso(passo + INSTANCE_CUSTOM.y * 31.0)), 1.0, calmo);
	vec3 todo = MODEL_MATRIX[2].xyz;
	vec3 eixo = normalize(todo);
	vec3 a = normalize(cross(eixo, abs(eixo.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 b = cross(eixo, a);
	float u = UV.x;
	vec2 d = desvio(u, INSTANCE_CUSTOM.y, passo) * INSTANCE_CUSTOM.w * 2.0;
	vec3 p = MODEL_MATRIX[3].xyz + todo * u + a * d.x + b * d.y + eixo * anda * k;
	vec3 lado = normalize(cross(eixo, CAMERA_POSITION_WORLD - p));
	float larg = INSTANCE_CUSTOM.z * (0.5 + 0.5 * sin(3.14159 * clamp(u * 0.92 + 0.08, 0.0, 1.0)));
	larg *= 1.0 - 0.6 * k;
	if (corre > 0.0) {
		larg *= smoothstep(u - 0.02, u + 0.05, k / corre);
	}
	p += lado * (UV.y * 2.0 - 1.0) * larg;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float c = 1.0 - abs(UV.y * 2.0 - 1.0);
	float vive = (1.0 - smoothstep(0.55, 1.0, v_k)) * v_pisca;
	// fio branco fino, corpo colorido, halo largo e fraco; por baixo, uma sombra que segura a leitura de dia
	float m = smoothstep(0.78, 0.92, c);
	float meio = smoothstep(0.42, 0.8, c);
	float escuro = smoothstep(0.1, 0.62, c) * 0.42;
	vec3 cor = mix(mix(cor_borda, cor_luz, meio), cor_miolo, m);
	ALBEDO = (cor * (escuro + meio * 0.5 * brilho + m * 1.5 * brilho) + cor_luz * c * c * 0.16 * brilho) * vive;
	ALPHA = clamp((escuro + meio * 0.4) * vive, 0.0, 1.0);
}
