// Estouro em pétalas (e coluna de riscos): folha aberta em volta do eixo, com beira em pontas e riscos que correm
// para fora. Abre em `abre`, rasga do pé para a ponta e some. Miolo soma luz; a beira cobre, escura, para ler de dia.
// Só visual. A malha é uma grade u (volta) × v (pé→ponta); a forma sai daqui. Uso: vfx_malhas.petalas / coluna.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform sampler2D pontas : filter_linear, repeat_enable;  // vfx_petalas.png: R chama, G lasca larga, B agulha, A onda
uniform vec4 qual = vec4(1.0, 0.0, 0.0, 0.0);
uniform float raio = 3.0;        // m, na ponta mais comprida
uniform float altura = 2.0;      // m
uniform float boca = 0.25;       // raio no pé, como fração
uniform float curva = 1.5;       // >1 abre no alto (flor); 1 funil; <1 abre no pé (prato)
uniform float sobe = 0.75;       // expoente da altura: <1 sobe logo e deita na ponta
uniform float petalas = 2.0;     // quantas vezes o perfil dá a volta
uniform vec2 pende = vec2(0.0);  // m que a ponta se inclina em x e z
uniform float torce = 0.0;       // rad entre o pé e a ponta
uniform float abre = 0.12;
uniform float dura = 0.45;
uniform float corre = 1.4;       // velocidade dos riscos
uniform vec2 riscos = vec2(5.0, 0.4);
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform float corpo = 0.75;      // o quanto cobre (alfa) fora do miolo
uniform float arco = 1.0;        // fração da volta (leque < 1)
uniform float liso = 0.0;        // 1 = riscos largos e beira mole (água, lodo) em vez de fiapos
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying float v_v;

vec3 forma(float u, float v, float g) {
	float a = (u - 0.5) * 6.28318 * arco + torce * v + semente;
	float r = raio * mix(boca, 1.0, pow(v, curva)) * g;
	float y = altura * pow(v, sobe) * mix(0.55, 1.0, g) * min(1.0, g * 1.4);
	return vec3(cos(a) * r + pende.x * v, y, sin(a) * r + pende.y * v);
}

void vertex() {
	float g = sai(t / abre) * (0.9 + 0.16 * clamp(t / dura, 0.0, 1.0));
	vec3 no = MODEL_MATRIX[3].xyz;
	vec3 f = forma(UV.x, UV.y, g);
	vec3 m = (MODEL_MATRIX * vec4(f, 1.0)).xyz;
	f.y += chao_em(m.xz, no.y) - no.y + 0.05;
	VERTEX = f;
	v_v = UV.y;
}

void fragment() {
	float ponta = dot(texture(pontas, vec2(UV.x * petalas + semente, 0.5)), qual);
	float risco = texture(ruidos, vec2(UV.x * riscos.x * arco + semente, UV.y * riscos.y - t * corre)).r;
	float largo = texture(ruidos, vec2(UV.x * riscos.x * 0.45 * arco + semente * 2.0, UV.y * riscos.y * 0.6 - t * corre * 0.7)).g;
	risco = mix(risco, texture(ruidos, vec2(UV.x * riscos.x * 0.7 * arco + semente * 3.1, UV.y * riscos.y * 0.8 - t * corre * 0.85)).g, liso);
	float v = UV.y / mix(0.42, 1.0, ponta);
	float idade = clamp(t / dura, 0.0, 1.0);
	// contorno em pontas, com fiapos
	float corpo_a = 1.0 - smoothstep(0.86, 1.0, v + (0.5 - risco) * 0.3);
	// rasga do pé para a ponta
	float corte = smoothstep(0.12, 1.0, idade) * 1.75 - UV.y * 0.6;
	float vivo = smoothstep(corte - 0.16, corte + 0.1, risco * 0.55 + largo * 0.45);
	vivo *= 1.0 - smoothstep(0.86, 1.0, idade);
	float a = corpo_a * vivo;
	float quente = (1.0 - v) * (0.55 + 0.9 * risco) * (1.0 - idade * 0.8);
	float miolo = smoothstep(0.55, 1.05, quente + 0.55 * exp(-t / 0.05));
	vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.1, 0.55, quente + largo * 0.2));
	cor = mix(cor, cor_miolo, miolo);
	// de perfil a folha vira um risco duro: apaga
	vec3 nv = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	a *= smoothstep(0.02, 0.3, abs(dot(nv, VIEW)));
	a *= smoothstep(0.0, 0.05, UV.y);
	float cobre = a * corpo * (1.0 - miolo * 0.75);
	ALBEDO = cor * (cobre + a * (0.35 + 1.5 * miolo) * brilho * smoothstep(0.05, 0.5, quente));
	ALPHA = clamp(cobre, 0.0, 1.0);
}
