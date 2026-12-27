// Cabeça do malho do Ivo em brasa (forja nível 3): passe por cima (material_overlay) que esquenta só o ferro. A cor sai
// da própria textura (o vão fica vermelho escuro, a quina clara laranja) e não passa do branco: fica fosco, sem
// estourar no brilho da tela.
shader_type spatial;
render_mode unshaded, blend_mix, cull_back, depth_draw_never, shadows_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 vermelho : source_color = vec4(0.62, 0.11, 0.03, 1.0);
uniform vec4 laranja : source_color = vec4(1.0, 0.52, 0.14, 1.0);
// onde a cabeça começa e onde já está quente, na altura do arquivo (0 = pé do cabo, 1 = topo)
uniform vec2 cabeca = vec2(0.66, 0.74);

varying float alto;

void vertex() {
	alto = VERTEX.y;
	// um milímetro para fora: fica por cima da própria peça sem piscar
	VERTEX += NORMAL * 0.0015;
}

void fragment() {
	float claro = dot(texture(textura, UV).rgb, vec3(0.3, 0.6, 0.1));
	ALBEDO = mix(vermelho.rgb, laranja.rgb, smoothstep(0.04, 0.27, claro));
	ALPHA = 0.92 * smoothstep(cabeca.x, cabeca.y, alto);
}
