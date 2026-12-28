// Silhueta do jogador atrás de árvore, rocha ou telhado. Compara com a profundidade da cena e só pinta quando o
// que está na frente fica a mais de `folga` metros: assim o braço, a roupa, o cabelo e a arma do próprio jogador
// não contam. (Com o teste de profundidade invertido, a cor do ofício era pintada em cima da pele e da calça.)
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;  // 1 = mascote na frente (inimigo_tripo.shader_amigo): ele não conta como tampa

uniform vec4 cor : source_color = vec4(1.0, 0.6, 0.25, 0.42);
uniform float folga = 1.1;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest, repeat_disable;

void fragment() {
	float d = texture(profundidade, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, d) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, d);
#endif
	vec4 cena = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float frente = cena.z / cena.w - VERTEX.z;  // z cresce em direção à câmera
	ALBEDO = cor.rgb;
	ALPHA = cor.a * step(folga, frente);
}
