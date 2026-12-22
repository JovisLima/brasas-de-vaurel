// Bandeirinhas da festa: balançam presas pelo cordão (UV.y = 0 no cordão, 1 na ponta).
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

void vertex() {
	float f = TIME * 2.3 + VERTEX.x * 1.3 + VERTEX.z * 1.1;
	VERTEX += NORMAL * sin(f) * 0.13 * UV.y;
	VERTEX.y += (sin(TIME * 1.2 + VERTEX.x * 0.4) * 0.04);
}

void fragment() {
	// pano desbotado: um pouco mais escuro junto do cordão
	ALBEDO = COLOR.rgb * mix(0.78, 1.0, UV.y);
	// o sol atravessa o pano: de costas para a luz ele não vira silhueta preta
	BACKLIGHT = COLOR.rgb * 0.6;
	ROUGHNESS = 0.95;
}
