// A cidade dos sineiros no abismo das Fendas Profundas: torres e aquedutos que somem na névoa azul conforme descem,
// com a Ferida acesa por baixo e janelinhas de luz quente. Sem luz da cena: a conta é aqui, e custa pouco.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D cor : source_color, filter_linear_mipmap;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 nevoa : source_color = vec3(0.2, 0.25, 0.36);
uniform vec3 brasa : source_color = vec3(1.0, 0.34, 0.22);
uniform float forca = 1.0;
/// Alturas (no mundo) em que a névoa começa e em que ela toma tudo.
uniform float topo = -6.0;
uniform float fundo = -44.0;
/// O mundo do andar começa aqui (o fogo do plano de baixo usa o mesmo desenho).
uniform vec3 origem = vec3(0.0);

varying vec3 mundo;
varying vec3 normal_mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - origem;
	normal_mundo = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float sorte(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void fragment() {
	vec3 n = normalize(normal_mundo);
	vec3 pedra = texture(cor, UV).rgb;
	float luz = 0.35 + 0.65 * max(dot(n, normalize(vec3(-0.35, 0.8, 0.45))), 0.0);
	// silhueta escura contra a névoa mais clara, como tinta
	vec3 c = pedra * mix(vec3(0.5, 0.58, 0.8), nevoa * 3.4, 0.4) * luz * 0.34;
	// clarão da Ferida: por baixo e só perto de onde ela está aberta
	float aberta = smoothstep(0.52, 0.68, texture(ruido, mundo.xz / 150.0).r);
	float baixo = smoothstep(topo, fundo, mundo.y);
	c += pedra * brasa * forca * aberta * (0.25 + 0.75 * max(0.5 - n.y, 0.0)) * smoothstep(topo - 8.0, fundo + 6.0, mundo.y) * 0.55;
	// janelas acesas, só nas paredes
	vec3 lado = abs(n);
	vec2 parede = lado.x > lado.z ? mundo.zy : mundo.xy;
	vec2 casa = floor(parede / vec2(2.2, 3.1));
	vec2 f = (fract(parede / vec2(2.2, 3.1)) - 0.5) * vec2(2.2, 3.1);
	float acesa = step(0.9, sorte(vec3(casa, floor(dot(mundo.xz, vec2(0.13, 0.17))))));
	float vela = acesa * step(lado.y, 0.4) * smoothstep(0.34, 0.06, length(f * vec2(1.0, 0.55)));
	float longe = smoothstep(45.0, 150.0, length(VERTEX));
	float quanto = max(pow(clamp(baixo, 0.0, 1.0), 0.9), longe * 0.92);
	vec3 ar = nevoa * (0.75 + 0.5 * texture(ruido, mundo.xz / 60.0 + vec2(TIME * 0.004, 0.0)).r) + brasa * aberta * forca * 0.14 * baixo;
	ALBEDO = mix(c, ar, quanto) + vec3(1.0, 0.66, 0.3) * vela * (1.0 - quanto) * 1.3;
}
