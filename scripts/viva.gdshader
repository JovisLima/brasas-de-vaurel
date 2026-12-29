// Bichos de enfeite (fauna_viva.gd; modelos de tools/blender/fauna_viva.py): uma MultiMesh por espécie,
// sem esqueleto. O arquivo olha para +Z e a maior medida é 1. O movimento sai de deformar os vértices:
//   0 = quatro patas: pares em diagonal, cabeça que desce para comer, rabo que balança;
//   1 = ave no chão: passinhos, cabeça que vai e volta, bicada;
//   2 = ave voando: as asas batem dobrando na ponta;
//   3 = sentado (lebre, sapo, esquilo): respira, encolhe e estica no pulo;
//   4 = rasteiro (lagarto, salamandra): o corpo serpenteia ao andar;
//   5 = siri: patinhas dos lados;
//   6 = nadando na superfície (pato): balança com a água;
//   7 = levantando voo com o próprio corpo (tools/aves_em_fuga.py): da pose parada (UV2) à de voo (VERTEX).
// INSTANCE_CUSTOM = (andar 0–1, cabeça baixa 0–1 ou, no 7, quanto já está na pose de voo, ciclo dos passos ou das asas, agitar 0–1).
// COLOR = tinta (rgb) e quanto dela entra (a).
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap;
uniform int modo = 0;
// altura das patas, pivô do pescoço (y, z) e tamanho do passo, em unidades do arquivo
uniform float pata_y = 0.3;
uniform vec2 pescoco = vec2(0.5, 0.1);
uniform float passo = 0.1;
// modo 7: envergadura e altura do ombro, em unidades do arquivo
uniform float asa = 1.4;
uniform float ombro = 0.6;
varying vec4 tinta;

vec3 gira_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

void vertex() {
	vec4 mov = INSTANCE_CUSTOM;
	tinta = COLOR;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float t = TIME + float(INSTANCE_ID) * 7.3;
	float lado = v.x < 0.0 ? -1.0 : 1.0;
	if (modo == 0) {
		float pata = smoothstep(pata_y, pata_y * 0.35, v.y);
		float ph = mov.z + mod((v.z > 0.0 ? 1.0 : 0.0) + (lado > 0.0 ? 1.0 : 0.0), 2.0) * PI;
		v.z += cos(ph) * passo * pata * mov.x;
		v.y += max(sin(ph), 0.0) * passo * 0.6 * pata * mov.x;
		float cab = smoothstep(pescoco.y - 0.06, pescoco.y + 0.14, VERTEX.z) * (1.0 - pata);
		float a = (mov.y * 0.9 + sin(t * 0.8) * 0.05 + sin(mov.z * 2.0) * 0.04 * mov.x) * cab;
		vec3 piv = vec3(0.0, pescoco.x, pescoco.y);
		v = gira_x(v - piv, a) + piv;
		n = gira_x(n, a);
		v.x += sin(t * 0.55) * 0.03 * cab * (1.0 - mov.x);
		float rabo = smoothstep(-0.27, -0.48, VERTEX.z) * (1.0 - pata);
		v.x += (sin(t * 1.4) * 0.03 + sin(mov.z) * 0.03 * mov.x) * rabo;
		v.y += abs(sin(mov.z)) * 0.02 * mov.x * (1.0 - pata);
	} else if (modo == 1) {
		float pata = smoothstep(pata_y, pata_y * 0.5, v.y);
		float ph = mov.z + (lado > 0.0 ? PI : 0.0);
		v.z += cos(ph) * passo * pata * mov.x;
		v.y += max(sin(ph), 0.0) * passo * 0.7 * pata * mov.x;
		float corpo = 1.0 - pata;
		vec3 q = vec3(0.0, pata_y + 0.06, 0.0);
		float bica = mov.y * (0.86 + 0.14 * sin(t * 9.0));
		v = mix(v, gira_x(v - q, bica * 0.62) + q, corpo);
		n = mix(n, gira_x(n, bica * 0.62), corpo);
		float cab = smoothstep(pescoco.x - 0.06, pescoco.x + 0.2, VERTEX.y);
		vec3 piv = gira_x(vec3(0.0, pescoco) - q, bica * 0.62) + q;
		v = mix(v, gira_x(v - piv, bica * 1.1) + piv, cab);
		n = mix(n, gira_x(n, bica * 1.1), cab);
		v.z += (fract(mov.z / PI) - 0.5) * 0.05 * cab * mov.x;
		v.x += (step(0.5, fract(sin(floor(t * 1.1)) * 43.7)) - 0.5) * 0.04 * cab * (1.0 - mov.x) * (1.0 - mov.y);
		// balanço de quem anda de pé (pinguim) ou de susto
		v.x += sin(mov.z) * 0.12 * v.y * mov.w;
	} else if (modo == 2) {
		float ax = abs(v.x);
		float w = smoothstep(0.04, 0.13, ax);
		float ponta = smoothstep(0.2, 0.5, ax);
		float a = ((sin(mov.z) * 0.8 - 0.15) * mov.w * w) + sin(mov.z - 1.1) * 0.5 * mov.w * ponta;
		float r = max(ax - 0.05, 0.0) * w;
		v.x = lado * (ax - r + r * cos(a));
		v.y += r * sin(a) - sin(mov.z) * 0.03 * mov.w;
	} else if (modo == 3) {
		float alto = smoothstep(0.1, 0.8, v.y);
		float estica = sin(mov.z) * mov.x;
		v.x *= 1.0 + sin(t * 2.2) * 0.012;
		v.z *= 1.0 + max(estica, 0.0) * 0.22;
		v.y *= 1.0 - max(estica, 0.0) * 0.14 + min(estica, 0.0) * 0.12;
		// fareja: a cabeça mexe miudinho e, comendo, desce
		v.y -= mov.y * 0.16 * alto * smoothstep(-0.1, 0.3, v.z);
		v.z += mov.y * 0.08 * alto;
		v.x += sin(t * 0.6) * 0.035 * alto * (1.0 - mov.x);
		v.z += sin(t * 7.0) * 0.006 * alto * step(0.4, sin(t * 0.7));
	} else if (modo == 4) {
		v.x += sin(mov.z - VERTEX.z * 7.0) * passo * mov.x * (0.35 + 0.65 * smoothstep(0.1, -0.5, VERTEX.z));
		v.x += sin(t * 0.7) * 0.03 * smoothstep(-0.2, -0.5, VERTEX.z) * (1.0 - mov.x);
		v.y += mov.y * 0.05 * smoothstep(0.1, 0.5, VERTEX.z) * (0.5 + 0.5 * sin(t * 6.0));
	} else if (modo == 5) {
		float pata = smoothstep(pata_y, pata_y * 0.3, v.y) * smoothstep(0.12, 0.3, abs(v.x));
		v.y += max(sin(mov.z + v.z * 16.0 + (lado > 0.0 ? PI : 0.0)), 0.0) * 0.09 * pata * mov.x;
		v.x += cos(mov.z + v.z * 16.0) * 0.05 * pata * mov.x;
		// de vez em quando acena com as pinças
		v.y += smoothstep(pata_y, pata_y + 0.2, v.y) * smoothstep(0.15, 0.4, abs(v.x)) * max(sin(t * 3.0 + lado), 0.0) * 0.07 * step(0.3, sin(t * 0.5));
	} else if (modo == 7) {
		float voo = mov.y;
		if (UV2.x < -1.5) {
			// asa: sai de dentro do corpo, abre a partir do ombro e bate dobrando na ponta, como no modo 2
			float ax = abs(v.x) / asa;
			float r = max(ax - 0.05, 0.0) * asa * voo;
			float a = (sin(mov.z) * 0.8 - 0.1) * mov.w + sin(mov.z - 1.1) * 0.5 * mov.w * smoothstep(0.2, 0.5, ax);
			float dy = (v.y - ombro) * voo;
			v.z = mix(UV2.y, v.z, voo) - r * (1.0 - voo);
			v.y = mix(UV2.x + 4.0, ombro, voo) + dy * cos(a) + r * sin(a);
			v.x = lado * (0.05 * asa + r * cos(a) - dy * sin(a));
		} else {
			v.yz = mix(UV2, v.yz, voo);
		}
		v.y -= sin(mov.z) * 0.035 * mov.w * voo;
	} else {
		float a = sin(t * 1.9) * 0.05;
		v = gira_x(v, a);
		v.y += sin(t * 1.5) * 0.02;
		float cab = smoothstep(pescoco.x - 0.05, pescoco.x + 0.15, VERTEX.y);
		// mergulha a cabeça para comer
		vec3 piv = vec3(0.0, pata_y + 0.1, 0.05);
		v = gira_x(v - piv, mov.y * 1.15) + piv;
		n = gira_x(n, a + mov.y * 1.15);
		v.z += sin(mov.z) * 0.03 * cab * mov.x;
	}
	VERTEX = v;
	NORMAL = normalize(n);
}

void fragment() {
	vec3 c = texture(textura, UV).rgb;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	ALBEDO = mix(c, min(lum * tinta.rgb * 2.0, vec3(1.0)), tinta.a);
	ROUGHNESS = 0.95;
	RIM = 0.2;
	RIM_TINT = 0.6;
}
