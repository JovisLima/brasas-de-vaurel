// Chão dos biomas: oito texturas pintadas, misturadas pelo peso de cada vértice.
// COLOR = pesos 0–3, CUSTOM0 = pesos 4–7, CUSTOM1.x = brilho (manchas), CUSTOM1.y = terra seca da beira,
// CUSTOM1.z = encosta íngreme (vira rocha, lida de lado para não esticar).
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D t0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t4 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t5 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t6 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t7 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float escala = 0.111;
uniform vec3 terra_seca : source_color = vec3(0.45, 0.38, 0.31);

varying vec3 mundo;
varying vec4 w0;
varying vec4 w1;
varying vec3 extra;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w0 = COLOR;
	w1 = CUSTOM0;
	extra = CUSTOM1.xyz;
}

// Duas leituras (uma girada e maior) misturadas por ruído: a repetição some.
vec3 ler(sampler2D t, vec2 uv, vec2 dx, vec2 dy, vec2 uv2, vec2 dx2, vec2 dy2, float m) {
	vec3 a = textureGrad(t, uv, dx, dy).rgb;
	vec3 b = textureGrad(t, uv2, dx2, dy2).rgb;
	return mix(a, b, m);
}

void fragment() {
	vec2 uv = mundo.xz * escala;
	mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 uv2 = giro * uv * 0.73 + vec2(0.37, 0.61);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 dx2 = dFdx(uv2);
	vec2 dy2 = dFdy(uv2);
	float m = smoothstep(0.35, 0.65, texture(ruido, mundo.xz * 0.012).r);
	vec3 cor = vec3(0.0);
	float soma = 0.0;
	if (w0.r > 0.004) { cor += ler(t0, uv, dx, dy, uv2, dx2, dy2, m) * w0.r; soma += w0.r; }
	if (w0.g > 0.004) { cor += ler(t1, uv, dx, dy, uv2, dx2, dy2, m) * w0.g; soma += w0.g; }
	if (w0.b > 0.004) { cor += ler(t2, uv, dx, dy, uv2, dx2, dy2, m) * w0.b; soma += w0.b; }
	if (w0.a > 0.004) { cor += ler(t3, uv, dx, dy, uv2, dx2, dy2, m) * w0.a; soma += w0.a; }
	if (w1.r > 0.004) { cor += ler(t4, uv, dx, dy, uv2, dx2, dy2, m) * w1.r; soma += w1.r; }
	if (w1.g > 0.004) { cor += ler(t5, uv, dx, dy, uv2, dx2, dy2, m) * w1.g; soma += w1.g; }
	if (w1.b > 0.004) { cor += ler(t6, uv, dx, dy, uv2, dx2, dy2, m) * w1.b; soma += w1.b; }
	if (w1.a > 0.004) { cor += ler(t7, uv, dx, dy, uv2, dx2, dy2, m) * w1.a; soma += w1.a; }
	cor /= max(soma, 0.0001);
	// mais calmo que a arte crua, para combinar com os modelos e não brigar com a interface
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(cinza), cor, 0.82 - 0.25 * w1.b);
	cor *= 0.84 * extra.x;
	// encostas íngremes: rocha da Pedreira, projetada de lado, com veios horizontais mais escuros
	if (extra.z > 0.01) {
		vec2 uvl = vec2(mundo.x + mundo.z, mundo.y * 1.3) * escala * 1.6;
		vec3 rocha = textureGrad(t2, uvl, dFdx(uvl), dFdy(uvl)).rgb;
		float veio = 0.82 + 0.18 * sin(mundo.y * 2.3 + texture(ruido, mundo.xz * 0.03).r * 6.0);
		rocha = mix(vec3(dot(rocha, vec3(0.299, 0.587, 0.114))), rocha, 0.6) * vec3(0.92, 0.84, 0.78) * veio * 0.9;
		cor = mix(cor, rocha, extra.z);
	}
	cor = mix(cor, terra_seca, extra.y);
	ALBEDO = cor;
	ROUGHNESS = 0.95;
	// brasas do Campo de Cinzas brilham um pouco
	if (w1.g > 0.004) {
		vec3 c5 = textureGrad(t5, uv, dx, dy).rgb;
		float brasa = smoothstep(0.35, 0.7, c5.r - max(c5.g, c5.b));
		EMISSION = vec3(1.0, 0.35, 0.08) * brasa * w1.g * 1.2;
	}
}
