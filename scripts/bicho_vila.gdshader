// Bichos pequenos sem esqueleto (bichos_vila.gd; modelos de tools/gerar_bichos.py). O arquivo olha para
// +Z, com os pés em y = 0 e tamanho 1 na maior medida. O movimento é feito deformando os vértices:
//   modo 0 = quatro patas (cachorro, gato): pares em diagonal, cabeça que cheira o chão, rabo que abana;
//   modo 1 = ave no chão (galinha, corvo): passinhos, cabeça que vai e volta, bicada até o chão;
//   modo 2 = ave voando: as asas batem dobrando na ponta;
//   modo 3 = parado (gato sentado): respira e mexe a ponta do rabo.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform vec4 tinta : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform int modo = 0;
// altura das patas e pivô do pescoço (y, z)
uniform float pata_y = 0.3;
uniform vec2 pescoco = vec2(0.5, 0.1);
// quatro patas: para onde o pescoço vai (z, y) e de onde até onde, a partir do pivô, ele dobra; dali em diante é cabeça, rígida
uniform vec4 cabeca = vec4(0.6, 0.8, -0.06, 0.2);
uniform float passo = 0.1;
// mov = (andar 0–1, abaixar a cabeça 0–1, ciclo dos passos ou das asas, abanar o rabo / abrir as asas 0–1)
uniform vec4 mov = vec4(0.0);
uniform float fase = 0.0;

vec3 gira_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float t = TIME + fase;
	float lado = v.x < 0.0 ? -1.0 : 1.0;
	if (modo == 0) {
		float pata = smoothstep(pata_y, pata_y * 0.4, v.y);
		float frente = v.z > 0.0 ? 1.0 : 0.0;
		float ph = mov.z + mod(frente + (lado > 0.0 ? 1.0 : 0.0), 2.0) * PI;
		v.z += cos(ph) * passo * pata * mov.x;
		v.y += max(sin(ph), 0.0) * passo * 0.6 * pata * mov.x;
		// o peito cede, o pescoço desce por inteiro e a cabeça se endireita na nuca, com as orelhas
		float peito = smoothstep(-0.2, 0.05, VERTEX.z) * (1.0 - pata);
		float alto = dot(vec2(VERTEX.z - pescoco.y, VERTEX.y - pescoco.x), cabeca.xy);
		float cab = smoothstep(cabeca.z, cabeca.w, alto) * peito;
		float a = (mov.y * 1.7 + sin(t * 0.8) * 0.05 + sin(mov.z * 2.0) * 0.04 * mov.x) * cab;
		float volta = mov.y * -0.6 * smoothstep(cabeca.w - 0.06, cabeca.w, alto) * peito;
		vec3 piv = vec3(0.0, pescoco.x, pescoco.y);
		vec3 nuca = piv + vec3(0.0, cabeca.yx) * cabeca.w;
		v = gira_x(gira_x(v - nuca, volta) + nuca - piv, a) + piv;
		v.y -= mov.y * 0.05 * peito;
		n = gira_x(n, a + volta);
		// olha para um lado e para o outro quando está parado
		v.x += sin(t * 0.55) * 0.03 * cab * (1.0 - mov.x) * smoothstep(pescoco.y, 0.5, VERTEX.z);
		float rabo = smoothstep(-0.27, -0.45, VERTEX.z) * smoothstep(pata_y, pata_y + 0.1, VERTEX.y);
		v.x += (sin(t * 13.0) * 0.1 * mov.w + sin(t * 1.4) * 0.025) * rabo;
	} else if (modo == 1) {
		float pata = smoothstep(pata_y, pata_y * 0.5, v.y);
		float ph = mov.z + (lado > 0.0 ? PI : 0.0);
		v.z += cos(ph) * passo * pata * mov.x;
		v.y += max(sin(ph), 0.0) * passo * 0.7 * pata * mov.x;
		float corpo = 1.0 - pata;
		// bicada: o corpo tomba sobre as pernas e o pescoço termina de descer até o chão
		vec3 q = vec3(0.0, pata_y + 0.08, 0.0);
		float bica = mov.y * (0.86 + 0.14 * sin(t * 11.0));
		v = mix(v, gira_x(v - q, bica * 0.62) + q, corpo);
		n = mix(n, gira_x(n, bica * 0.62), corpo);
		float cab = smoothstep(pescoco.x - 0.06, pescoco.x + 0.2, VERTEX.y) * smoothstep(pescoco.y - 0.16, pescoco.y + 0.06, VERTEX.z);
		vec3 piv = gira_x(vec3(0.0, pescoco) - q, bica * 0.62) + q;
		v = mix(v, gira_x(v - piv, bica * 1.15) + piv, cab);
		n = mix(n, gira_x(n, bica * 1.15), cab);
		// a cabeça vai para a frente aos trancos a cada passo; parada, vira de repente
		v.z += (fract(mov.z / PI) - 0.5) * 0.07 * cab * mov.x;
		v.x += (step(0.5, fract(sin(floor(t * 1.3)) * 43.7)) - 0.5) * 0.05 * cab * (1.0 - mov.x) * (1.0 - mov.y);
		// susto: abre as asinhas
		float asa = smoothstep(0.13, 0.2, abs(VERTEX.x)) * corpo;
		v.x += lado * asa * mov.w * (0.09 + 0.07 * sin(t * 38.0));
		v.y += asa * mov.w * (0.05 + 0.07 * sin(t * 38.0));
	} else if (modo == 2) {
		float ax = abs(v.x);
		float w = smoothstep(0.03, 0.12, ax);
		float bate = sin(mov.z) * 0.75 * mov.w + 0.1;
		float ponta = smoothstep(0.2, 0.5, ax);
		float a = bate * w + sin(mov.z - 1.1) * 0.45 * mov.w * ponta;
		vec2 r = vec2(ax - 0.04, 0.0);
		v.x = mix(v.x, lado * (0.04 + r.x * cos(a)), w);
		v.y += r.x * sin(a) * w;
		v.y -= sin(mov.z) * 0.03 * mov.w;
	} else {
		float alto = smoothstep(0.2, 0.9, v.y);
		v.x *= 1.0 + sin(t * 1.8) * 0.012 * (1.0 - alto);
		v.x += sin(t * 0.45) * 0.03 * smoothstep(0.65, 0.95, v.y);
		float rabo = smoothstep(0.14, 0.32, v.x) * smoothstep(0.16, 0.06, v.y);
		v.y += max(sin(t * 1.9), 0.0) * 0.05 * rabo;
	}
	VERTEX = v;
	NORMAL = normalize(n);
}

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(c, lum * tinta.rgb * 2.3, tinta.a);
	ROUGHNESS = 0.95;
	RIM = 0.25;
	RIM_TINT = 0.6;
}
