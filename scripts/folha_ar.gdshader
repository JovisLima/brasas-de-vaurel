// Folha que o vento leva (vida_mapa.gd): silhueta de folha num quadro só, com nervura, que rodopia e recebe a luz da cena.
// Partícula: INSTANCE_CUSTOM.x = giro. COLOR.a = nascer e sumir (encolhe em vez de ficar transparente).
shader_type spatial;
render_mode cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform vec3 cor_a : source_color = vec3(0.3, 0.34, 0.12);
uniform vec3 cor_b : source_color = vec3(0.62, 0.6, 0.26);
varying flat vec2 v_s;

vec3 roda(vec3 p, vec3 e, float a) {
	return p * cos(a) + cross(e, p) * sin(a) + e * dot(e, p) * (1.0 - cos(a));
}

void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.618034 + 0.137);  // só o número da partícula: aqui NODE_POSITION_WORLD é a posição dela, que anda
	float s2 = fract(s * 57.31);
	v_s = vec2(s, s2);
	// balança de um lado para o outro e às vezes dá a volta inteira
	float t = TIME * mix(1.4, 2.8, s2) + s * 40.0;
	vec3 eixo = normalize(vec3(cos(s * 6.283), 0.35, sin(s * 6.283)));
	float a = INSTANCE_CUSTOM.x * 0.6 + sin(t) * 1.1 + t * 0.35;
	VERTEX = roda(VERTEX, eixo, a) * smoothstep(0.0, 0.5, COLOR.a) * mix(0.75, 1.25, s2);
	NORMAL = roda(vec3(0.0, 0.0, 1.0), eixo, a);
}

void fragment() {
	float x = abs(UV.y - 0.5) * 2.0;
	float y = UV.x;
	float larga = pow(max(sin(3.14159 * clamp(y * 1.06, 0.0, 1.0)), 0.0), 0.8) * (1.12 - 0.5 * y);
	float cabo = step(0.88, y) * step(x, 0.07);
	if (x > larga && cabo < 0.5) {
		discard;
	}
	vec3 c = mix(cor_a, cor_b, v_s.x);
	c *= 1.0 - 0.13 * (0.5 + 0.5 * sin((y * 7.0 - x * 2.4) * 6.28318));
	c = mix(c, c * 1.4 + 0.04, smoothstep(0.16, 0.05, x) * 0.6);
	c = mix(c, c * 0.6, smoothstep(larga - 0.3, larga, x) * 0.6);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		c *= 0.85;
	}
	ALBEDO = c;
	EMISSION = c * 0.05;
	ROUGHNESS = 1.0;
}
