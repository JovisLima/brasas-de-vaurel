// O que ninguém do grupo viu ainda, coberto por nuvens de borda macia; além da Névoa que Sobe (e da beira do mundo), o mar
// de névoa. Os dois ficam por cima do chão pintado (mapa_pintado.gd) e por baixo dos ícones.
shader_type canvas_item;

uniform float alcance = 800.0;
// metros do centro até a beira da grade do que já foi visto (minimapa.ALCANCE) e quantas células ela tem de lado
uniform float alcance_visto = 640.0;
uniform float celulas = 192.0;
// um byte por célula: 1 = visto (chega aqui como 1/255, em meia precisão para o filtro não arredondar)
uniform sampler2D visto : filter_linear, repeat_disable;
uniform float raio_nevoa = 625.0;
uniform float raio_mapa = 620.0;

// centro e meio lado, em metros, do que aparece no mapa agora
uniform vec3 janela = vec3(0.0, 0.0, 800.0);

varying vec2 mundo;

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

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + vec2(37.2, 91.7)));
}

// tufos redondos que se emendam sem vinco: x = altura (1 no alto do tufo), yz = para que lado a barriga dele cai
vec3 tufos(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float soma = 0.0001;
	float alto = 0.0;
	vec2 para = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = vec2(float(x), float(y));
			vec2 h = hash2(i + c);
			vec2 d = f - (c + 0.15 + h * 0.7);
			float q = dot(d, d) / (0.5 + 0.8 * h.y);
			float w = exp(-7.0 * q);
			soma += w;
			alto += w * (1.0 - q);
			para += w * d;
		}
	}
	return vec3(clamp(alto / soma, 0.0, 1.0), para / soma);
}

float ja_visto(vec2 p) {
	vec2 uv = (p / alcance_visto + 1.0) * 0.5;
	float soma = texture(visto, uv).r * 2.0;
	// uma volta de oito em torno do ponto arredonda o degrau das células
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854 + 0.4;
		soma += texture(visto, uv + vec2(cos(a), sin(a)) * 1.3 / celulas).r;
	}
	return soma * 25.5;
}

void vertex() {
	// só o pedaço que cabe no disco: sem isto a placa pintaria a tela inteira para o recorte jogar fora
	mundo = clamp((UV * 2.0 - 1.0) * alcance, janela.xy - janela.z, janela.xy + janela.z);
	VERTEX = mundo + alcance;
}

void fragment() {
	vec2 p = mundo;
	float mpp = max(length(dFdx(p)), 0.02);
	// tufos do mesmo tamanho na tela, de perto e de longe
	float tufo = clamp(mpp * 27.0, 15.0, 80.0);
	vec2 vento = vec2(TIME * 0.016, TIME * 0.006);
	vec2 q = p / tufo + vento;
	q += (vec2(ruido(q * 1.3), ruido(q * 1.3 + 19.0)) - 0.5) * 0.5;
	vec3 grande = tufos(q);
	vec3 miudo = tufos(q * 2.6 + 5.0);
	float manchas = ruido(p / (tufo * 3.0) - vento * 0.4);
	float n = grande.x * 0.7 + miudo.x * 0.3;
	// a beira do que já se viu acompanha os tufos
	float v = ja_visto(p) + (n - 0.7) * 0.4;
	float cobre = 1.0 - smoothstep(0.42, 0.58, v);
	float sombra = (1.0 - smoothstep(0.5, 1.0, v)) * 0.36;
	// a luz vem de cima e da esquerda: cada tufo tem a crista clara e a barriga na sombra
	float luz = dot(grande.yz * 0.75 + miudo.yz * 0.28, vec2(-0.6, -0.8));
	float crista = clamp(0.48 + luz * 0.85 + (manchas - 0.5) * 0.45, 0.0, 1.0);
	vec3 c = mix(vec3(0.41, 0.42, 0.53), vec3(0.68, 0.69, 0.77), smoothstep(0.1, 0.9, crista));
	// a borda da nuvem pega luz
	c = mix(c, vec3(0.84, 0.83, 0.88), smoothstep(0.1, 0.45, v) * 0.55);
	// a Névoa que Sobe já engoliu: mais escura e arroxeada, com a beira acesa
	float raio = length(p) + (n - 0.5) * 16.0;
	float limite = min(raio_nevoa, raio_mapa);
	float engolido = smoothstep(limite - 3.0, limite + 7.0, raio);
	float subindo = 1.0 - step(raio_mapa, raio_nevoa);
	vec3 funda = mix(vec3(0.24, 0.2, 0.34), vec3(0.5, 0.43, 0.63), smoothstep(0.1, 0.9, crista));
	c = mix(c, funda, engolido * mix(0.75, 1.0, subindo));
	float a = max(cobre, engolido);
	float beira = (1.0 - smoothstep(max(1.2, mpp), max(3.0, mpp * 2.4), abs(raio - limite))) * subindo;
	c = mix(c, vec3(0.93, 0.86, 1.0), beira * 0.9);
	a = max(a, beira);
	COLOR = vec4(c * a / max(a + sombra * (1.0 - a), 0.001), a + sombra * (1.0 - a));
}
