// Estilhaços 3D: sobem rápido, freiam no alto, caem devagar, quicam uma vez e somem no chão. Só visual.
// INSTANCE_CUSTOM: velocidade inicial (xyz, m/s) e segundos até tocar o chão. Uso: vfx_malhas.estilhacos.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/materia.gdshaderinc"

uniform float g_sobe = 26.0;
uniform float g_cai = 13.0;
uniform float freio = 1.4;
uniform float vida = 1.8;    // s até começar a sumir
uniform float some = 0.4;
uniform float esfria = 0.5;
uniform float espalha = 0.05;  // s de sorteio na saída
uniform float semente = 0.0;

varying vec3 v_p;
varying vec4 v_q;
varying vec3 v_olho;
varying float v_calor;

void vertex() {
	float s = acaso(float(INSTANCE_ID) * 1.7 + semente);
	float s2 = acaso(float(INSTANCE_ID) * 3.1 + semente + 5.0);
	float ti = max(0.0, t - s * espalha);
	float cai = INSTANCE_CUSTOM.w;
	float tv = min(ti, cai);
	vec3 v0 = INSTANCE_CUSTOM.xyz;
	float ts = v0.y / g_sobe;
	float alto = tv < ts ? v0.y * tv - 0.5 * g_sobe * tv * tv : 0.5 * v0.y * ts - 0.5 * g_cai * (tv - ts) * (tv - ts);
	vec2 anda = v0.xz * (1.0 - exp(-freio * tv)) / freio;
	float q = clamp((ti - cai) / 0.26, 0.0, 1.0);
	alto += 0.05 * v0.y * 4.0 * q * (1.0 - q);
	anda += v0.xz * exp(-freio * cai) * 0.1 * q;
	float esc = length(MODEL_MATRIX[0].xyz);
	float f = clamp((ti - vida - s * 0.3) / some, 0.0, 1.0);
	vec3 eixo = normalize(vec3(s - 0.5, s2 - 0.5, acaso(s * 9.0) - 0.5) + vec3(0.001));
	float ang = s2 * 6.28 + (4.0 + 9.0 * s) * (tv + 0.18 * q);
	v_p = VERTEX * esc;
	v_q = vec4(COLOR.r * esc, COLOR.g, 0.4 + 0.6 * COLOR.b, fract(COLOR.a + s));
	v_calor = exp(-ti / esfria);
	vec3 v = gira(VERTEX, eixo, ang) * (1.0 - f) * step(0.0001, ti);
	v_olho = gira(CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(v, 1.0)).xyz, eixo, -ang);
	VERTEX = v + vec3(anda.x, alto - f * 0.1, anda.y) / esc;
}

void fragment() {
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
	pintar(v_p, np, olho, v_q, v_calor, TIME, alb, emi, rug, esp, metal);
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = metal;
}
