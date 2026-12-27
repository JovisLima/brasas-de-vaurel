// O redemoinho dos portais, sem nada de 3D: usado pelos véus (portal_comum.gdshaderinc) e pela travessia na
// tela (portal_tela.gdshader). `energia` = assets/efeitos/fx_energia.png (R névoa, G fios, B raios).

uniform sampler2D energia : repeat_enable, filter_linear_mipmap;

// Lê a textura com o detalhe dado à mão: a emenda do ângulo (-PI/PI) não aparece.
vec4 ler(vec2 uv, float lod) { return textureLod(energia, uv, max(lod, 0.0)); }

// Uma profundidade do vórtice em `q` (1 = um `raio`). Devolve: x corpo da faixa, y crista, z névoa, w fios.
vec4 vortice(vec2 q, float px, float t, float voltas, float torce, float s) {
	float r = length(q) + 0.0001;
	float a = atan(q.y, q.x) / TAU;
	float l = log(r + 0.045);
	float lod = log2(512.0 * 0.6 * px / r);
	vec2 uvn = vec2(a * 2.0 + l * torce + t * 0.06, l * 0.5 + t * 0.16) + s;
	float n = ler(uvn, lod).r;
	// entorta a faixa com ondas largas (a névoa aqui rasgaria a espiral)
	float mole = sin(TAU * (a * 2.0 + l * 0.7 - t * 0.09) + s * 9.0) * 0.6 + sin(TAU * (a * 3.0 - l * 1.1 + t * 0.06) + 1.7 + s * 5.0) * 0.4;
	float n2 = ler(vec2(a - l * torce * 0.6 - t * 0.04, l * 0.9 + t * 0.23) + s * 1.7, lod).r;
	float fio = ler(vec2(a * 2.0 + l * torce * 1.4 + t * 0.1, l * 1.1 + t * 0.3) + s * 2.3, lod).g;
	// braço em espiral: sobe devagar e corta de repente; o corte é a crista acesa
	float fase = l * voltas + mole * 0.11 + (n - 0.5) * 0.10;
	float f = fract(fase - a + t * 0.3);
	// largura de um pixel na faixa; o ângulo tem um salto em -PI/PI, por isso vale a menor das duas leituras
	float aa = clamp((fwidth(fase) + min(fwidth(a), fwidth(fract(a)))) * 1.3, 0.004, 0.45);
	float corta = smoothstep(0.0, aa, 1.0 - f);
	float corpo = pow(f, 2.1) * corta + exp(-f * 7.0) * 0.42;  // e um resto de luz do lado de fora da crista
	float crista = smoothstep(0.91 - aa, 0.985, f) * corta;
	// as faixas não têm a mesma força a volta toda: some aqui, engrossa ali
	float forca = smoothstep(0.3, 0.68, n2);
	return vec4(corpo * mix(0.12, 1.3, forca) * mix(0.65, 1.25, fio), crista * mix(0.05, 1.0, forca), n, fio);
}
