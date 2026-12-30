// Pingos grossos de lodo ou de água: voam esticados na direção em que vão, bambeiam e estalam chatos no chão, sem quicar.
// INSTANCE_CUSTOM: velocidade inicial (xyz, m/s) e segundos até tocar o chão. Malha: gota. Só visual. Uso: vfx_malhas.estilhacos
// com "forma": "gota".
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"

uniform float g_sobe = 20.0;
uniform float g_cai = 17.0;
uniform float freio = 1.4;
uniform float vida = 1.8;      // s até o último sumir
uniform float espalha = 0.05;  // s de sorteio na saída
uniform float semente = 0.0;

varying vec3 v_p;
varying float v_tom;

void vertex() {
	float s = acaso(float(INSTANCE_ID) * 1.7 + semente);
	float ti = max(0.0, t - s * espalha);
	float cai = INSTANCE_CUSTOM.w;
	float tv = min(ti, cai);
	vec3 v0 = INSTANCE_CUSTOM.xyz;
	float ts = v0.y / g_sobe;
	bool subindo = tv < ts;
	float alto = subindo ? v0.y * tv - 0.5 * g_sobe * tv * tv : 0.5 * v0.y * ts - 0.5 * g_cai * (tv - ts) * (tv - ts);
	vec2 anda = v0.xz * (1.0 - exp(-freio * tv)) / freio;
	vec3 vel = vec3(v0.xz * exp(-freio * tv), 0.0).xzy;
	vel.y = subindo ? v0.y - g_sobe * tv : -g_cai * (tv - ts);
	float corre = length(vel);
	vec3 eixo = corre > 0.01 ? vel / corre : vec3(0.0, 1.0, 0.0);
	float esc = length(MODEL_MATRIX[0].xyz);
	// voando: cabeça redonda na frente e rabo fino atrás
	vec3 d = VERTEX * 2.0;
	float ao_longo = dot(d, eixo);
	float estica = clamp(corre * 0.16, 0.0, 1.6);
	float rabo = smoothstep(0.3, -1.0, ao_longo);
	vec3 p = (d - eixo * ao_longo) * mix(1.0, 0.3, rabo * min(estica, 1.0)) / sqrt(1.0 + 0.5 * estica) + eixo * ao_longo * (1.0 + estica * rabo);
	p *= 1.0 + 0.1 * sin(t * 17.0 + s * 40.0 + d.y * 3.0) * sin(d.x * 3.0 + s * 9.0);
	vec3 n = normalize(NORMAL - eixo * dot(NORMAL, eixo) * (1.0 - 1.0 / (1.0 + estica * 0.7)));
	// no chão: mancha gorda que murcha
	float q = clamp((ti - cai) / 0.1, 0.0, 1.0);
	float some = smoothstep(0.15, 0.25 + 0.5 * s, ti - cai);
	vec3 chato = vec3(d.x * 1.7, max(d.y, 0.0) * 0.35, d.z * 1.7) * (1.0 - some);
	p = mix(p, chato, q);
	n = normalize(mix(n, vec3(d.x * 0.4, 1.0, d.z * 0.4), q));
	NORMAL = n;
	v_tom = mix(1.0, 0.62, q);
	v_p = d * esc + s * 7.0;
	VERTEX = p * 0.5 * step(0.0001, ti) * (1.0 - smoothstep(vida - 0.1, vida, ti)) + vec3(anda.x, alto, anda.y) / esc;
}

void fragment() {
	vec3 alb;
	vec3 emi;
	lodo(vec2(v_p.x + v_p.z, v_p.y) * 1.2, ABERTO, 0.4, 0.0, alb, emi);
	ALBEDO = alb * v_tom;
	EMISSION = emi + borda_fria(normalize(NORMAL), VIEW);
	ROUGHNESS = 0.64;
	SPECULAR = 0.3;
}
