// Anéis que abrem na superfície da água onde algo caiu ou saiu (vfx_mundo/agua.gd). Uma cópia por anel, todas num desenho só.
// INSTANCE_CUSTOM: x atraso (s), y sorteio, z duração (s), w força. Recebe a luz da cena: de noite a espuma não acende.
shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never, diffuse_lambert_wrap, specular_disabled;

uniform float t = 0.0;
uniform float ferve = 1.0;  // a espuma do meio
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform vec3 espuma : source_color = vec3(0.86, 0.93, 0.93);
uniform vec3 sombra : source_color = vec3(0.07, 0.17, 0.21);
varying vec3 v_i;

#include "res://scripts/vfx/ondinha.gdshaderinc"

void vertex() {
	float vida = (t - INSTANCE_CUSTOM.x) / max(INSTANCE_CUSTOM.z, 0.01);
	v_i = vec3(vida, INSTANCE_CUSTOM.y, INSTANCE_CUSTOM.w);
	VERTEX *= step(0.0, vida) * step(vida, 1.0);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 c = ondinha(UV * 2.0 - 1.0, clamp(v_i.x, 0.0, 1.0), v_i.y, ferve, espuma, sombra);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * 0.05;
	ALPHA = c.a * v_i.z;
}
