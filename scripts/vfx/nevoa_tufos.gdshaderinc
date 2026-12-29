// A fumaça de que os monstros da névoa são feitos (scripts/nevoa_corpo.gd): dezenas de tufos presos aos ossos, numa malha só.
// Cada tufo é um quadro virado para a câmera, com volume de mentira (a luz da cena bate nele, como em fumaca_ar.gdshader), que
// nasce no corpo, incha, se rasga e fica para trás de quem anda. Sem estado: a idade sai do relógio, então não há emissor.
//   VERTEX  o ponto do corpo (já movido pelos ossos); NORMAL para fora dele; UV a quina do quadro
//   UV2.x   raio (no tamanho do arquivo), .y sorteio
//   COLOR.r 1 = fiapo (se solta e sobe), 0 = corpo (fica); .g perto da brasa; .b lugar na fila de quem some de longe

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos.png, B = nuvem
uniform vec3 cor : source_color = vec3(0.2, 0.18, 0.25);
uniform vec3 cor_clara : source_color = vec3(0.5, 0.48, 0.58);
uniform vec3 cor_brasa : source_color = vec3(1.0, 0.42, 0.12);
uniform float brasa = 0.0;
uniform float alfa = 0.85;
uniform float tam = 1.0;
uniform float quantos = 1.0;  // qualidade: fração dos tufos
uniform float luar = 0.05;  // quanto se lê no escuro
uniform vec3 arrasto = vec3(0.0);  // m/s, contra o andar
uniform float fim = 0.0;  // morte: 0 inteiro, 1 a fumaça já se foi
uniform float brilho = 0.0;
uniform float preparo = 0.0;
uniform vec3 cor_preparo = vec3(1.0, 0.3, 0.08);

varying vec2 v_uv;
varying vec2 v_giro;
varying vec4 v_i;  // idade, sorteio da volta, alfa, brasa

#ifdef MORTE
instance uniform float progresso = 0.0;
instance uniform float altura_min = 0.0;
instance uniform float altura_max = 1.0;
#endif

float acaso(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float s = UV2.y;
	float fiapo = COLOR.r;
	float some = fim;
#ifdef MORTE
	some = max(some, progresso);
#endif
	float vida = mix(2.4, 1.25, fiapo) * (0.75 + 0.5 * s);
	float ciclo = TIME / vida + s * 17.31;
	float k = fract(ciclo);
	float h = acaso(floor(ciclo) + s * 91.7);
	float escala = length(MODEL_MATRIX[0].xyz);
	float r = UV2.x * escala * tam * (0.85 + 0.3 * h);
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float longe = distance(w, CAMERA_POSITION_WORLD);
	// de longe, metade dos tufos, maiores: a mesma nuvem com menos pintura por cima
	float fica = quantos * mix(1.0, 0.45, smoothstep(14.0, 34.0, longe));
	float ha = step(COLOR.b, fica);
	r *= 1.0 + 0.45 * (1.0 - fica);
	vec3 fora = normalize(mat3(MODEL_MATRIX) * NORMAL);
	w += fora * r * (0.1 + k * mix(0.25, 0.8, fiapo));
	w.y += r * k * mix(0.35, 1.9, fiapo);
	w += arrasto * k * vida * mix(0.05, 0.24, fiapo);
	w += vec3(sin(TIME * 1.7 + s * 40.0), 0.0, cos(TIME * 1.3 + s * 23.0)) * r * (0.08 + 0.3 * k * fiapo);
	w += (fora * 1.3 + vec3(0.0, 1.9, 0.0)) * r * some * some * (1.6 + h);
	float raio = r * mix(mix(0.85, 1.15, k), mix(0.55, 1.6, k), fiapo) * (1.0 + 0.9 * some) * ha;
	float a = (h - 0.5) * 6.283 + (s - 0.5) * k * 2.0;
	v_uv = UV - 0.5;
	v_giro = vec2(cos(a), sin(a));
	float viva = smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.62, 1.0, k));
	v_i = vec4(k * mix(0.55, 1.0, fiapo), h, alfa * viva * (1.0 - smoothstep(0.45, 1.0, some)), COLOR.g * (1.0 - some));
	vec4 v = VIEW_MATRIX * vec4(w, 1.0);
	vec2 q = v_uv * vec2(2.0, -2.0) * raio;
	// correndo, o tufo estica no rumo de quem corre
	vec2 rumo = (VIEW_MATRIX * vec4(arrasto, 0.0)).xy;
	float pressa = length(rumo);
	if (pressa > 0.05) {
		rumo /= pressa;
		q += rumo * dot(rumo, q) * min(pressa * 0.14, 0.6);
	}
	// anda meio raio para a câmera, sem sair do lugar na tela: senão o chão e o miolo cortam o tufo numa linha reta
	float perto = 1.0 - min(raio * 0.55 / length(v.xyz), 0.4);
	VERTEX = (v.xyz + vec3(q, 0.0)) * perto;
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 g = vec2(v_uv.x * v_giro.x - v_uv.y * v_giro.y, v_uv.x * v_giro.y + v_uv.y * v_giro.x);
	vec2 uv = g * vec2(0.34, 0.24) + v_i.y * 7.0;
	float n = texture(ruidos, uv + vec2(0.0, v_i.x * 0.12)).b;
	float n2 = texture(ruidos, uv * 2.1 - vec2(v_i.x * 0.2, 0.0)).b;
	float d = length(v_uv) * 2.0;
	// contorno em gomos, não um disco
	float massa = 1.0 - smoothstep(0.0, 1.0, d + (n - 0.5) * 0.75 + (n2 - 0.5) * 0.18);
	massa *= 1.0 - smoothstep(0.62, 0.95, d);
	float corte = 0.05 + 0.6 * v_i.x * v_i.x;
	float a = smoothstep(corte, corte + 0.75, massa * (0.75 + 0.4 * n2)) * v_i.z;
	if (a < 0.01) {
		discard;
	}
	float e = 0.03;
	vec2 rel = vec2(n - texture(ruidos, uv + vec2(e, v_i.x * 0.12)).b, n - texture(ruidos, uv + vec2(0.0, e + v_i.x * 0.12)).b) * 2.2;
	rel = vec2(rel.x * v_giro.x + rel.y * v_giro.y, -rel.x * v_giro.y + rel.y * v_giro.x);
	NORMAL = normalize(vec3(v_uv * vec2(1.9, -1.9) + rel, 0.7));
	vec3 c = mix(cor, cor_clara, smoothstep(0.25, 0.95, n2 * 0.5 + n * 0.5) * 0.6 + 0.3 * v_i.x);
	ALBEDO = c;
	float centro = exp(-d * d * 5.0);
	float beira = smoothstep(0.7, 0.15, massa);
	EMISSION = cor_clara * luar * (0.4 + 0.9 * beira) + cor_brasa * brasa * v_i.w * v_i.w * centro * smoothstep(0.35, 0.8, n) * 0.9
		+ (cor_clara + vec3(0.25)) * brilho * 0.8 + cor_preparo * preparo * (0.15 + 0.5 * beira);
	ALPHA = a;
}
