// O que as três águas da Âncora da Maré Funda têm em comum (scripts/armas/ancora_mare.gd): massa escura no grosso, luz que passa no
// fino, o céu na quina e renda de espuma.
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float semente = 0.0;
uniform float dia = 1.0;
uniform float corpo = 1.0;
uniform float metros = 4.0;  // m de volta ou de caminho; nas voltas, múltiplo de 4 (o desenho fecha sem emenda)
uniform vec3 cor_miolo : source_color = vec3(0.6, 0.8, 0.78);
uniform vec3 cor_luz : source_color = vec3(0.03, 0.36, 0.38);
uniform vec3 cor_borda : source_color = vec3(0.004, 0.08, 0.1);
uniform vec3 leito : source_color = vec3(0.42, 0.4, 0.34);  // o chão que se vê por baixo dela

const vec3 SOL = vec3(-0.535, 0.802, -0.267);
const vec3 CEU = vec3(0.2, 0.3, 0.32);

// Renda de espuma em q (m; numa volta, só em vezes inteiras dos metros): fios com vãos; `quanto` de 0 a 1.
float renda(vec2 q, float quanto) {
	float fio = max(texture(ruidos, q * 0.5).a, texture(ruidos, q * 1.25 + 0.37).a * 0.86);
	float s = fio * 0.6 + texture(ruidos, q * 0.25 + 0.71).b * 0.4;
	return smoothstep(1.0 - quanto * 0.75, 1.16 - quanto * 0.75, s);
}

// Para onde o encrespado em q (m) pende.
vec2 ruga(vec2 q) {
	float h = texture(ruidos, q * 0.75).b;
	return vec2(h - texture(ruidos, (q + vec2(0.07, 0.0)) * 0.75).b, h - texture(ruidos, (q + vec2(0.0, 0.07)) * 0.75).b);
}

// Cor (com a cobertura no w). n: para fora da água; ver: do ponto para a câmera; fina: 0 massa funda, 1 lâmina; esp: espuma.
vec4 agua(vec3 n, vec3 ver, float fina, float esp) {
	n = dot(n, ver) < 0.0 ? -n : n;
	float quina = pow(1.0 - clamp(dot(n, ver), 0.0, 1.0), 3.0);
	float luz = clamp(dot(n, SOL) * 0.5 + 0.5, 0.0, 1.0);
	vec3 c = mix(cor_borda, cor_luz, clamp(luz * luz * 0.5 + fina * (0.2 + 0.35 * luz), 0.0, 1.0));
	c = mix(c, CEU, quina * 0.55);
	float brilha = pow(clamp(dot(reflect(-ver, n), SOL), 0.0, 1.0), 40.0);
	c += vec3(0.3, 0.38, 0.38) * brilha;
	float a = max(mix(0.9, 0.52, fina), max(quina * 0.85, brilha));
	c = mix(c, cor_miolo * (0.46 + 0.46 * luz), esp);
	return vec4(c * dia, mix(a, 0.93, esp));
}

// O que se vê através da água fica da cor dela: ela come o vermelho e deixa passar o verde e o azul. Sem isto, sobre areia ou neve
// ela sai parda. A mistura só escurece tudo por igual; o verde e o azul que faltam voltam pela cor do chão do lugar. c: cor;
// a: cobertura final. Devolve a cor já multiplicada e a cobertura nova.
vec4 filtra(vec3 c, float a) {
	vec3 passa = mix(vec3(1.0), vec3(0.38, 0.77, 0.93), smoothstep(0.0, 0.45, a));
	float claro = mix(0.12, 0.95, clamp((dia - 0.55) / 0.45, 0.0, 1.0));
	vec3 vista = mix(leito, vec3(dot(leito, vec3(0.3, 0.6, 0.1))), 0.35) * claro;
	return vec4(c * a + vista * (passa - passa.r) * (1.0 - a), 1.0 - (1.0 - a) * passa.r);
}
