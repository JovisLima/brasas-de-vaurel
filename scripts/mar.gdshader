// Mar pintado à mão, em tons de pedra e musgo (paleta fosca de 14/12, antes era turquesa de desenho): faixas de cor pela profundidade (turquesa na beira,
// azul fundo longe), espuma branca batendo na costa, ondinhas desenhadas e brilhos pequenos.
// COLOR.r traz a profundidade do fundo naquele ponto: (nível do mar - chão + 1) / 10; COLOR.g, a distância
// até a costa (/ 60 m), que dá as faixas de cor.
shader_type spatial;
render_mode cull_disabled, depth_draw_always, specular_disabled;

uniform vec3 beira : source_color = vec3(0.47, 0.64, 0.58);
uniform vec3 raso : source_color = vec3(0.31, 0.5, 0.52);
uniform vec3 meio : source_color = vec3(0.22, 0.37, 0.46);
uniform vec3 fundo : source_color = vec3(0.15, 0.25, 0.36);
uniform vec3 espuma : source_color = vec3(0.86, 0.85, 0.78);

varying vec3 mundo;
varying float prof;
varying float aberto;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	prof = COLOR.r * 10.0 - 1.0;
	aberto = COLOR.g;
	VERTEX.y += 0.05 * sin(TIME * 1.1 + mundo.x * 0.35 + mundo.z * 0.25);
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	// a beira treme um pouco (ruído), para a costa não ficar reta como a grade
	float tremor = (ruido(p * 0.35 + vec2(t * 0.15, -t * 0.1)) - 0.5) * 0.9;
	float d = prof + tremor;
	// faixas de cor bem marcadas, como pintura em camadas: pela distância da costa e pela profundidade
	float a = aberto * 60.0 + tremor * 3.0;
	vec3 cor = fundo;
	cor = mix(meio, cor, smoothstep(30.0, 34.0, a));
	cor = mix(raso, cor, smoothstep(13.0, 16.0, a));
	// turquesa colado na costa e em todo raso (os vaus dos colossos)
	cor = mix(beira, cor, min(smoothstep(5.0, 7.0, a), smoothstep(1.6, 2.4, d)));
	// manchas grandes e suaves, para o azul não ficar chapado
	cor *= 0.93 + 0.1 * ruido(p * 0.04 + vec2(t * 0.01, 0.0));
	// pinceladas largas e mornas por cima (o mar pintado não é uma cor de plástico)
	float pincel = ruido(p * vec2(0.09, 0.22) + vec2(ruido(p * 0.05) * 3.0, 0.0));
	cor = mix(cor, cor * vec3(1.06, 1.02, 0.94), smoothstep(0.45, 0.8, pincel) * 0.6);
	// ondinhas desenhadas: traços curtos que andam devagar, mais visíveis longe da costa
	vec2 q = p * vec2(0.22, 0.5) + vec2(t * 0.25, t * 0.08);
	float linha = sin(q.y * 3.0 + 1.2 * sin(q.x * 0.7));
	float corte = smoothstep(0.76, 0.84, ruido(p * vec2(0.3, 0.35) + vec2(-t * 0.04, t * 0.03)));
	float onda = smoothstep(0.93, 0.98, linha) * corte * smoothstep(0.8, 2.0, d);
	cor = mix(cor, vec3(0.7, 0.78, 0.78), onda * 0.16);
	// espuma da costa: uma faixa colada na areia e outra que vai e volta
	float vai = 0.9 + 0.5 * sin(t * 1.4 + ruido(p * 0.2) * 6.0);
	float esp1 = 1.0 - smoothstep(0.35, 0.7, d);
	float esp2 = smoothstep(vai - 0.2, vai, d) * (1.0 - smoothstep(vai, vai + 0.2, d));
	float esp = max(esp1, esp2 * step(0.35, ruido(p * 1.3 + vec2(t * 0.3, 0.0))));
	cor = mix(cor, espuma, esp);
	// brilhos pequenos: pontinhos que piscam
	vec2 cel = floor(p * 1.6);
	float h = hash(cel);
	vec2 dentro = fract(p * 1.6) - 0.5;
	float pisca = step(0.993, h) * (0.5 + 0.5 * sin(t * 3.0 + h * 40.0));
	float brilho = pisca * (1.0 - smoothstep(0.03, 0.09, length(dentro))) * smoothstep(1.0, 2.0, d);
	ALBEDO = cor;
	EMISSION = vec3(1.0, 1.0, 0.95) * brilho * 1.2 + espuma * esp * 0.12;
	ROUGHNESS = 1.0;
	ALPHA = mix(0.96, 1.0, esp);
}
