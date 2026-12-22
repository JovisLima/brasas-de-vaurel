// Cachoeira: faixas brancas descendo depressa sobre o azul, mais transparente nas bordas.
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;
#include "res://scripts/clima.gdshaderinc"

uniform vec3 agua : source_color = vec3(0.55, 0.72, 0.8);
uniform vec3 espuma : source_color = vec3(0.96, 0.98, 1.0);

float ruido(vec2 p) {
	return fract(sin(dot(floor(p), vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float faixa = ruido(vec2(uv.x * 14.0, 0.0));
	float desce = fract(uv.y * 1.5 - TIME * (1.4 + faixa * 0.8) + faixa * 7.0);
	float risco = smoothstep(0.35, 0.95, desce) * (0.5 + 0.5 * faixa);
	vec3 cor = mix(agua, espuma, clamp(risco + uv.y * 0.12, 0.0, 1.0));
	float borda = smoothstep(0.0, 0.18, uv.x) * smoothstep(1.0, 0.82, uv.x);
	ALBEDO = cor;
	ALPHA = (0.55 + 0.4 * risco) * borda;
	// clima: a queda congela em pingentes parados; no calor sobra um fio d'água
	float pingente = 0.5 + 0.5 * sin(uv.x * 40.0 + 2.0 * sin(uv.x * 13.0));
	ALBEDO = mix(ALBEDO, mix(vec3(0.42, 0.6, 0.7), vec3(0.85, 0.92, 0.95), pingente), clima_agua.x);
	ALPHA = mix(ALPHA, borda * 0.95, clima_agua.x);
	ALPHA *= 1.0 - clima_agua.y * smoothstep(0.02, 0.12, abs(uv.x - 0.5));
}
