// O lago de lava na boca do vulcão (vida_mapa.gd): crosta escura partida em placas que andam devagar, com a lava viva nas
// frestas e subindo no meio. Mesma cor das rachaduras do chão das Cinzas (chao.gdshader). Malha: disco com UV do topo.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: B nuvem
uniform float raio = 8.0;
varying vec2 v_p;

vec2 sorteio(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

void vertex() {
	v_p = VERTEX.xz;
}

void fragment() {
	float r = length(v_p) / raio;
	float ang = TIME * 0.02;
	vec2 g = vec2(v_p.x * cos(ang) - v_p.y * sin(ang), v_p.x * sin(ang) + v_p.y * cos(ang));
	float n = texture(ruidos, g * 0.05 + TIME * 0.006).b;
	vec2 q = g * 0.42 + (n - 0.5) * 1.6;
	// placas da crosta: distância até a divisa entre duas células
	vec2 c0 = floor(q);
	float d1 = 9.0;
	float d2 = 9.0;
	for (int i = -1; i <= 1; i++) {
		for (int j = -1; j <= 1; j++) {
			vec2 c = c0 + vec2(float(i), float(j));
			vec2 s = sorteio(c);
			float d = length(c + 0.5 + 0.4 * sin(TIME * 0.22 + s * 6.283) - q);
			if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
		}
	}
	float fresta = d2 - d1;
	float quente = smoothstep(0.9, 0.1, r) * 0.6 + (n - 0.4) * 1.1;
	float viva = 1.0 - smoothstep(0.02, mix(0.06, 0.25, clamp(quente, 0.0, 1.0)), fresta);
	float pulso = 0.82 + 0.18 * sin(TIME * 0.9 + n * 9.0);
	vec3 crosta = mix(vec3(0.03, 0.018, 0.016), vec3(0.11, 0.045, 0.03), n);
	vec3 lava = mix(vec3(0.8, 0.07, 0.006), vec3(1.0, 0.3, 0.03), smoothstep(0.35, 1.0, viva)) * pulso;
	vec3 c = mix(crosta, lava * 1.4, smoothstep(0.02, 0.4, viva));
	c += vec3(0.5, 0.07, 0.01) * clamp(quente, 0.0, 1.0) * 0.18;
	c = mix(c, vec3(1.0, 0.52, 0.13) * 1.35, smoothstep(0.93, 1.0, viva) * smoothstep(0.75, 1.1, quente));
	ALBEDO = c;
}
