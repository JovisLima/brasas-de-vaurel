// Gelo que se espalha no chão: uma chapa só, de beira em agulhas (como a geada no vidro), pó branco por cima e poucas trincas
// fundas. Corre do começo ao fim de uma faixa (atrás da flecha, com as agulhas tombadas para a frente) ou do meio para a beira
// de uma roda. Recebe a luz e a sombra da cena: escurece de noite junto com o chão. Só visual (arco_sentinela.gd).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, diffuse_lambert, specular_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform bool comprida = true;        // true: faixa ao longo de x; false: roda
uniform vec2 meio = vec2(4.0, 0.7);  // meio-tamanho em x e z (m)
uniform float abre = 0.3;            // s até chegar ao fim
uniform float vida = 1.6;            // s até sumir
uniform float some = 0.7;            // s finais em que derrete
uniform float semente = 0.0;
uniform float corpo = 1.0;           // quanto cobre o chão
uniform float brilho = 1.0;
uniform vec3 cor_luz : source_color = vec3(0.48, 0.84, 1.0);
uniform vec3 cor_miolo : source_color = vec3(0.94, 1.0, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.1, 0.28, 0.46);

varying vec2 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	// folga: as agulhas mais compridas passam da beira
	VERTEX = vec3(VERTEX.x * meio.x * (comprida ? 1.0 : 1.12), 0.0, VERTEX.z * meio.y * 1.12);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.06;
	v_m = VERTEX.xz;
	// a ladeira do chão, alisada, para a luz
	const vec2 P = vec2(0.6, 0.0);
	vec3 n = vec3(chao_em(m.xz - P.xy, no.y) - chao_em(m.xz + P.xy, no.y), 1.2, chao_em(m.xz - P.yx, no.y) - chao_em(m.xz + P.yx, no.y));
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
}

vec2 sorteia(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3))) + semente * 40.0) * 43758.5453);
}

// Agulhas de uma roda: a volta tem `n` fatias, cada uma com uma agulha de comprimento, largura e lugar sorteados que
// termina em ponta. Pelo ruído, uma fatia de valor estourado virava uma língua reta de ponta quadrada.
float agulhas(float volta, float n, float s) {
	float u = volta * n;
	float maior = 0.0;
	for (int k = -1; k <= 1; k++) {
		float i = floor(u) + float(k);
		float j = mod(i, n) + s * 37.0;  // inteiro na volta: a emenda fecha
		float longe = abs(u - i - 0.5 - (acaso(j) - 0.5) * 0.8);
		maior = max(maior, (0.3 + 0.7 * acaso(j + 0.31)) * (1.0 - longe * mix(0.9, 2.0, acaso(j + 0.73))));
	}
	return maior;
}

void fragment() {
	// ---- a beira: agulhas largas e finas, e quando o gelo chega aqui
	float nuvem = texture(ruidos, v_m * 0.11 + vec2(semente, semente * 1.7)).b;
	float larga;
	float fina;
	float lado;    // 0 no meio, 1 na beira
	float corre;   // 0 onde nasce, 1 no fim
	float cheia;   // até onde a chapa vai, na medida de `lado`
	if (comprida) {
		float z = abs(v_m.y);
		float s = sign(v_m.y);
		float x = v_m.x - z * 0.8;
		larga = texture(ruidos, vec2(x * 0.17 + semente + s * 0.37, z * 0.06 + semente)).g;
		fina = texture(ruidos, vec2(x * 0.21 + semente * 3.0 + s * 0.21, z * 0.05 + semente)).r;
		lado = z / meio.y;
		corre = clamp(v_m.x / meio.x * 0.5 + 0.5, 0.0, 1.0);
		cheia = (0.42 + 0.40 * larga + 0.26 * fina) * pow(clamp((v_m.x + meio.x) / 1.1, 0.0, 1.0), 0.6) * pow(clamp(meio.x - v_m.x, 0.0, 1.0), 0.5);
	} else {
		float r = length(v_m);
		float volta = atan(v_m.y, v_m.x) / 6.28318;
		float passo = fwidth(r);
		float n1 = max(2.0, floor(meio.x * 0.7 + 0.5));  // voltas inteiras: a emenda fecha
		float n2 = max(3.0, floor(meio.x * 1.4 + 0.5));
		larga = em_volta(vec2(volta * n1 + semente, r * 0.06 + semente), r, passo, vec2(n1, 0.06)).g;
		fina = em_volta(vec2(volta * n2 + semente, r * 0.05 + semente * 2.0), r, passo, vec2(n2, 0.05)).r;
		lado = r / meio.x;
		corre = clamp(lado * 0.9 - (larga - 0.5) * 0.28 * smoothstep(0.0, 0.5, lado), 0.0, 1.0);  // no meio ela nasce redonda, e não em estrela
		cheia = 0.5 + 0.06 * fina + 0.5 * max(agulhas(volta, floor(9.0 + meio.x * 3.0), semente),
				0.8 * agulhas(volta, floor(15.0 + meio.x * 5.0), semente + 0.5));
	}
	float nasce = t - corre * abre - (nuvem - 0.5) * 0.06;
	float derrete = smoothstep(vida - some, vida, t);
	cheia *= comprida ? mix(0.3, 1.0, sai(nasce / 0.22)) : 1.0;
	cheia -= derrete * (0.25 + 0.9 * nuvem);
	float dentro = cheia - lado;

	// ---- as trincas: algumas das divisas entre as placas (um Voronoi grande e torto)
	vec2 esc = comprida ? vec2(0.92, 1.44) : vec2(1.15);
	vec2 torto = vec2(textureLod(ruidos, v_m * 0.09 + semente, 4.0).b, textureLod(ruidos, v_m * 0.09 + vec2(0.5, semente), 4.0).b) - 0.5;
	vec2 q = v_m * esc + torto * 1.3;
	vec2 c0 = floor(q);
	float d1 = 9.0;
	vec2 perto = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			vec2 o = c + 0.12 + 0.76 * sorteia(c) - q;
			float d = dot(o, o);
			if (d < d1) {
				d1 = d;
				perto = o;
				id = c;
			}
		}
	}
	float beira = 9.0;  // distância até a placa vizinha
	float outra = 9.0;  // e até a segunda: as duas se igualam onde três placas se encontram
	vec2 rumo = vec2(0.0);
	vec2 par = vec2(0.0);
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			vec2 o = c + 0.12 + 0.76 * sorteia(c) - q;
			vec2 v = o - perto;
			float l = length(v);
			if (l > 0.01) {
				float d = dot(0.5 * (perto + o), v / l);
				if (d < beira) {
					outra = beira;
					beira = d;
					rumo = v / l;
					par = c;
				} else if (d < outra) {
					outra = d;
				}
			}
		}
	}
	vec2 sorte = sorteia(id + 7.3);
	vec2 divisa = sorteia(id + par + vec2(0.5, 3.5));  // o sorteio da divisa: igual dos dois lados
	// larga no meio e fina nas pontas: da mesma grossura até o fim, ela parecia uma corda largada no gelo
	float fio = smoothstep(0.0, 0.45, outra - beira) * smoothstep(0.30, 0.75, texture(ruidos, v_m * 0.4 + semente).b);
	float grossa = 0.004 + 0.05 * divisa.y * fio;
	float tem = smoothstep(0.30, 0.42, divisa.x);
	float aa = fwidth(beira);
	float racha = (1.0 - smoothstep(grossa, grossa * 1.5 + 0.008 + aa, beira)) * tem * mix(0.55, 1.0, fio);
	float labio = clamp((1.0 - smoothstep(grossa, grossa + 0.12 + aa, beira)) * tem - racha, 0.0, 1.0);

	// ---- a cor: gelo fundo, pó de geada por cima (mais perto da beira), veios
	float po = texture(ruidos, v_m * 0.23 + semente).b * 0.6 + texture(ruidos, v_m * 0.7 + vec2(semente, 0.0)).b * 0.4;
	float ralo = exp(-max(dentro, 0.0) * 4.5);
	float branco = clamp(smoothstep(0.55, 0.95, po + ralo * 0.30) * 0.7 + fina * ralo * 0.7, 0.0, 1.0);
	float tom = clamp(0.32 + 0.5 * sorte.x + 0.35 * (po - 0.5), 0.0, 1.0);
	float veia = smoothstep(0.8, 1.0, texture(ruidos, v_m * 0.12 + vec2(semente, 0.0)).a) * 0.35;
	const vec3 NEVE = vec3(0.50, 0.68, 0.82);
	vec3 claro = mix(cor_luz, vec3(dot(cor_luz, vec3(0.3, 0.6, 0.1))), 0.25) * vec3(0.66, 0.60, 0.68);
	vec3 cor = mix(cor_borda * 0.9, claro, tom);
	cor = mix(cor, NEVE, clamp(branco * 0.8 + veia, 0.0, 1.0));
	cor = mix(cor, cor_borda * 0.35, racha * 0.8);
	cor = mix(cor, NEVE, labio * 0.35);

	// ---- a luz: cada placa tomba um pouco para o seu lado, e a beira da trinca é chanfrada
	vec2 tomba = (sorte - 0.5) * 0.30 + rumo * labio * 0.55;
	mat3 eixos = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX);
	NORMAL = normalize(NORMAL + eixos[0] * tomba.x + eixos[2] * tomba.y);
	float novo = exp(-max(nasce, 0.0) * 9.0);
	float a = smoothstep(0.0, 0.05 + fwidth(dentro), dentro) * smoothstep(0.0, 0.06, nasce) * (0.68 + 0.24 * branco + 0.10 * tom + 0.15 * labio);
	a *= mix(0.6, 1.0, smoothstep(0.0, 0.35, dentro)) * (1.0 - smoothstep(0.9, 1.0, derrete));
	ALBEDO = cor;
	EMISSION = (cor_luz * 0.10 * (1.0 - branco) + mix(cor_luz, cor_miolo, 0.5) * 0.6 * novo) * brilho;
	ALPHA = clamp(a, 0.0, 0.95) * corpo;
}
