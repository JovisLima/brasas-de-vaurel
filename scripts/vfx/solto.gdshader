// Peça solta de matéria (pedregulho na mão, bloco arremessado, sino): fica onde o nó estiver. Só visual.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform float calor = 0.0;
uniform float sumiu = 0.0;  // 0 inteira, 1 esfarelada
uniform bool facetas = true;

varying vec3 v_p;
varying vec3 v_olho;
varying vec4 v_q;

void vertex() {
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_p = VERTEX * esc;
	v_q = vec4(COLOR.r * min(esc.x, min(esc.y, esc.z)), COLOR.g, COLOR.b, COLOR.a);
	mat3 r = mat3(MODEL_MATRIX[0].xyz / esc.x, MODEL_MATRIX[1].xyz / esc.y, MODEL_MATRIX[2].xyz / esc.z);
	v_olho = transpose(r) * (CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz);
}

void fragment() {
	if (facetas) {
		vec3 nv = faceta(dFdx(VERTEX), dFdy(VERTEX), VIEW);
		NORMAL = dot(nv, VIEW) < 0.0 ? -nv : nv;
	}
	vec3 np = faceta(dFdx(v_p), dFdy(v_p), vec3(0.0, 1.0, 0.0));
	vec3 olho = normalize(v_olho);
	np = dot(np, olho) < 0.0 ? -np : np;
	vec3 alb;
	vec3 emi;
	float rug;
	float esp;
	float metal;
	pintar(v_p, np, olho, vec4(v_q.r, v_q.g, 0.35 + 0.65 * v_q.b, v_q.a), calor, TIME, alb, emi, rug, esp, metal);
	if (sumiu > 0.0) {
		float n = texture(ruidos, uv_face(v_p, np) * 0.35 + v_q.a).b;
		float d = n - (1.0 - sumiu * 1.1);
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
