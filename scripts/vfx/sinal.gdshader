// Sinal de luz parado no ar em cima de um ponto: divisas que descem uma atrás da outra ("é aqui") ou um ponto de exclamação que
// bate ("perigo"). Fica de pé, de frente para a câmera, e leva por fora a tinta escura da cor, para ler também ao sol.
// Só visual. A malha é um quadrado de 1 m (a escala do nó dá o tamanho). Uso: Festa.sinal (scripts/vfx_mundo/festa.gd).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, B nuvem
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.12, 0.03);
uniform float perigo = 0.0;
uniform float ritmo = 0.75;  // divisas (ou batidas) por segundo
instance uniform float nivel = 1.0;

void vertex() {
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = c + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz), 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

// Distância à beira de um traço de pincel de `a` a `b` (negativa por dentro), com a largura `wa` numa ponta e `wb` na outra.
float traco(vec2 p, vec2 a, vec2 b, float wa, float wb) {
	vec2 d = b - a;
	float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0);
	return length(p - a - d * k) - mix(wa, wb, k);
}

void fragment() {
	vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	float px = max(fwidth(p.x), fwidth(p.y));
	float grao = texture(ruidos, p * 0.21 + vec2(0.13, 0.4)).b;
	float fio = texture(ruidos, vec2(p.x * 0.4, p.y * 0.14 + TIME * 0.45)).r;
	p += (grao - 0.5) * 0.06;
	float cheio = 0.0;
	float miolo = 0.0;
	float tinta = 0.0;
	if (perigo > 0.5) {
		float bate = exp(-fract(TIME * ritmo) * 4.5);
		p /= 1.0 + 0.1 * bate;
		float d = min(traco(p, vec2(0.0, 0.66), vec2(0.0, -0.26), 0.17, 0.06), length(p - vec2(0.0, -0.66)) - 0.13);
		cheio = smoothstep(px, -px, d);
		miolo = smoothstep(-0.015, -0.08 + 0.03 * bate, d) * (0.35 + 0.65 * bate + 0.3 * fio);
		tinta = smoothstep(0.17, 0.0, d);
	} else {
		float anda = fract(TIME * ritmo);
		for (int i = 0; i < 3; i++) {
			float k = (float(i) + anda) / 3.0;
			// nasce fina no alto, engrossa ao descer e se desfaz em cima do alvo
			float vida = smoothstep(0.02, 0.3, k) * smoothstep(1.0, 0.8, k);
			vec2 q = vec2(abs(p.x), p.y - mix(0.52, -0.86, k));
			float d = traco(q, vec2(0.0), vec2(0.62, 0.4) * mix(0.72, 1.0, k), mix(0.07, 0.12, k), 0.012);
			cheio = max(cheio, smoothstep(px, -px, d) * vida);
			miolo = max(miolo, smoothstep(-0.01, -0.07, d) * vida * (0.4 + 0.6 * k + 0.3 * fio));
			tinta = max(tinta, smoothstep(0.13, 0.0, d) * vida);
		}
	}
	miolo = clamp(miolo, 0.0, 1.0);
	float a = max(tinta * (0.5 + 0.25 * grao), cheio * 0.96);
	vec3 c = mix(mix(cor_borda, cor_luz * (0.72 + 0.4 * fio), cheio), cor_miolo * 1.1, miolo * cheio);
	ALBEDO = c * a * nivel;
	ALPHA = clamp(a, 0.0, 1.0) * nivel;
}
