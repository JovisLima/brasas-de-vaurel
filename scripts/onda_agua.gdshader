// Anéis na superfície da água quando alguém entra ou anda nela (natureza_viva.gd).
// INSTANCE_CUSTOM: r = idade (0 nasce, 1 some), g = força.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 cor : source_color = vec3(0.86, 0.91, 0.9);
varying vec2 vida;

void vertex() {
	vida = INSTANCE_CUSTOM.rg;
}

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	// borda tremida, de pincel: o anel não é um círculo de compasso
	float tremor = 0.03 * sin(a * 5.0 + vida.y * 20.0) + 0.02 * sin(a * 11.0 - 1.3);
	float frente = mix(0.12, 0.9, 1.0 - pow(1.0 - vida.x, 1.7));
	float grosso = mix(0.09, 0.035, vida.x);
	float anel = 1.0 - smoothstep(grosso * 0.4, grosso, abs(r + tremor - frente));
	float dentro = 1.0 - smoothstep(grosso * 0.3, grosso * 0.8, abs(r + tremor - frente * 0.58));
	float falha = 0.65 + 0.35 * sin(a * 3.0 + vida.y * 31.0);
	ALBEDO = cor;
	ALPHA = clamp((anel + dentro * 0.5) * falha * vida.y * (1.0 - vida.x) * 0.75, 0.0, 1.0);
}
