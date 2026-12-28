// Miolo dos blocos em que um colosso se parte: pedras maciças que nascem por dentro da casca quando o bloco solta e caem
// com ele (quebra.gdshaderinc). MultiMesh; INSTANCE_CUSTOM.x = acaso da pedra. Só visual.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define SO_MIOLO
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"
#include "res://scripts/vfx/quebra.gdshaderinc"

varying vec3 v_p;
varying vec3 v_olho;
varying vec4 v_q;
varying float v_ida;

void vertex() {
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	v_p = VERTEX * esc;
	v_q = vec4(COLOR.r * min(esc.x, min(esc.y, esc.z)), COLOR.g, COLOR.b, INSTANCE_CUSTOM.x);
	mat3 r = mat3(MODEL_MATRIX[0].xyz / esc.x, MODEL_MATRIX[1].xyz / esc.y, MODEL_MATRIX[2].xyz / esc.z);
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - pe_mundo;
	vec3 n = normalize(r * NORMAL);
	vec3 eixo;
	float ang;
	v_ida = partir_miolo(p, n, MODEL_MATRIX[3].xyz - pe_mundo, eixo, ang);
	v_olho = transpose(r) * _girar(CAMERA_POSITION_WORLD - pe_mundo - p, eixo, -ang);
	NORMAL = n;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + pe_mundo, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(n, 0.0)).xyz);
}

void fragment() {
	if (v_ida < -0.12) {
		discard;
	}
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
	float quente = quebra_calor * (1.0 - smoothstep(0.0, quebra_esfria * 1.8, v_ida));
	pintar(v_p, np, olho, vec4(v_q.r, v_q.g, 0.35 + 0.65 * v_q.b, v_q.a), quente, TIME, alb, emi, rug, esp, metal);
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = metal;
}
