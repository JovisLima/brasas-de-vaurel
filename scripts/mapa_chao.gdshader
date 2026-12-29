// O chão do mapa, pintado como num atlas: a cor de cada terra, a luz nas encostas, a tinta nos barrancos e na costa,
// a areia das praias e as ondas em volta. Tudo sai das grades do relevo (mapa_pintado.gd): aqui não há imagem pronta,
// então a costa fica lisa de perto e de longe. Vale no minimapa e no mapa inteiro: `mpp` diz quantos metros cabem num
// ponto da tela, e o que é traço de pena usa essa medida para ter sempre a mesma grossura.
shader_type canvas_item;

// metros do centro do mapa até a beira do desenho
uniform float alcance = 800.0;
// a grade do relevo: metros entre os pontos, pontos do centro até a beira e pontos por lado
uniform float passo = 2.0;
uniform float meio = 314.0;
uniform float lado = 629.0;
uniform sampler2D altura : filter_linear, repeat_disable;
// pontos da grade até a costa, só dentro d'água (0 em terra)
uniform sampler2D costa : filter_linear, repeat_disable;
uniform sampler2D praia : filter_linear, repeat_disable;
// distância até cada uma das 8 regiões: dois pontos por célula, quatro regiões em cada um
uniform sampler2D regioes : filter_nearest, repeat_disable;
uniform vec3 cores[8];
uniform vec3 cor_vila = vec3(0.47, 0.55, 0.33);
uniform vec2 raio_vila = vec2(30.0, 44.0);

// centro e meio lado, em metros, do que aparece no mapa agora
uniform vec3 janela = vec3(0.0, 0.0, 800.0);

varying vec2 mundo;

const vec3 TINTA = vec3(0.17, 0.11, 0.08);

float hash(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

vec2 na_grade(vec2 p) {
	return (p / passo + meio + 0.5) / lado;
}

float alto(vec2 p) {
	return texture(altura, na_grade(p)).r;
}

float ate_costa(vec2 p, float r) {
	return (texture(costa, na_grade(p)).r * 2.0 + texture(costa, na_grade(p + vec2(r, 0.0))).r + texture(costa, na_grade(p - vec2(r, 0.0))).r
		+ texture(costa, na_grade(p + vec2(0.0, r))).r + texture(costa, na_grade(p - vec2(0.0, r))).r) / 6.0 * passo;
}

vec3 cor_da_terra(vec2 p) {
	// a célula, com um tremido para a divisa parecer pincelada e não régua
	vec2 q = p + (vec2(ruido(p / 9.0), ruido(p / 9.0 + 41.0)) - 0.5) * 14.0;
	vec2 cel = clamp(floor(q / passo + meio + 0.5), vec2(0.0), vec2(lado - 1.0));
	ivec2 t = ivec2(int(cel.x) * 2, int(cel.y));
	vec4 a = texelFetch(regioes, t, 0);
	vec4 b = texelFetch(regioes, t + ivec2(1, 0), 0);
	float perto = min(min(min(a.x, a.y), min(a.z, a.w)), min(min(b.x, b.y), min(b.z, b.w)));
	vec4 pa = exp((perto - a) / 9.0);
	vec4 pb = exp((perto - b) / 9.0);
	vec3 c = cores[0] * pa.x + cores[1] * pa.y + cores[2] * pa.z + cores[3] * pa.w
		+ cores[4] * pb.x + cores[5] * pb.y + cores[6] * pb.z + cores[7] * pb.w;
	c /= dot(pa, vec4(1.0)) + dot(pb, vec4(1.0));
	return mix(cor_vila, c, smoothstep(raio_vila.x, raio_vila.y, length(p)));
}

void vertex() {
	// só o pedaço que cabe no disco: sem isto a placa pintaria a tela inteira para o recorte jogar fora
	mundo = clamp((UV * 2.0 - 1.0) * alcance, janela.xy - janela.z, janela.xy + janela.z);
	VERTEX = mundo + alcance;
}

void fragment() {
	vec2 p = mundo;
	float mpp = max(length(dFdx(p)), 0.02);
	float mar = ate_costa(p, max(passo, mpp));
	// terra
	vec3 c = cor_da_terra(p);
	float r = max(passo * 1.5, mpp * 1.5);
	vec2 sobe = vec2(alto(p + vec2(r, 0.0)) - alto(p - vec2(r, 0.0)), alto(p + vec2(0.0, r)) - alto(p - vec2(0.0, r))) / (2.0 * r);
	float ingreme = length(sobe);
	// luz de cima e da esquerda, em três tons como na pintura do jogo
	float luz = clamp(-dot(sobe, normalize(vec2(-0.6, -0.8))), -1.0, 1.0);
	luz = luz * 0.55 + (smoothstep(0.08, 0.2, luz) - smoothstep(0.08, 0.2, -luz)) * 0.45;
	c = mix(c, c * vec3(0.6, 0.58, 0.72), clamp(-luz, 0.0, 1.0) * 0.75);
	c = mix(c, min(c * 1.22 + vec3(0.07, 0.055, 0.02), vec3(1.0)), clamp(luz, 0.0, 1.0) * 0.8);
	c *= 0.93 + 0.14 * smoothstep(-12.0, 14.0, alto(p));
	// barranco: tinta riscada, onde não se passa a pé
	float risco = 0.65 + 0.35 * ruido(vec2(dot(p, vec2(0.8, -0.6)) / (mpp * 2.6), dot(p, vec2(0.6, 0.8)) / (mpp * 9.0)));
	c = mix(c, TINTA * 1.7, smoothstep(0.75, 1.5, ingreme) * 0.55 * risco);
	// pinceladas
	c *= 0.9 + 0.2 * (ruido(p / vec2(19.0, 11.0)) * 0.6 + ruido(p / vec2(5.0, 7.0) + 13.0) * 0.4);
	// praia
	float areia = smoothstep(0.25, 0.6, texture(praia, na_grade(p)).r);
	c = mix(c, vec3(0.9, 0.79, 0.57) * (0.94 + 0.1 * ruido(p / 3.0)), areia * 0.9);
	// mar: claro na beira, fundo longe dela, com duas ondas que respiram
	vec3 agua = mix(vec3(0.36, 0.6, 0.66), vec3(0.16, 0.33, 0.46), smoothstep(1.0, 34.0, mar));
	agua = mix(agua, vec3(0.12, 0.25, 0.38), smoothstep(30.0, 90.0, mar));
	agua *= 0.95 + 0.1 * ruido(p / vec2(40.0, 16.0));
	for (int i = 0; i < 2; i++) {
		float d = max(6.0, mpp * 4.0) * (1.0 + float(i) * 1.15) + sin(TIME * 0.7 - float(i) * 1.3) * max(0.7, mpp * 0.5);
		float falha = smoothstep(0.36, 0.56, ruido(p / (max(9.0, mpp * 9.0)) + float(i) * 17.0));
		agua += (1.0 - smoothstep(mpp * 0.5, mpp * 1.3, abs(mar - d))) * falha * (0.2 - 0.08 * float(i));
	}
	float molhado = smoothstep(1.0 - mpp * 0.6, 1.0 + mpp * 0.6, mar);
	c = mix(c, agua, molhado);
	// a costa: um traço de tinta, com a sombra da terra caindo na água
	c = mix(c, c * 0.72, molhado * (1.0 - smoothstep(1.0, 1.0 + max(3.0, mpp * 2.6), mar)) * 0.6);
	c = mix(c, TINTA, (1.0 - smoothstep(mpp * 0.55, mpp * 1.35, abs(mar - 1.0))) * 0.82 * step(0.02, mar));
	COLOR = vec4(c, 1.0);
}
