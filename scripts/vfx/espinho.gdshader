// Espinhos, cristais e pilares que nascem do chão (MultiMesh). Só visual. Uso: vfx_malhas.espinhos/linha/flor.
// INSTANCE_CUSTOM: x atraso (s), y sorteio, z quanto esta peça dura a mais (s), w livre.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform int nasce = 0;        // 0 = empurrado inteiro para fora do chão (rocha); 1 = cresce (cristal, sombra)
uniform int fim = 0;          // 0 = afunda; 1 = esfarela
uniform float sobe = 0.13;    // s
uniform float vida = 1.4;     // s de pé
uniform float some = 0.5;     // s para ir embora
uniform float esfria = 0.9;   // s até o calor cair a 1/e
uniform vec3 cor_chao : source_color = vec3(0.3, 0.27, 0.22);

varying vec3 v_p;
varying vec3 v_olho;
varying vec4 v_q;
varying vec2 v_idade;  // calor, quanto já foi embora

void vertex() {
	float idade = t - INSTANCE_CUSTOM.x;
	float k = idade / (sobe * (0.85 + 0.3 * INSTANCE_CUSTOM.y));
	float f = clamp((idade - vida - INSTANCE_CUSTOM.z) / some, 0.0, 1.0);
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_p = VERTEX * esc;
	v_q = vec4(COLOR.r * min(esc.x, esc.z), COLOR.g, VERTEX.y, fract(COLOR.a + INSTANCE_CUSTOM.y));
	v_idade = vec2(exp(-max(idade, 0.0) / esfria), f);
	if (nasce == 0) {
		VERTEX.y += (mola(k) - 1.0) * 1.42;
	} else {
		float e = mola(k);
		VERTEX *= vec3(mix(0.3, 1.0, sai(k)), e, mix(0.3, 1.0, sai(k)));
	}
	if (fim == 0) {
		VERTEX.y -= f * f * 1.45;
	}
	if (idade <= 0.0 || f >= 1.0) {
		VERTEX = vec3(0.0, -0.5, 0.0);
	}
	mat3 r = mat3(MODEL_MATRIX[0].xyz / esc.x, MODEL_MATRIX[1].xyz / esc.y, MODEL_MATRIX[2].xyz / esc.z);
	v_olho = transpose(r) * (CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	// facetas: a normal sai do próprio triângulo (não depende da escala torta de cada peça)
	vec3 nv = faceta(dFdx(VERTEX), dFdy(VERTEX), VIEW);
	NORMAL = dot(nv, VIEW) < 0.0 ? -nv : nv;
	vec3 np = faceta(dFdx(v_p), dFdy(v_p), vec3(0.0, 1.0, 0.0));
	vec3 olho = normalize(v_olho);
	np = dot(np, olho) < 0.0 ? -np : np;
	vec3 alb;
	vec3 emi;
	float rug;
	float esp;
	float metal;
	pintar(v_p, np, olho, v_q, v_idade.x, TIME, alb, emi, rug, esp, metal);
	// terra grudada no pé
	alb = mix(alb, cor_chao * 0.7, (1.0 - smoothstep(0.02, 0.2, v_q.b + (texture(ruidos, v_p.xz * 0.6 + v_p.y * 0.3).b - 0.5) * 0.2)) * 0.6);
	if (fim == 1 && v_idade.y > 0.0) {
		vec2 uv = uv_face(v_p, np);
		float n = texture(ruidos, uv * 0.35 + v_q.a).b * 0.65 + v_q.b * 0.35;
		float d = n - (1.0 - v_idade.y * 1.15) ;
		if (d > 0.0) {
			discard;
		}
		emi += cor_luz * smoothstep(-0.09, 0.0, d) * 2.0 * brilho;
	}
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = metal;
}
