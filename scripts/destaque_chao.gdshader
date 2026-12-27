// Anel no chão em volta do que abre portais e locais (scripts/destaques.gd): faixa de letras de sino gravada, que acende em
// roda, entre dois fios desiguais; uma onda sai do meio de vez em quando. Por baixo vai a tinta escura da cor, para ler também
// na grama ao sol.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: B nuvem
uniform vec3 cor : source_color = vec3(1.0, 0.65, 0.25);
instance uniform float nivel = 1.0;

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

float risco(vec2 p, vec2 a, vec2 b, float w) {
	vec2 ab = b - a;
	return 1.0 - smoothstep(w * 0.5, w, length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)));
}

// a mesma letra inventada do friso (vfx/friso.gdshader)
float runa(vec2 p, float n) {
	float w = 0.24;
	float x = (acaso(n) - 0.5) * 0.4;
	float lado = acaso(n + 3.1) > 0.5 ? 1.0 : -1.0;
	float r = risco(p, vec2(x, -0.72), vec2(x, 0.72), w);
	r = max(r, risco(p, vec2(x, 0.68), vec2(x + 0.55 * lado, 0.15 + 0.4 * acaso(n + 1.7)), w));
	return max(r, risco(p, vec2(x, -0.1), vec2(x - 0.55 * lado, -0.6 * acaso(n + 9.1)), w));
}

void fragment() {
	vec2 c = (UV - 0.5) * 2.0;
	float r = length(c);
	vec4 g = texture(ruidos, UV * 1.4 + 0.13);
	float bamba = (g.b - 0.5) * 0.035;
	float w = max(fwidth(r), 0.004);
	float fora = smoothstep(0.02 + w, 0.006, abs(r + bamba - 0.93));
	float dentro_fio = smoothstep(0.013 + w, 0.004, abs(r - bamba - 0.655));
	// letras: quem acende é a vez, que dá a volta
	float n = 16.0;
	float u = fract(atan(c.y, c.x) / 6.28318 + 0.5 + TIME * 0.018) * n;
	float v = (r - 0.79) / 0.105;
	float letra = step(abs(v), 1.0) * runa(vec2(fract(u) * 2.0 - 1.0, v * 1.05), floor(u));
	float vez = fract(floor(u) / n * 2.0 - TIME * 0.32);
	float acesa = 0.4 + 0.6 * vez * vez * vez;
	// onda que nasce no meio e morre no anel
	float k = fract(TIME * 0.32);
	float onda = smoothstep(0.07, 0.0, abs(r + bamba - k * 0.68)) * (1.0 - k) * smoothstep(0.0, 0.15, k) * 0.55;
	float halo = smoothstep(1.0, 0.86, r) * smoothstep(0.3, 0.72, r);
	float luz = clamp(max(max(fora, dentro_fio * 0.7) * (0.65 + 0.35 * g.b), letra * acesa) + onda, 0.0, 1.0);
	float tinta = halo * (0.42 + 0.25 * g.b);
	float a = clamp(max(tinta, luz * 0.85), 0.0, 1.0);
	vec3 clara = mix(cor, vec3(1.0, 0.98, 0.92), 0.45 * acesa * max(letra, onda));
	vec3 pinta = mix(cor * 0.2, cor * 0.62, halo * g.b);
	ALBEDO = (mix(pinta * tinta, clara * 1.15, luz)) * nivel;
	ALPHA = a * nivel;
}
