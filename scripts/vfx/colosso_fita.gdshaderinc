// Fitas presas ao corpo dos colossos elementais. Cada fita nasce num ponto da pele (com os ossos dele) e o resto do
// caminho é feito aqui, no mundo: a chama sobe e a água cai para baixo mesmo com o braço levantado.
// CUSTOM0: sorteio, comprimento (m), jeito, meia largura (m). UV: x −1..1 na largura, y 0..1 no comprimento.
// Jeitos: 0 chama · 1 água caindo · 2 névoa fria · 3 arco de raio (os vértices já vão de um ponto ao outro; NORMAL é a
// direção) · 4 tinta de sombra · 5 areia · 6 correnteza em volta do corpo (VERTEX é o centro, comprimento é o raio) ·
// 7 jorro de chafariz (NORMAL é para onde abre).
// Soltas no chão (vfx_elementos.fitas, relogio = 1) cada uma tem a sua hora: COLOR.r atraso e COLOR.g duração, em 8 s.
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);
uniform vec3 cor_fumaca : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 est = vec3(0.0);   // y = fúria
uniform float preparo = 0.0;
uniform float forca = 1.0;      // 0 = apagada (morte)
uniform float relogio = 0.0;    // 1 = cada fita nasce e some pelo COLOR
uniform float presa = 0.0;      // 1 = mora no corpo dele: vista de perto e por muito tempo, pede água que deixa ver através e pé que não acaba em corte

varying vec2 v_uv;
varying vec4 v_s;
varying float v_liga;

vec3 sorteio(float n) {
	return vec3(acaso(n), acaso(n * 1.7 + 11.0), acaso(n * 2.3 + 29.0)) - 0.5;
}

vec3 linha(int m, vec3 p, vec3 n, float v, float s, float L, float pe) {
	float q = TIME;
	float saida = v * (2.0 - v);
	if (m == 0) {
		vec3 c = p + n * L * 0.28 * saida + vec3(0.0, L * pow(v, 1.15), 0.0);
		c.xz += vec2(sin(v * 4.0 - q * 5.0 + s * 40.0), cos(v * 3.4 - q * 4.3 + s * 23.0)) * L * 0.1 * v;
		return c;
	}
	if (m == 1 || m == 2 || m == 5) {
		float cai = min(L, max(p.y - pe, 0.2));
		vec2 f = normalize(n.xz + vec2(0.0001));
		float longe = m == 1 ? 0.17 : (m == 2 ? 0.22 : 0.05);
		vec3 c = p + vec3(f.x, 0.0, f.y) * cai * longe * saida - vec3(0.0, cai * pow(v, m == 2 ? 1.2 : 1.6), 0.0);
		float mexe = m == 5 ? 0.015 : (m == 2 ? 0.08 : 0.03);
		float vel = m == 2 ? 0.7 : 4.0;
		c.xz += vec2(sin(v * 5.0 - q * vel + s * 30.0), cos(v * 4.2 - q * vel * 0.9 + s * 17.0)) * mexe * cai * v;
		return c;
	}
	if (m == 3) {
		float i = floor(v * (12.0 + 12.0 * presa) + 0.5);
		float k = floor(q * 13.0 + s * 9.0) * 3.7 + s * 57.0;
		vec3 zig = sorteio(i + k);
		if (presa > 0.5) {
			// de perto: quinas grandes, e em cima delas o tremido miúdo; só com um dos dois parece arame dobrado
			float b = floor(i / 5.0);
			zig = mix(sorteio(b + k), sorteio(b + 1.0 + k), i / 5.0 - b) * 1.15 + sorteio(i * 3.1 + k + 41.0) * 0.34;
		}
		return p + zig * L * sin(clamp(v, 0.0, 1.0) * 3.14159);
	}
	if (m == 4) {
		vec3 c = p + n * L * 0.32 * saida + vec3(0.0, L * 0.85 * pow(v, 1.35), 0.0);
		float a = v * 5.0 - q * 0.8 + s * 40.0;
		c += vec3(cos(a), 0.0, sin(a)) * L * 0.15 * v;
		return c;
	}
	if (m == 7) {
		float alto = 1.0 - pow(2.0 * v - 1.0, 2.0);
		vec3 c = p + vec3(n.x, 0.0, n.z) * L * v + vec3(0.0, L * alto * max(n.y, 0.05) * 2.0, 0.0);
		c.xz += vec2(sin(v * 6.0 - q * 6.0 + s * 30.0), cos(v * 5.0 - q * 5.0 + s * 17.0)) * 0.03 * L * v;
		return c;
	}
	float ang = (v * 5.2 - q * (0.9 + 0.35 * s) * (s > 0.5 ? 1.0 : -1.0)) + s * 40.0;
	float r = L * (1.0 + 0.1 * sin(ang * 2.0 + q * 1.3));
	return p + vec3(cos(ang) * r, sin(ang + s * 9.0) * L * 0.28 + sin(ang * 3.0 - q * 2.0) * 0.12, sin(ang) * r);
}

void vertex() {
	int m = int(CUSTOM0.z + 0.5);
	float s = CUSTOM0.x;
	float L = CUSTOM0.y;
	float w = CUSTOM0.w;
	float v = UV.y;
	float quente = est.y * 0.35 + preparo * 0.5;
	v_liga = 1.0;
	if (relogio > 0.5) {
		float idade = t - COLOR.r * 8.0;
		float dura = COLOR.g * 8.0;
		float vive = smoothstep(0.0, min(0.16, dura * 0.35), idade) * (1.0 - smoothstep(dura * 0.55, dura, idade));
		L *= 0.35 + 0.65 * vive;
		w *= vive;
		v_liga = vive;
	}
	if (m == 0) {
		L *= 0.85 + 0.22 * sin(TIME * 3.1 + s * 40.0) + quente;
		w *= (0.8 + 0.45 * v) * mix(1.0, mix(0.3, 1.0, smoothstep(0.0, 0.3, v)), presa);
	} else if (m == 1) {
		w *= mix(0.6, 1.25, v) * (1.0 + 0.5 * presa * smoothstep(0.8, 1.0, v));
	} else if (m == 2) {
		w *= 0.6 + 0.8 * v;
	} else if (m == 3) {
		// cada arco acende por um instante e some; na fúria acendem mais
		v_liga *= step(0.52 - quente * 0.5, acaso(floor(TIME * 6.5 + s * 7.0) + s * 91.0)) * (0.55 + 0.45 * acaso(floor(TIME * 30.0) + s * 13.0));
		w *= v_liga > 0.0 ? mix(1.0, (0.4 + 0.6 * sin(clamp(v, 0.0, 1.0) * 3.14159)) * (0.75 + 0.5 * acaso(floor(v * 24.0 + 0.5) + s * 31.0)), presa) : 0.0;
	} else if (m == 4) {
		L *= 1.0 + quente * 0.6;
		w *= 0.3 + 1.1 * v;
	} else if (m == 5) {
		w *= 0.5 + 0.7 * v;
	} else if (m == 7) {
		w *= 0.55 + 0.9 * v;
	} else {
		w *= pow(sin(clamp(v, 0.0, 1.0) * 3.14159), 0.6);
	}
	vec3 n = normalize(NORMAL + vec3(0.0, 0.0001, 0.0));
	float pe = MODEL_MATRIX[3].y;
	vec3 c = linha(m, VERTEX, n, v, s, L, pe);
	vec3 d = n;
	if (m != 3) {
		d = linha(m, VERTEX, n, v + 0.04, s, L, pe) - c;
	}
	vec3 olhar = normalize(CAMERA_POSITION_WORLD - c);
	vec3 lado = cross(d, olhar);
	float cl = length(lado);
	lado = cl > 0.0001 ? lado / cl : vec3(1.0, 0.0, 0.0);
	if (m == 6) {
		// a correnteza é uma cinta deitada para fora: aparece de lado e de cima
		vec3 fora = c - VERTEX;
		fora.y = 0.0;
		lado = normalize(vec3(0.0, 1.0, 0.0) + normalize(fora + vec3(0.0001)) * 0.7);
	}
	VERTEX = c + lado * UV.x * w * forca;
	NORMAL = olhar;
	v_uv = UV;
	v_s = vec4(s, L, float(m), CUSTOM0.w);
}
