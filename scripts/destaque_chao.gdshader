// Anel no chão em volta do que abre portais e locais (scripts/destaques.gd): o desenho do sino gira devagar
// e uma onda sai do meio. Por baixo vai uma sombra macia, para a linha clara ler também na grama ao sol.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D desenho : source_color, repeat_disable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(1.0, 0.65, 0.25);
instance uniform float nivel = 1.0;

void fragment() {
	vec2 c = UV - 0.5;
	float r = length(c) * 2.0;
	float g = TIME * 0.18;
	vec2 q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * c;
	float linha = texture(desenho, q + 0.5).a;
	float pulso = 0.5 + 0.5 * sin(TIME * 2.2);
	// onda que nasce no meio e morre no anel
	float t = fract(TIME * 0.4);
	float onda = smoothstep(0.09, 0.0, abs(r - t * 0.82)) * (1.0 - t) * 0.6;
	float halo = smoothstep(1.0, 0.72, r) * smoothstep(0.35, 0.8, r);
	float luz = clamp(linha * (1.1 + 0.5 * pulso) + onda, 0.0, 1.0);
	float brilho = halo * (0.22 + 0.16 * pulso);
	float sombra = halo * 0.42;
	float a = clamp(luz + brilho + sombra, 0.0, 1.0);
	vec3 claro = mix(cor, vec3(1.0), 0.22 * linha) * (1.25 + 0.35 * pulso);
	ALBEDO = mix(cor * 0.12, claro, clamp((luz + brilho) / max(a, 0.001), 0.0, 1.0));
	ALPHA = a * nivel;
}
