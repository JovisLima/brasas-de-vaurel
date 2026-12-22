// Facho de névoa acesa sobre o colosso: coluna macia, sem bordas retas, que some em cima e embaixo
// e se mexe como fumaça (no lugar do cilindro de cor lisa).
shader_type spatial;
// fog_disabled: na soma, a névoa da cena entrava até onde a coluna é transparente e desenhava um cano de vidro
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.22);
uniform float forca = 0.55;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// borda macia: mais forte no meio da coluna vista de frente
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	// na lateral do CylinderMesh o UV.y vai só de 0 (topo) a 0,5 (pé); a outra metade é das tampas
	float alto = UV.y * 2.0;
	float fim = smoothstep(0.0, 0.16, 1.0 - alto) * smoothstep(0.0, 0.08, alto);
	float fumo = ruido(vec2(UV.x * 8.0, alto * 6.0 + TIME * 0.35)) * 0.6 + ruido(vec2(UV.x * 3.0, alto * 2.0 - TIME * 0.2)) * 0.4;
	ALBEDO = cor * forca * borda * fim * (0.55 + 0.6 * fumo);
}
