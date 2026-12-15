// Contorno por casco invertido: a malha crescida pela normal, só as costas, numa cor lisa.
// Vai como material_overlay (ou next_pass) em personagens e inimigos para destacar do chão.
shader_type spatial;
// world_vertex_coords: a espessura é em metros no mundo, qualquer que seja a escala do modelo
// (modelos importados em escala pequena e aumentados no nó ganhavam espinhos enormes)
render_mode unshaded, cull_front, shadows_disabled, depth_draw_opaque, fog_disabled, world_vertex_coords;

uniform vec4 cor : source_color = vec4(0.08, 0.05, 0.05, 1.0);
uniform float espessura = 0.025;

void vertex() {
	VERTEX += normalize(NORMAL) * espessura;
}

void fragment() {
	ALBEDO = cor.rgb;
}
