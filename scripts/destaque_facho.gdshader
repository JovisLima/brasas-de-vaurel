// Coluna de luz sobre o que abre portais e locais (scripts/destaques.gd): forte no pé, some no alto,
// com fios que sobem. Vai num cilindro sem tampas.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(1.0, 0.65, 0.25);
uniform float forca = 0.5;
instance uniform float nivel = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	// na lateral do CylinderMesh o UV.y vai de 0 (topo) a 0,5 (pé)
	float pe = clamp(UV.y * 2.0, 0.0, 1.0);
	float alto = pow(pe, 1.4) * smoothstep(1.0, 0.93, pe);
	float fio = ruido(vec2(UV.x * 26.0, pe * 2.5 + TIME * 0.5));
	float pulso = 0.85 + 0.15 * sin(TIME * 2.2);
	ALBEDO = cor * forca * borda * alto * (0.45 + 0.75 * fio) * pulso * nivel;
}
