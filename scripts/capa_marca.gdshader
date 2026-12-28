// A marca de silhueta_marca.gdshader para a capa: a mesma, andando com o pano.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 1;

#include "res://scripts/capa_pano.gdshaderinc"

void vertex() {
	if (viva) {
		ivec2 c = ivec2(CUSTOM0.xy + 0.5);
		VERTEX = texelFetch(posicoes, c, 0).xyz + texelFetch(normais, c, 0).xyz * (grossura * CUSTOM0.z);
	}
}

void fragment() {
	ALPHA = 0.0;
}
