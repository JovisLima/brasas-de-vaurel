// Inimigos do Tripo sem esqueleto (Rastejante, Vulto, Asa-Fuligem, Bruto, Bruto Brasa-Negra,
// Pavio, Guardião da Fenda, Cuspidor, Lodinho, Sentinela e os colossos). O movimento é feito aqui, deformando os vértices por região do modelo:
//   modo 0 = bípede: pernas balançam a partir do quadril, braços a partir do ombro;
//   modo 1 = seis patas: duas trincas de patas se alternam (uma no chão, outra no ar);
//   modo 2 = alado: asas batem (giram em volta do eixo da frente), patinhas balançam;
//   modo 3 = fumaça: sem pernas, a base ondula e os braços balançam (igual ao Enfumado);
//   modo 4 = caranguejo-ermitão (Carapaçu): oito patas em onda, duas garras na frente e a torre-concha
//            que balança por cima. "rachada" abre fendas em brasa na torre;
//   modo 5 = bolha que pula (Lodinho): o corpo amassa e estica no script, aqui só os bracinhos;
//   modo 6 = Tecelão: patas de aranha embaixo (como o modo 1) e braços em cima;
//   modo 7 = quatro patas (fauna, Brasalisco): pares em diagonal, cabeça que balança e rabo que abana.
// "furia" (fase 2 dos colossos) aviva o que brilha.
// "eixo_braco" 0 = braço vai para a frente e para trás; 1 = abre para o lado (asas).
// O arquivo olha para +Z, com os pés em y = 0 e tamanho 1 na maior medida.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform int modo = 0;
// braços/asas: peso pela distância do meio (x0..x1) e só acima de braco_y
uniform float braco_x0 = 0.18;
uniform float braco_x1 = 0.24;
uniform float braco_y = 0.2;
uniform vec2 ombro = vec2(0.28, 0.6);
uniform int eixo_braco = 0;
uniform float balanco_braco = 0.35;
// pernas (bípede): abaixo do quadril, cada lado gira em volta dele
uniform float quadril = 0.25;
uniform float passo = 0.45;
// seis patas: patas ficam abaixo de pata_y e fora da elipse do casco
uniform float pata_y = 0.2;
uniform vec2 casco = vec2(0.36, 0.3);
// fumaça: altura até onde a base ondula
uniform float cauda_y = 0.35;
uniform float ritmo = 5.0;
// cor do brilho dos olhos/veios: 0 = lilás, 1 = brasa, 2 = azul de gelo (pintura_acesa.gdshaderinc)
uniform int olhos = 0;
uniform float forca_olhos = 2.5;
// caranguejo-ermitão: garras na frente (z acima de garra_z, entre o chão e garra_y), torre acima de torre_y
uniform float garra_z = 0.14;
uniform float garra_y = 0.36;
uniform float garra_x = 0.1;
uniform float torre_y = 0.42;
// peça que não racha com a concha (o sino, de bronze): x e z do meio dela, raio e de que altura para cima, em repouso
uniform vec4 inteira = vec4(0.0);
// 1 = pinta as regiões (garra vermelho, pata verde, torre azul) para ajustar os números
uniform int ver_mascara = 0;
// modelos de textura muito escura: clareia os tons baixos e acende a borda (não viram silhuetas pretas)
uniform float clarear = 0.0;
// contraluz: borda fria e macia nos inimigos, que não depende da luz da cena (não somem no chão escuro)
uniform float contraluz = 0.0;
uniform vec3 cor_contraluz : source_color = vec3(0.62, 0.68, 0.9);
// Variantes dos biomas: puxa a pintura para uma cor (alfa = quanto), mantendo a luz de cada pincelada.
uniform vec4 tinta : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// Tom do que acende (olhos, brasa): branco deixa a cor da textura.
uniform vec3 cor_brilho : source_color = vec3(1.0);
// modelo com esqueleto e animações do Blender (tools/blender): o movimento vem dos ossos, e o
// shader só pinta (olhos, brasa, fúria, preparo e rachaduras)
uniform bool rig = false;

// Valores de cada inimigo: cada inimigo tem a própria cópia do material (uniforms comuns). Antes eram
// "instance uniform", mas cada instância reserva 16 vagas do buffer global e, no modo Compatibilidade
// (4.096 vagas), passava de 256 inimigos e o resto saía branco ou parado.
// mov = (andar, golpe, ciclo dos passos, quanto a passada estica); est = (fase, fúria, rachada).
// ciclo: fase dos passos somada no script pela velocidade de verdade (o pé não desliza).
uniform vec4 mov = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec3 est = vec3(0.0);
uniform float brilho = 0.0;
uniform float preparo = 0.0;
uniform vec3 cor_preparo = vec3(1.0, 0.3, 0.08);
// as fendas da torre andam com a pedra: da pose de agora para a de repouso (inimigo_tripo.gd, só com ela rachada)
uniform mat4 repouso = mat4(1.0);
#define andar mov.x
#define golpe mov.y
#define ciclo mov.z
#define passo_k mov.w
#define fase est.x
#define furia est.y
#define rachada est.z

varying vec3 pos_obj;
varying vec3 mascara;

#include "res://scripts/pintura_acesa.gdshaderinc"

vec3 girar_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

vec3 girar_z(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
}

void vertex() {
	pos_obj = VERTEX;
	mascara = vec3(0.0);
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float t = TIME + fase;
	float lado = v.x < 0.0 ? -1.0 : 1.0;
	float ax = abs(v.x);

	if (modo == 4) {
		float r = length(v.xz);
		// garras: na frente, entre o chão e a boca
		float garra = smoothstep(garra_z - 0.04, garra_z + 0.03, v.z) * smoothstep(0.04, 0.1, v.y)
			* smoothstep(garra_y, garra_y - 0.05, v.y) * smoothstep(0.015, 0.05, ax);
		// patas: tudo o que fica baixo e fora do miolo do corpo
		float perna = smoothstep(pata_y, pata_y - 0.1, v.y) * smoothstep(0.08, 0.16, r) * (1.0 - garra);
		float ponta = smoothstep(pata_y, 0.0, v.y);
		// a fase vem do ângulo em volta do corpo: patas vizinhas pisam alternadas, sem rasgar a malha
		float ang = atan(v.z, v.x);
		float ph = ciclo * 1.6 + ang * 4.0;
		v.z += cos(ph) * passo * passo_k * 0.045 * perna * ponta * andar;
		v.y += max(sin(ph), 0.0) * passo * passo_k * 0.03 * perna * ponta * andar;
		v.y += max(sin(t * 2.0 + ang * 3.0), 0.0) * 0.006 * perna * ponta * (1.0 - andar);
		// garras: o preparo levanta, o golpe crava para a frente e para baixo; parado, abrem e fecham
		vec3 piv = vec3(lado * garra_x, garra_y, garra_z - 0.06);
		float a = golpe * (golpe < 0.0 ? 1.1 : 0.55) + sin(t * 1.3 + lado) * 0.05 + andar * sin(ciclo * 1.6) * 0.07 * lado;
		v = mix(v, girar_x(v - piv, a) + piv, garra);
		n = mix(n, girar_x(n, a), garra);
		v.x += sin(t * 2.6 + lado) * 0.012 * garra * lado;
		// torre: balança com atraso em cima do corpo e pende para a frente no golpe
		float torre = smoothstep(torre_y, torre_y + 0.35, v.y);
		v.x += sin(ciclo * 0.8 - 0.7) * 0.012 * torre * (0.3 + andar);
		v.z += (golpe * 0.025 + sin(ciclo * 1.6 - 0.9) * 0.006 * andar) * torre;
		mascara = vec3(garra, perna, torre);
	} else if (modo == 1 || modo == 6) {
		// seis patas (modo 6: o Tecelão, patas de aranha embaixo e braços em cima): frente/meio/trás pelo ângulo em volta do centro; trincas alternadas
		float fora = length(v.xz / casco);
		float pata = smoothstep(pata_y, pata_y * 0.45, v.y) * smoothstep(0.85, 1.05, fora);
		float ang = atan(v.z, ax);
		float fila = ang > 0.35 ? 0.0 : (ang < -0.35 ? 2.0 : 1.0);
		float grupo = mod(fila + (lado > 0.0 ? 1.0 : 0.0), 2.0);
		float ph = ciclo * 1.6 + grupo * PI;
		float ponta = pata * smoothstep(pata_y, 0.0, v.y);
		v.z += cos(ph) * passo * passo_k * 0.09 * ponta * andar;
		v.y += max(sin(ph), 0.0) * passo * passo_k * 0.07 * ponta * andar;
		// parado: as patas tamborilam de leve
		v.y += max(sin(t * 3.0 + fila * 2.0 + lado), 0.0) * 0.012 * ponta * (1.0 - andar);
		// golpe: as patas da frente sobem e cravam
		float frente = pata * step(0.35, ang);
		v.y += max(-golpe, 0.0) * 0.12 * frente;
		v.z += golpe * 0.08 * frente;
		mascara.y = pata;
	} else if (modo == 7) {
		// quatro patas: os pares em diagonal pisam juntos (frente-esquerda com trás-direita);
		// casco.y = z do meio do corpo (separa patas da frente e de trás)
		float pata = smoothstep(pata_y, pata_y * 0.55, v.y);
		float frente = v.z > casco.y ? 1.0 : 0.0;
		float grupo = mod(frente + (lado > 0.0 ? 1.0 : 0.0), 2.0);
		float ph = ciclo * 1.6 + grupo * PI;
		float ponta = pata * smoothstep(pata_y, 0.0, v.y);
		v.z += cos(ph) * passo * passo_k * 0.1 * ponta * andar;
		v.y += max(sin(ph), 0.0) * passo * passo_k * 0.06 * ponta * andar;
		// cabeça (à frente de garra_z): balança no trote, cheira o chão parada, investe no golpe
		float cab = smoothstep(garra_z, garra_z + 0.1, v.z) * (1.0 - pata);
		v.y += (sin(ciclo * 3.2) * 0.012 * andar + (sin(t * 0.7) - 0.6) * 0.02 * (1.0 - andar)) * cab;
		v.y -= max(golpe, 0.0) * 0.04 * cab - max(-golpe, 0.0) * 0.03 * cab;
		v.z += golpe * 0.07 * cab;
		// rabo (atrás de -garra_z): abana
		float rabo = smoothstep(-garra_z, -garra_z - 0.1, v.z) * (1.0 - pata);
		v.x += sin(ciclo * 1.6 + 1.0) * 0.03 * rabo * smoothstep(-garra_z, -0.5, v.z) * (0.4 + andar);
		mascara = vec3(cab, pata, rabo);
	}
	if (modo != 1 && modo != 4 && modo != 7) {
		// braços ou asas
		float braco = smoothstep(braco_x0, braco_x1, ax) * smoothstep(braco_y - 0.04, braco_y + 0.04, v.y);
		vec3 piv = vec3(lado * ombro.x, ombro.y, 0.0);
		if (eixo_braco == 0) {
			float a = golpe * 1.5 + andar * sin(ciclo) * balanco_braco * lado + sin(t * 1.7) * 0.04;
			v = mix(v, girar_x(v - piv, -a) + piv, braco);
			n = mix(n, girar_x(n, -a), braco);
		} else {
			// asa: bate para cima e para baixo; "golpe" abre as asas
			float bater = modo == 2 ? sin(t * ritmo * 2.4) * balanco_braco : (sin(t * 1.4) * 0.06 + andar * sin(ciclo) * balanco_braco);
			float a = (bater + golpe * 0.7) * lado;
			v = mix(v, girar_z(v - piv, a) + piv, braco);
			n = mix(n, girar_z(n, a), braco);
		}
		mascara.x = braco;
		if (modo == 0 || modo == 2) {
			// pernas: cada lado gira em volta do quadril, o pé vai mais longe que a coxa
			float perna = smoothstep(quadril, quadril - 0.08, v.y) * (1.0 - braco) * smoothstep(0.005, 0.03, ax);
			float a = andar * sin(ciclo) * passo * passo_k * lado;
			if (modo == 2) {
				a = sin(t * 3.0) * 0.18 * lado;  // voando, as patinhas só balançam
			}
			vec3 q = vec3(0.0, quadril, 0.0);
			v = mix(v, girar_x(v - q, a) + q, perna);
			mascara.y = perna;
			// o pé que vai para a frente sobe um pouco
			v.y += max(sin(ciclo) * lado, 0.0) * 0.04 * andar * perna * float(modo == 0);
		} else if (modo == 3) {
			// fumaça de baixo: ondula mais quanto mais perto do chão
			float cauda = (1.0 - smoothstep(0.0, cauda_y, v.y)) * (1.0 - braco);
			mascara.y = cauda;
			v.x += sin(t * 3.1 + v.y * 14.0) * 0.04 * cauda;
			v.z += cos(t * 2.6 + v.y * 11.0) * 0.04 * cauda - andar * 0.06 * cauda;
			float tronco = smoothstep(cauda_y, cauda_y + 0.3, v.y) * (1.0 - braco);
			v.xz *= 1.0 + sin(t * 2.2 + v.y * 6.0) * 0.02 * tronco;
		}
	}
	if (!rig) {
		VERTEX = v;
		NORMAL = n;
	}
}

float _h(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

vec3 _dente(vec3 x) {
	return abs(fract(x) - 0.5) * 2.0 - 0.5;
}

// fenda em pedra: distância até a beira de células (Voronoi) em zigue-zague
float fendas(vec3 p) {
	p += _dente(p.yzx * 1.7) * 0.2 + _dente(p.zxy * 4.3 + 0.3) * 0.07;
	vec3 i = floor(p);
	vec3 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 o = vec3(float(x), float(y), float(z));
				vec3 c = i + o;
				// só parte das células racha: as rachaduras ficam esparsas, não uma rede inteira
				if (_h(c + 7.0) < 0.3) {
					continue;
				}
				float d = length(o + vec3(_h(c), _h(c + 17.0), _h(c + 41.0)) - f);
				if (d < d1) {
					d2 = d1;
					d1 = d;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	return d2 - d1;
}

// distância medida em cima da parede: sem isto, onde a fenda corre rente a ela vira uma mancha larga
float no_plano(float d, vec3 p) {
	return d / clamp(length(vec2(dFdx(d), dFdy(d))) / max(length(vec2(length(dFdx(p)), length(dFdy(p)))) * 0.8, 1e-5), 0.05, 2.0);
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = mix(cor.rgb, pow(cor.rgb, vec3(0.62)) * 1.08, clarear);
	if (tinta.a > 0.0) {
		float lum = dot(ALBEDO, vec3(0.3, 0.59, 0.11));
		ALBEDO = mix(ALBEDO, lum * tinta.rgb * 1.7, tinta.a);
	}
	RIM = 0.35 * clarear;
	RIM_TINT = 0.4;
	NORMAL_MAP = texture(relevo, UV).rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	float luz = max(cor.r, max(cor.g, cor.b));
	float acesa = pintura_acesa(cor.rgb, olhos);
	float forca = forca_olhos;
	vec3 extra = vec3(0.0);
	// colossos na fase 2: o que brilha pulsa mais forte e acende um pouco mais em volta
	forca *= 1.0 + furia * (1.2 + 0.6 * sin(TIME * 5.0));
	if (olhos == 1) {
		acesa = max(acesa, furia * smoothstep(0.12, 0.3, cor.r - cor.b) * smoothstep(0.35, 0.6, luz) * 0.6);
	} else if (olhos == 2) {
		// o gelo pendurado e o que resta de vidro nas janelas
		acesa = max(acesa, furia * smoothstep(0.17, 0.3, cor.b - cor.r) * smoothstep(0.25, 0.45, cor.b) * 0.45);
	} else {
		acesa = max(acesa, furia * step(cor.r + 0.06, cor.b) * smoothstep(0.4, 0.65, luz) * 0.6);
	}
	if (modo == 4 && rachada > 0.01) {
		// a concha partida: fendas tortas de largura desigual, com ramos finos saindo delas; a beira é pedra lascada e
		// escura, e a brasa que ele guarda aparece no fundo
		vec3 p = (repouso * vec4(pos_obj, 1.0)).xyz;
		// só o castelo e a borda do casco em volta dele: os joelhos das patas chegam à mesma altura
		float abre = smoothstep(torre_y - 0.02, torre_y + 0.07, p.y) * (1.0 - smoothstep(0.24, 0.3, length(p.xz + vec2(0.0, 0.05)))) * min(rachada, 1.0);
		abre *= 1.0 - step(length(p.xz - inteira.xy), inteira.z) * step(inteira.w, p.y);
		float onde = 0.5 + 0.5 * sin(p.x * 19.0 + 1.7 * sin(p.y * 14.0)) * sin(p.z * 17.0 + p.y * 11.0 + 0.8);
		float d = no_plano(fendas(p * 5.2), p * 5.2);
		float ramo = no_plano(fendas(p * 13.0 + 3.7), p * 13.0);
		float larga = mix(0.01, 0.085, onde * onde) * abre + 0.0001;
		float fina = mix(0.015, 0.06, onde) * abre * exp(-d * 6.0) + 0.0001;
		float fenda = max(1.0 - smoothstep(larga * 0.6, larga, d), 0.8 - 0.8 * smoothstep(fina * 0.4, fina, ramo));
		// o que ainda é pedra por cima da brasa segue o desenho da parede: a fenda larga não vira uma tira lisa
		float fundo = (1.0 - smoothstep(0.0, larga * 0.7, d)) * smoothstep(0.03, 0.3, luz);
		float beira = max(1.0 - smoothstep(larga, larga * 3.0 + 0.02, d), 0.7 - 0.7 * smoothstep(fina, fina * 2.5, ramo));
		ALBEDO *= 1.0 - 0.82 * beira * abre;
		extra = mix(vec3(0.8, 0.09, 0.01), vec3(1.0, 0.4, 0.09), fundo) * fenda * abre * rachada * (0.6 + 0.9 * fundo) * (1.0 + 0.3 * sin(TIME * 2.6 + p.y * 16.0));
	}
	if (ver_mascara == 1) {
		ALBEDO = mascara;
	}
	// dano e preparo do golpe acendem a borda e a própria pintura, sem cobrir o corpo com uma cor lisa
	float beirada = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = max(ALBEDO, vec3(0.035, 0.032, 0.05));
	EMISSION = cor.rgb * (cor_brilho * acesa + vec3(pintura_brasa(cor.rgb, olhos))) * forca + extra
		+ (cor.rgb * 1.1 + vec3(0.1) + vec3(1.0, 0.93, 0.85) * beirada * 0.9) * brilho
		+ cor_preparo * preparo * (0.12 + 0.95 * beirada);
	if (contraluz > 0.0) {
		// mais forte de cima (como a luz do céu) e nada na sola: marca a silhueta sem virar contorno
		float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
		float de_cima = 0.45 + 0.55 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0);
		EMISSION += cor_contraluz * borda * de_cima * contraluz;
	}
}
