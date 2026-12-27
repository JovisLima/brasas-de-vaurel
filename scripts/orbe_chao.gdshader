// Luz da orbe no chão, embaixo dela (scripts/orbe_vfx.gd): uma caixa que lê a profundidade da cena e pinta o que
// estiver dentro, então segue barranco, degrau e mato. Troca a luz de verdade que cada coisa no chão tinha.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D prof : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 cor : source_color = vec3(0.1, 0.7, 1.0);
uniform vec3 cor_funda : source_color = vec3(0.01, 0.06, 0.12);
uniform float raio = 0.7;       // metros
uniform float forca = 1.0;
instance uniform float fase = 0.0;

void fragment() {
	float z = textureLod(prof, SCREEN_UV, 0.0).x;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	vec3 mundo = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz;
	float esc = length(MODEL_MATRIX[1].xyz);
	vec3 l = (mundo - MODEL_MATRIX[3].xyz) / (raio * esc);
	float r2 = dot(l.xz, l.xz);
	float luz = exp(-r2 * 3.6) * smoothstep(1.0, 0.6, r2) * smoothstep(0.75, 0.2, abs(l.y));
	luz *= forca * (0.9 + 0.1 * sin((TIME + fase * 40.0) * 2.2));
	if (luz < 0.005) {
		discard;
	}
	ALBEDO = cor * luz * 0.45 + cor_funda * luz * 0.2;
	ALPHA = clamp(luz * 0.45, 0.0, 0.6);
}
