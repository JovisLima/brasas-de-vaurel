// Projétil mágico com cauda, num quadro só: a cabeça fica na origem do nó e a cauda corre para trás (+Z do nó), sempre de
// lado para a câmera. A forma muda com o elemento (índice em Elementos.ORDEM): fogo, água e terra são uma bola que solta
// línguas; gelo é uma lasca de cristal com pó frio atrás; raio é um risco quebrado com o miolo aceso; sombra é uma chama
// negra de beira acesa. No projétil grande (`bola` 1) a cabeça fica redonda, com a brasa rodando por dentro: o ruído que
// desmancha um dardo pequeno deixaria a frente dela torta. Só visual. Uso: vfx_tiro.dardo.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform int elemento = 0;
uniform float raio = 0.2;     // da cabeça (m)
uniform float cauda = 1.6;    // comprimento da cauda (m)
uniform float forca = 1.0;    // 1 aceso, 0 apagado
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform float ritmo = 1.0;    // pressa das línguas (o orbe parado no cajado arde devagar)
uniform float bola = 0.0;     // 0 dardo, 1 projétil grande
uniform float fios = 0.0;     // 1: o pó frio do gelo corre em fios finos ao longo da cauda
uniform vec3 cor_miolo : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cor_borda : source_color = vec3(0.42, 0.08, 0.02);
uniform vec3 cor_acento : source_color = vec3(1.0, 0.72, 0.25);

const float FOLGA = 2.1;  // meio quadro, em raios da cabeça
const float CURTA = 1.3;  // a menor cauda, em raios: menos que isso cortaria a cabeça ao meio
varying vec2 q;           // em raios da cabeça: x para a frente (0 = meio da cabeça), y para o lado

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 frente = -normalize(MODEL_MATRIX[2].xyz);
	float r = raio * length(MODEL_MATRIX[0].xyz);
	vec3 lado = normalize(cross(frente, CAMERA_POSITION_WORLD - o));
	q = vec2(mix(-max(cauda / raio, CURTA) - 0.4, FOLGA, UV.x), (UV.y * 2.0 - 1.0) * FOLGA);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (frente * q.x + lado * q.y) * r, 1.0);
}

// Meia largura da labareda em cada ponto do comprimento: bola na frente, afinando para trás.
float corpo(float x, float c) {
	return x > 0.0 ? sqrt(max(0.0, 1.0 - x * x)) : pow(max(0.0, 1.0 + x / c), 0.75);
}

void fragment() {
	float c = max(cauda / raio, CURTA);
	float h = TIME * ritmo;
	float atras = clamp(-q.x / c, 0.0, 1.0);  // 0 na cabeça, 1 na ponta da cauda
	vec3 cor = vec3(0.0);
	float cobre = 0.0;
	if (elemento == 1) {
		// lasca facetada: ponta comprida na frente, talho curto atrás
		float w = q.x > -0.35 ? 0.62 * (1.0 - (q.x + 0.35) / 2.3) : 0.62 * (1.0 + (q.x + 0.35) / 1.25);
		float d = w - abs(q.y);
		float dentro = smoothstep(0.0, 0.07, d);
		float veio = texture(ruidos, vec2(q.x * 0.22 + semente, q.y * 0.5)).a;
		float face = q.y > w * 0.12 * sin(q.x * 3.0) ? 0.85 : 0.42;
		vec3 gelo = mix(cor_borda, cor_luz, face * (0.65 + 0.5 * veio));
		gelo = mix(gelo, cor_miolo, smoothstep(0.75, 0.95, veio) * 0.5 + (1.0 - smoothstep(0.0, 0.16, d)) * 0.75);
		cor = gelo * dentro;
		cobre = dentro * 0.96;
		// pó frio que fica para trás, em fios
		float n = mix(texture(ruidos, vec2(q.x * 0.07 + h * 1.3, q.y * 0.16 + semente)).g,
				texture(ruidos, vec2(q.x * 0.022 + h * 0.55, q.y * 0.34 + semente)).b, fios);
		float larg = mix(0.75, 1.5, atras);
		float po = smoothstep(0.42, 0.8, n + 0.25 * (1.0 - atras)) * (1.0 - smoothstep(larg * 0.4, larg, abs(q.y))) * (1.0 - atras) * step(q.x, 0.2) * (1.0 - dentro);
		cor += mix(cor_luz, cor_miolo, 0.35) * po * 0.55;
		cobre = max(cobre, po * 0.4);
	} else if (elemento == 3) {
		// risco quebrado que troca de desenho; o miolo é uma bola de luz com fagulhas
		float passo = floor(h * 24.0);
		float solta = smoothstep(0.0, 0.25, atras) * (1.0 - smoothstep(0.85, 1.0, atras));
		float fio = 0.0;
		float halo = 0.0;
		for (int i = 0; i < 3; i++) {
			float s = acaso(passo + float(i) * 17.0 + semente * 9.0);
			float y0 = (texture(ruidos, vec2(q.x * 0.045 + s, s * 3.1)).a - 0.5) * 2.4 + (texture(ruidos, vec2(q.x * 0.17 + s * 5.0, s)).g - 0.5) * 0.9;
			float dy = abs(q.y - y0 * solta);
			float fina = i == 0 ? 1.0 : 0.55;
			fio = max(fio, (1.0 - smoothstep(0.05, 0.17, dy / fina)) * fina);
			halo = max(halo, exp(-dy * dy * 5.0) * fina);
		}
		float vive = step(q.x, 0.0) * (1.0 - smoothstep(0.55, 1.0, atras));
		float r = length(q);
		float ang = atan(q.y, q.x) / 6.28318;
		float farpas = smoothstep(0.72, 0.95, texture(ruidos, vec2(ang + acaso(passo), r * 0.22 + acaso(passo + 3.0))).a) * (1.0 - smoothstep(0.9, 1.9, r));
		float clarao = exp(-r * r * 1.7);
		float miolo = 1.0 - smoothstep(0.38, 0.62, r + 0.08 * sin(h * 40.0));
		cor = cor_miolo * (miolo * 1.5 + fio * vive * 1.25) + cor_luz * (clarao * 0.9 + halo * vive * 0.6) + mix(cor_acento, cor_miolo, 0.35) * farpas * 1.2;
		cor += cor_acento * exp(-pow((r - 0.8) * 3.6, 2.0)) * 0.3;
		float escuro = max(exp(-r * r * 0.75), halo * vive) * 0.6;
		cor += cor_borda * escuro * 0.4;
		cobre = clamp(escuro + miolo + fio * vive * 0.6, 0.0, 1.0);
	} else {
		// labareda: o ruído corre para trás e come a cauda
		float n = texture(ruidos, vec2(q.x * 0.075 + h * 1.5 + semente, q.y * 0.17 + semente * 3.0)).b;
		float g = texture(ruidos, vec2(q.x * 0.16 + h * 2.3, q.y * 0.3 - semente)).g;
		float y = q.y + (n - 0.5) * 1.5 * smoothstep(0.0, 0.5, atras);
		float w = corpo(q.x, c) * 1.12;
		float k = (w - abs(y)) / max(0.22, w);
		if (q.x > 0.0) {
			k = 1.0 - length(q) / 1.12;
		}
		// na bola grande a cabeça é inteira desde que nasce, e as línguas só se soltam atrás dela
		float rasga = (n - 0.5) * 0.75 + (g - 0.5) * 0.35;
		k += rasga * mix(1.0, smoothstep(0.7, -1.3, q.x), bola) - atras * 0.5;
		k = mix(k, max(k, 1.0 - length(q) / 1.12 + rasga * 0.22), bola);
		float chama = smoothstep(0.0, 0.14, k) * smoothstep(1.0, 0.86, atras) * (1.0 - smoothstep(1.35, 1.9, length(vec2(max(q.x, 0.0), q.y))));
		if (elemento == 5) {
			float beira = smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.1, 0.42, k));
			cor = mix(cor_luz, cor_acento, smoothstep(0.45, 0.75, g)) * beira * 0.95 + cor_borda * 0.4 * chama;
			cor += cor_miolo * exp(-dot(q, q) * 9.0) * 0.8;
			cobre = chama * 0.95;
		} else {
			// a brasa da bola grande corre por dentro: crosta em volta, línguas claras e veios finos na crosta
			float brasa = texture(ruidos, vec2(q.x * 0.13 + h * 1.1 - semente, q.y * 0.17 + h * 0.25)).b;
			float lingua = texture(ruidos, vec2(q.x * 0.21 + h * 1.9, q.y * 0.4 + semente)).g;
			float dentro = k + bola * ((brasa - 0.5) * 0.9 + (lingua - 0.5) * 0.5 - 0.12);
			float quente = smoothstep(mix(0.42, 0.6, bola), mix(0.95, 1.2, bola), dentro) * (1.0 - atras * 0.8);
			cor = mix(cor_borda, cor_luz, smoothstep(0.04, 0.4, mix(k, min(k, dentro + 0.3), bola)));
			cor = mix(cor, cor_acento, smoothstep(0.35, 0.7, dentro) * 0.75);
			cor = mix(cor, cor_miolo, quente);
			float veio = smoothstep(0.7, 0.92, texture(ruidos, vec2(q.x * 0.17 + h * 1.3, q.y * 0.23 - semente)).a);
			cor += cor_acento * veio * bola * 0.7 * (1.0 - smoothstep(0.3, 0.7, dentro)) * smoothstep(0.05, 0.25, k);
			cor *= chama;
			cobre = chama * mix(0.95, 0.6, atras);
		}
		// brilho fraco em volta da cabeça
		cor += cor_luz * exp(-dot(q, q) * 0.8) * 0.16 * (1.0 - chama);
	}
	// nunca corta reto na beira do quadro
	float beirada = (1.0 - smoothstep(FOLGA - 0.35, FOLGA, abs(q.y))) * (1.0 - smoothstep(FOLGA - 0.35, FOLGA, q.x));
	ALBEDO = cor * brilho * forca * beirada;
	ALPHA = clamp(cobre * forca * beirada, 0.0, 1.0);
}
