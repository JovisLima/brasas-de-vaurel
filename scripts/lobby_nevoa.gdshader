shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
// Um lençol de névoa do lobby: passa devagar entre o terraço e a pintura e some nas bordas.
#include "res://scripts/lobby_tom.gdshaderinc"

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec4 cor = vec4(0.86, 0.72, 0.68, 0.6);
uniform float veloc = 0.012;
uniform float passo = 0.0;  // desencontra um lençol do outro
uniform float escala = 1.0;

void fragment() {
	vec2 p = UV * vec2(3.0, 1.0) * escala;
	float a = texture(ruido, p * 0.32 + vec2(TIME * veloc + passo, passo * 0.7)).r;
	float b = texture(ruido, p * 0.8 + vec2(TIME * veloc * 1.7 - passo, passo)).r;
	float t = a * 0.65 + b * 0.45;
	float borda = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	// cheia embaixo, desfiada em cima
	float alto = smoothstep(0.02, 0.75, UV.y + (t - 0.5) * 0.7) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.86, UV.y);
	ALBEDO = cor_pintada(cor.rgb * (0.86 + 0.24 * t), OUTPUT_IS_SRGB);
	ALPHA = clamp(smoothstep(0.32, 0.75, t) * borda * alto * cor.a, 0.0, 1.0);
}
