// Faíscas: riscos esticados na direção em que voam, do miolo claro à cor e ao escuro. Só visual.
// INSTANCE_CUSTOM: velocidade inicial (xyz, m/s) e vida (s). Uso: vfx_malhas.faiscas.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float gravidade = 9.0;
uniform float freio = 2.2;
uniform float largo = 0.07;    // m
uniform float estica = 0.045;  // s de caminho mostrados no risco
uniform float espalha = 0.05;
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying vec2 v_uv;
varying float v_k;

void vertex() {
	float s = acaso(float(INSTANCE_ID) * 2.3 + semente);
	float ti = max(0.0, t - s * espalha);
	float k = clamp(ti / INSTANCE_CUSTOM.w, 0.0, 1.0);
	vec3 v0 = INSTANCE_CUSTOM.xyz;
	vec3 no = MODEL_MATRIX[3].xyz;
	vec3 p = no + v0 * (1.0 - exp(-freio * ti)) / freio - vec3(0.0, 0.5 * gravidade * ti * ti, 0.0);
	vec3 vel = v0 * exp(-freio * ti) - vec3(0.0, gravidade * ti, 0.0);
	float chao = chao_em(p.xz, no.y - 0.3);
	p.y = max(p.y, chao + 0.05);
	vec3 pv = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 vv = (VIEW_MATRIX * vec4(vel, 0.0)).xyz;
	vec2 dir = length(vv.xy) > 0.001 ? normalize(vv.xy) : vec2(0.0, 1.0);
	float esc = length(MODEL_MATRIX[1].xyz);
	float fino = largo * esc * (1.0 - k * k) * step(0.0001, ti) * step(k, 0.999);
	float comp = max(fino, length(vv.xy) * estica * esc);
	v_uv = VERTEX.xy * 2.0;
	v_k = k;
	VERTEX = pv + vec3(dir * VERTEX.y * comp + vec2(-dir.y, dir.x) * VERTEX.x * fino * 2.0, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float d = abs(v_uv.x) * (1.4 - 0.4 * v_uv.y) + max(0.0, abs(v_uv.y) - 0.55) * 0.9;
	float a = 1.0 - smoothstep(0.35, 1.0, d);
	float m = 1.0 - smoothstep(0.0, 0.5, d + v_k * 0.8);
	vec3 cor = mix(mix(cor_luz, cor_borda, smoothstep(0.45, 1.0, v_k)), cor_miolo, m);
	float cobre = a * 0.55 * (1.0 - m);
	ALBEDO = cor * a * (0.55 + 1.6 * m) * brilho;
	ALPHA = cobre;
}
