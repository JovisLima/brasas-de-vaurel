// Marca na tela (stencil 1) onde o próprio personagem já aparece. A silhueta (silhueta.gdshader) vem
// depois e não sai nesses pontos: sem isso a perna de trás, a mais de 1 m da arma ou do ombro na linha da câmera, saía
// pintada por cima deles na cor do ofício. É transparente para rodar com o cenário já pronto: atrás da árvore não marca.
// Por cima da marca vai a luz de contorno (personagem_borda.gdshaderinc): de noite, a borda clara que separa o personagem do chão.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 1;

#include "res://scripts/personagem_borda.gdshaderinc"

void fragment() {
	ALBEDO = cor_borda;
	ALPHA = borda_de_luz(NORMAL, VIEW, INV_VIEW_MATRIX);
}
