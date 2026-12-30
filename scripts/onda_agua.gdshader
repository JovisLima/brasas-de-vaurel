// Anéis na superfície da água quando alguém entra ou anda nela (natureza_viva.gd). O desenho é o mesmo dos respingos
// (vfx/ondinha.gdshaderinc). INSTANCE_CUSTOM: r = idade (0 nasce, 1 some), g = força.
shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled, depth_draw_never, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform vec3 cor : source_color = vec3(0.86, 0.93, 0.93);
uniform vec3 sombra : source_color = vec3(0.07, 0.17, 0.21);
varying vec3 vida;

#include "res://scripts/vfx/ondinha.gdshaderinc"

void vertex() {
	vida = vec3(INSTANCE_CUSTOM.rg, fract(float(INSTANCE_ID) * 0.618));
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 c = ondinha(UV * 2.0 - 1.0, clamp(vida.x, 0.0, 1.0), vida.z, 0.0, cor, sombra);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = c.rgb;
	EMISSION = c.rgb * 0.05;
	ALPHA = c.a * vida.y;
}
