// Comum às peças 3D de efeito (scripts/vfx_malhas.gd): relógio, chão do mapa, curvas e sorteio. Só visual.
global uniform sampler2D fosco_altura;
global uniform vec4 fosco_area_altura;

uniform float t = 0.0;      // segundos desde que a peça nasceu (Tween do vfx_malhas)
uniform float segue = 0.0;  // 1 = a malha acompanha o relevo; 0 = fica na altura em que nasceu
// a ponte do colosso, se há uma de pé (ponte_magica.por_no_chao): xyz onde o tampo começa, w metros · xy rumo, z quanto sobe por metro, w meia largura
uniform vec4 ponte_de = vec4(0.0);
uniform vec4 ponte_rumo = vec4(0.0);
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // R riscos finos, G riscos largos, B nuvem, A veios

// Altura do chão em (x, z) do mundo, nos mesmos dois triângulos por quadrado da malha desenhada (relevo.altura_malha): pela
// média do quadrado inteiro o efeito afunda nas dobras do terreno. Fora do mapa, ou sem `segue`, devolve `base`.
float chao_em(vec2 xz, float base) {
	vec2 uv = (xz - fosco_area_altura.xy) * fosco_area_altura.z;
	vec2 dentro = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	ivec2 lado = textureSize(fosco_altura, 0);
	vec2 g = uv * vec2(lado) - 0.5;
	ivec2 i = clamp(ivec2(floor(g)), ivec2(0), max(lado - 2, ivec2(0)));
	vec2 f = clamp(g - vec2(i), 0.0, 1.0);
	float metade = step(1.0, f.x + f.y);
	vec2 k = mix(f, 1.0 - f.yx, metade);
	float a = texelFetch(fosco_altura, i + ivec2(int(metade)), 0).r;
	float b = texelFetch(fosco_altura, i + ivec2(1, 0), 0).r;
	float c = texelFetch(fosco_altura, i + ivec2(0, 1), 0).r;
	float h = mix(base, a + (b - a) * k.x + (c - a) * k.y, segue * fosco_area_altura.w * dentro.x * dentro.y);
	vec2 q = xz - ponte_de.xz;
	float u = dot(q, ponte_rumo.xy);
	bool na_ponte = u > 0.0 && u < ponte_de.w && abs(dot(q, vec2(ponte_rumo.y, -ponte_rumo.x))) < ponte_rumo.w;
	return na_ponte ? max(h, mix(base, ponte_de.y + ponte_rumo.z * u, segue)) : h;
}

// Ruído em volta de um ponto (u pelo ângulo, `rep.x` vezes por volta; `rep.y` vezes por raio); `passo` = fwidth(r). O
// nível da textura sai do raio: pela derivada do ângulo, a emenda da volta vira um risco.
vec4 em_volta(vec2 uv, float r, float passo, vec2 rep) {
	float l = max(rep.x / (6.28318 * max(r, 0.03)), rep.y) * passo * 512.0;
	return textureLod(ruidos, uv, clamp(log2(max(l, 1.0)), 0.0, 7.0));
}

// Quanto da peça se vê a esta distância da câmera: a que passa rente à lente (cena do sino, câmera baixa) se desfaz em vez de
// cobrir a tela. `na_vista` = VERTEX do fragment. No jogo a câmera fica a mais de 12 m e nada muda.
float longe_da_lente(vec3 na_vista) {
	return smoothstep(1.5, 7.0, -na_vista.z);
}

// 0→1 rápido e freando.
float sai(float k) {
	float q = 1.0 - clamp(k, 0.0, 1.0);
	return 1.0 - q * q * q;
}

// 0→1 passando ~12% do ponto e voltando.
float mola(float k) {
	float q = clamp(k, 0.0, 1.0) - 1.0;
	return 1.0 + 2.9 * q * q * q + 1.9 * q * q;
}

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

// Face da malha no pixel, pelas derivadas da posição. Num triângulo sem área na tela (visto de quina, ou menor que um pixel) o
// produto dá zero e, normalizado, vira um pixel sem valor que o brilho da tela espalha num disco branco: ali vale `senao`.
vec3 faceta(vec3 dx, vec3 dy, vec3 senao) {
	vec3 n = cross(dx, dy);
	float l = length(n);
	return l > 1e-12 ? n / l : senao;
}

vec3 gira(vec3 v, vec3 eixo, float ang) {
	return v * cos(ang) + cross(eixo, v) * sin(ang) + eixo * dot(eixo, v) * (1.0 - cos(ang));
}

// Figura de Chladni: f(q) de uma placa que soa, e a inclinação dela. O pó para onde f = 0. `q`: -1 a 1 na placa (fora disso o
// desenho se repete espelhado); `m`: os dois modos (quanto maiores, mais agudo e mais fino); `s`: 1 ou -1 (as duas figuras do par).
vec3 placa(vec2 q, vec2 m, float s) {
	vec2 u = (q + 1.0) * 1.570796;
	vec4 c = cos(vec4(m.x * u.x, m.y * u.y, m.y * u.x, m.x * u.y));
	vec4 z = sin(vec4(m.x * u.x, m.y * u.y, m.y * u.x, m.x * u.y));
	return vec3(c.x * c.y + s * c.z * c.w, -m.x * z.x * c.y - s * m.y * z.z * c.w, -m.y * c.x * z.y - s * m.x * c.z * z.w) * vec3(1.0, 1.570796, 1.570796);
}

// Uma figura por toque, da mais grave (0) à mais aguda (7); 8 e 9 são tortas, de sino rachado.
vec3 toque(vec2 q, float n) {
	int k = clamp(int(n + 0.5), 0, 9);
	return k == 0 ? placa(q, vec2(2.0, 4.0), 1.0) : k == 1 ? placa(q, vec2(3.0, 5.0), 1.0) : k == 2 ? placa(q, vec2(4.0, 6.0), 1.0)
			: k == 3 ? placa(q, vec2(2.0, 6.0), 1.0) : k == 4 ? placa(q, vec2(3.0, 7.0), 1.0) : k == 5 ? placa(q, vec2(5.0, 7.0), 1.0)
			: k == 6 ? placa(q, vec2(4.0, 8.0), 1.0) : k == 7 ? placa(q, vec2(6.0, 8.0), 1.0) : k == 8 ? placa(q, vec2(1.0, 4.0), -1.0) : placa(q, vec2(2.0, 5.0), 1.0);
}
