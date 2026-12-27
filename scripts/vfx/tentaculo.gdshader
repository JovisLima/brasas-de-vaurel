// Garras e tentáculos de sombra que saem do chão, se esticam e fecham para dentro (MultiMesh). Só visual.
// A malha é um tubo em pé de 0 a 1; a curva sai daqui. INSTANCE_CUSTOM: x atraso (s), y sorteio, z aperto (0–1),
// w grossura no pé (fração da altura). Uso: vfx_elementos.garras.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float sobe = 0.16;     // s para sair do chão
uniform float espera = 0.1;    // s esticado antes de fechar
uniform float fecha = 0.14;    // s para fechar
uniform float vida = 1.1;      // s de pé
uniform float some = 0.45;     // s para voltar para o chão
uniform float brilho = 1.0;
uniform vec3 cor_a : source_color = vec3(0.02, 0.014, 0.035);
uniform vec3 cor_luz : source_color = vec3(0.52, 0.28, 0.92);
uniform vec3 cor_miolo : source_color = vec3(0.92, 0.84, 1.0);
uniform vec3 cor_acento : source_color = vec3(0.85, 0.36, 0.8);

varying vec4 v_q;     // altura no tubo, volta, sorteio, idade do aperto

void vertex() {
	float idade = t - INSTANCE_CUSTOM.x;
	float s = INSTANCE_CUSTOM.y;
	float k = mola(idade / sobe);
	float ap = smoothstep(0.0, 1.0, (idade - sobe - espera) / fecha);
	float ir = clamp((idade - vida) / some, 0.0, 1.0);
	float cresce = k * (1.0 - ir * ir);
	float v = VERTEX.y;
	// arco de curvatura constante: estica para fora e depois fecha para dentro (−x)
	float torce = mix(0.75, -2.5 * INSTANCE_CUSTOM.z, ap) + 0.35 * sin(t * 5.0 + s * 30.0 + v * 3.0) * (1.0 - ap * 0.5);
	float c = torce * v;
	float q = abs(torce) < 0.02 ? 0.02 : torce;
	vec3 eixo = vec3((1.0 - cos(q * v)) / q, sin(q * v) / q, 0.0);
	vec3 frente = vec3(cos(c), -sin(c), 0.0);  // para fora da curva
	float gros = INSTANCE_CUSTOM.w * pow(1.0 - v * 0.93, 0.75) * (1.0 + 0.18 * sin(v * 17.0 - t * 6.0 + s * 9.0)) * mix(0.55, 1.0, cresce);
	vec3 raio_v = (frente * VERTEX.x + vec3(0.0, 0.0, 1.0) * VERTEX.z);
	VERTEX = eixo * cresce + raio_v * gros;
	NORMAL = normalize(raio_v + vec3(0.0, 0.25, 0.0));
	if (idade <= 0.0 || ir >= 1.0) {
		VERTEX = vec3(0.0, -0.4, 0.0);
	}
	v_q = vec4(v, UV.x, s, ap);
}

void fragment() {
	float f = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float n = texture(ruidos, vec2(v_q.y * 2.0 + v_q.z * 5.0, v_q.x * 0.55 - t * 0.35)).b;
	float g = texture(ruidos, vec2(v_q.y + v_q.z * 3.0, v_q.x * 0.35 - t * 0.55)).g;
	// a ponta se desfaz em fiapos
	if (v_q.x > 0.62 && n < (v_q.x - 0.62) * 1.5) {
		discard;
	}
	ALBEDO = cor_a * (0.6 + 1.6 * n);
	float beira = pow(f, 2.4);
	vec3 luz = mix(cor_luz, cor_acento, smoothstep(0.35, 0.95, v_q.x)) * (beira * (0.35 + 0.75 * n) + smoothstep(0.66, 0.86, g) * 0.55);
	luz += cor_miolo * smoothstep(0.88, 1.0, v_q.x) * 0.35;
	EMISSION = luz * brilho;
	ROUGHNESS = 1.0;
}
