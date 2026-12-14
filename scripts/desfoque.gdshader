// Fundo das conversas: o mundo atrás fica desfocado, escuro e com as bordas mais fechadas.
shader_type canvas_item;

uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform float desfoque = 2.6;
uniform float escuro = 0.55;

void fragment() {
	vec3 c = textureLod(tela, SCREEN_UV, desfoque).rgb;
	float v = smoothstep(0.25, 0.95, distance(SCREEN_UV, vec2(0.5, 0.55)));
	c *= (1.0 - escuro) * (1.0 - 0.55 * v);
	c = mix(c, c * vec3(1.0, 0.86, 0.74), 0.35);
	COLOR = vec4(c, 1.0);
}
