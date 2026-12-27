// Raio e fio: risco quebrado entre dois pontos, sempre de frente para a câmera. O raio muda de desenho 20 vezes por
// segundo e pisca; o fio ("calmo") só ondula. Só visual. Vai em MultiMesh: a coluna z da instância é o vetor inteiro do
// começo ao fim. INSTANCE_CUSTOM = (atraso, sorteio, meia largura em m, quanto entorta em m). Uso: vfx_cortes.raios.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 0.24;
uniform float calmo = 0.0;      // 0 raio, 1 fio
uniform float corre = 0.0;      // >0: o risco sai do começo e chega ao fim (fração da duração)
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.6, 0.7, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.1, 0.1, 0.3);

varying float v_k;
varying float v_pisca;

// Ziguezague: um sorteio por gomo, por cima de uma curva larga. O fio só tem a curva.
vec2 desvio(float u, float s, float passo) {
	vec2 larga = textureLod(ruidos, vec2(u * 0.35 + s, passo * 0.31 + s * 3.7), 0.0).ba - 0.5;
	float n = floor(u * 28.0 + 0.5) + s * 97.0 + passo * 13.0;
	vec2 quina = vec2(acaso(n), acaso(n + 41.7)) - 0.5;
	float grande = floor(u * 7.0 + 0.5) + s * 53.0 + passo * 7.0;
	vec2 dobra = vec2(acaso(grande), acaso(grande + 17.3)) - 0.5;
	return (larga * 1.3 + (quina * 0.34 + dobra * 0.5) * (1.0 - calmo)) * sin(3.14159 * clamp(u, 0.0, 1.0));
}

void vertex() {
	float idade = t - INSTANCE_CUSTOM.x;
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
	vec3 p = MODEL_MATRIX[3].xyz + todo * u + a * d.x + b * d.y;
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
	float m = smoothstep(0.74, 0.9, c);
	float halo = c * c * c;
	float escuro = smoothstep(0.1, 0.7, c) * 0.55;
	vec3 cor = mix(mix(cor_borda, cor_luz, smoothstep(0.3, 0.7, c)), cor_miolo, m);
	ALBEDO = cor * (escuro + (halo * 0.45 + m * 1.6) * brilho) * vive;
	ALPHA = clamp(escuro * vive, 0.0, 1.0);
}
