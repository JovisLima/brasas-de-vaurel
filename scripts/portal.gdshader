// Véu de portal (Fenda, Arena): redemoinho de névoa acesa com miolo fundo e beira viva, no lugar do disco
// de cor lisa que estourava em branco. Vai num QuadMesh; `cor` é a do portal.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 cor : source_color = vec3(0.45, 0.25, 0.75);
uniform float forca = 1.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 c = (UV - 0.5) * 2.0;
	float r = length(c);
	// gira mais depressa perto do meio; o ruído é lido em volta do círculo, sem emenda no ângulo
	float g = 3.2 * (1.0 - r) + TIME * 0.7;
	vec2 q = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * c;
	float n = ruido(q * 3.0 + 7.0) * 0.6 + ruido(q * 7.0 - TIME * 0.3) * 0.4;
	float fio = smoothstep(0.52, 0.78, n);
	float beira = smoothstep(0.55, 0.88, r + (n - 0.5) * 0.25);
	vec3 fundo = cor * 0.16;
	vec3 brilho = mix(cor, vec3(1.0), 0.25) * forca;
	ALBEDO = mix(fundo, brilho, clamp(fio * 0.75 + beira * 0.7, 0.0, 1.0));
	ALPHA = 1.0 - smoothstep(0.82, 1.0, r + (n - 0.5) * 0.2);
}
