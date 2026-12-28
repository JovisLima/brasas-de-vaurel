// Silhueta da capa quando árvore, rocha ou telhado tampa o jogador: a mesma conta de silhueta.gdshader, andando com o pano.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 1;  // 1 = não conta como tampa: o próprio corpo (silhueta_marca), os mascotes (inimigo_tripo.shader_amigo) e as pedras do golpe (vfx/laje e outras)

#include "res://scripts/capa_pano.gdshaderinc"

uniform vec4 cor : source_color = vec4(1.0, 0.6, 0.25, 0.42);
uniform float folga = 1.1;
uniform sampler2D profundidade : hint_depth_texture, filter_nearest, repeat_disable;

void vertex() {
	if (viva) {
		ivec2 c = ivec2(CUSTOM0.xy + 0.5);
		VERTEX = texelFetch(posicoes, c, 0).xyz + texelFetch(normais, c, 0).xyz * (grossura * CUSTOM0.z);
	}
}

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
