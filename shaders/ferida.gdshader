// O fundo do abismo das Fendas Profundas: um mar de névoa azul que anda devagar, com a Ferida acesa por baixo dele.
// Um plano só, sem luz; `forca` sobe a cada andar. O desenho de onde ela está aberta é o mesmo de cidade_funda.gdshader.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 nevoa : source_color = vec3(0.2, 0.25, 0.36);
uniform vec3 brasa : source_color = vec3(1.0, 0.34, 0.22);
uniform vec3 funda : source_color = vec3(0.5, 0.06, 0.07);
uniform float forca = 1.0;
uniform float raio = 120.0;
uniform vec3 origem = vec3(0.0);

varying vec3 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origem;
}

void fragment() {
	vec2 p = mundo.xz;
	float aberta = smoothstep(0.54, 0.72, texture(ruido, p / 150.0).r);
	vec2 torto = vec2(texture(ruido, p / 70.0 + TIME * 0.003).r, texture(ruido, p / 70.0 + 0.37).r) - 0.5;
	float veio = abs(texture(ruido, p / 95.0 + torto * 0.2).r - 0.5) * 2.0;
	float nuvem = texture(ruido, p / 80.0 + torto * 0.25 + vec2(TIME * 0.006, -TIME * 0.004)).r;
	float fina = texture(ruido, p / 26.0 - torto * 0.4 + vec2(-TIME * 0.008, TIME * 0.005)).r;
	float respira = 0.85 + 0.15 * sin(TIME * 0.8 + nuvem * 9.0);
	vec3 c = nevoa * (0.62 + 0.5 * nuvem + 0.2 * (fina - 0.5));
	// a brasa aparece onde a névoa rareia, espalhada como luz atrás de fumaça
	float rala = 1.0 - smoothstep(0.35, 0.75, nuvem + 0.3 * (fina - 0.5));
	c = mix(c, funda * (0.6 + 0.8 * rala), aberta * (0.1 + 0.4 * rala) * min(forca, 1.4) * (0.2 + 0.25 * forca));
	c += brasa * exp(-veio * 11.0) * aberta * (0.2 + 0.8 * rala) * respira * forca * 0.42;
	float beira = 1.0 - smoothstep(raio * 0.55, raio, length(p));
	ALBEDO = mix(nevoa, c, beira);
}
