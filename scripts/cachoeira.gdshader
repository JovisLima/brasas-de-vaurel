// Cachoeira: faixas brancas descendo depressa sobre o azul, mais transparente nas bordas.
shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never;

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
}
