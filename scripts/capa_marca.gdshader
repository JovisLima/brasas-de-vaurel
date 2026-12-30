// A marca de silhueta_marca.gdshader para a capa: a mesma, andando com o pano.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 1;

#include "res://scripts/capa_pano.gdshaderinc"
#include "res://scripts/personagem_borda.gdshaderinc"

void vertex() {
	if (viva) {
		ivec2 c = ivec2(CUSTOM0.xy + 0.5);
		NORMAL = texelFetch(normais, c, 0).xyz;
		VERTEX = texelFetch(posicoes, c, 0).xyz + texelFetch(normais, c, 0).xyz * (grossura * CUSTOM0.z);
	}
}

void fragment() {
	ALBEDO = cor_borda;
	ALPHA = borda_de_luz(NORMAL, VIEW, INV_VIEW_MATRIX);
}
