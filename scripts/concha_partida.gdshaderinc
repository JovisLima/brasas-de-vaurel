// A concha partida do Carapaçu: fendas tortas de largura desigual, com ramos finos saindo delas; a beira é pedra lascada e
// escura, e a brasa que ele guarda aparece no fundo. A mesma conta na pele de sempre (inimigo_tripo) e na morte
// (vfx/corpo_morte), para as fendas não sumirem quando ele cai. Quem inclui tem `torre_y` e `inteira`.
// Da pose de agora para a de repouso: as fendas andam com a pedra (inimigo_tripo.gd, só com ela rachada).
uniform mat4 repouso = mat4(1.0);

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

// Escurece a pedra em volta das fendas (`alb`) e devolve a brasa que aparece nelas. `v`: ponto do corpo na pose de agora;
// `claro_ali`: a luz da pintura dali; `quanto`: est.z.
vec3 concha_partida(vec3 v, float claro_ali, float quanto, inout vec3 alb) {
	vec3 p = (repouso * vec4(v, 1.0)).xyz;
	// só o castelo e a borda do casco em volta dele: os joelhos das patas chegam à mesma altura
	float abre = smoothstep(torre_y - 0.02, torre_y + 0.07, p.y) * (1.0 - smoothstep(0.24, 0.3, length(p.xz + vec2(0.0, 0.05)))) * min(quanto, 1.0);
	abre *= 1.0 - step(length(p.xz - inteira.xy), inteira.z) * step(inteira.w, p.y);
	float onde = 0.5 + 0.5 * sin(p.x * 19.0 + 1.7 * sin(p.y * 14.0)) * sin(p.z * 17.0 + p.y * 11.0 + 0.8);
	float d = no_plano(fendas(p * 5.2), p * 5.2);
	float ramo = no_plano(fendas(p * 13.0 + 3.7), p * 13.0);
	float larga = mix(0.01, 0.085, onde * onde) * abre + 0.0001;
	float fina = mix(0.015, 0.06, onde) * abre * exp(-d * 6.0) + 0.0001;
	float fenda = max(1.0 - smoothstep(larga * 0.6, larga, d), 0.8 - 0.8 * smoothstep(fina * 0.4, fina, ramo));
	// o que ainda é pedra por cima da brasa segue o desenho da parede: a fenda larga não vira uma tira lisa
	float fundo = (1.0 - smoothstep(0.0, larga * 0.7, d)) * smoothstep(0.03, 0.3, claro_ali);
	float beira = max(1.0 - smoothstep(larga, larga * 3.0 + 0.02, d), 0.7 - 0.7 * smoothstep(fina, fina * 2.5, ramo));
	alb *= 1.0 - 0.82 * beira * abre;
	return mix(vec3(0.8, 0.09, 0.01), vec3(1.0, 0.4, 0.09), fundo) * fenda * abre * quanto * (0.6 + 0.9 * fundo) * (1.0 + 0.3 * sin(TIME * 2.6 + p.y * 16.0));
}
