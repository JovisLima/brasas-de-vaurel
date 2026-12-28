// Marca na tela (stencil 1) onde o próprio personagem já aparece, sem pintar nada. A silhueta (silhueta.gdshader) vem
// depois e não sai nesses pontos: sem isso a perna de trás, a mais de 1 m da arma ou do ombro na linha da câmera, saía
// pintada por cima deles na cor do ofício. É transparente para rodar com o cenário já pronto: atrás da árvore não marca.
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode write, compare_always, 1;

void fragment() {
	ALPHA = 0.0;
}
