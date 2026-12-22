// Chão dos biomas: oito texturas pintadas, misturadas pelo peso de cada vértice.
// COLOR = pesos 0–3, CUSTOM0 = pesos 4–7, CUSTOM1.x = brilho (manchas), CUSTOM1.y = terra seca da beira,
// CUSTOM1.z = encosta íngreme (vira rocha, lida de lado para não esticar), CUSTOM1.w = trilha de terra batida.
// O chão é "pintado": a textura entra só como pincelada leve sobre a cor média de cada bioma, e por
// cima vêm manchas grandes de grama clara/escura/amarelada, manchas de terra, flores e as trilhas.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
// rugosidade/especular do bioma vêm de arte_fosca.gd (assets/arte/arte_fosca.tres)
#include "res://scripts/fosco.gdshaderinc"

uniform sampler2D t0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t4 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t5 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t6 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D t7 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ruido : filter_linear, repeat_enable;
uniform float escala = 0.111;
uniform vec3 terra_seca : source_color = vec3(0.45, 0.38, 0.31);

varying vec3 mundo;
varying vec4 w0;
varying vec4 w1;
varying vec4 extra;
varying vec3 nmundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w0 = COLOR;
	w1 = CUSTOM0;
	extra = CUSTOM1;
	nmundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

// Duas leituras (uma girada e maior) misturadas por ruído: a repetição some.
// Pintado: a cor média da textura (o mip mais baixo) com só um pouco do desenho dela por cima.
uniform float pincelada = 0.45;
vec3 ler(sampler2D t, vec2 uv, vec2 dx, vec2 dy, vec2 uv2, vec2 dx2, vec2 dy2, float m) {
	vec3 a = textureGrad(t, uv, dx, dy).rgb;
	vec3 b = textureGrad(t, uv2, dx2, dy2).rgb;
	vec3 det = mix(a, b, m);
	vec3 media = textureLod(t, vec2(0.5), 12.0).rgb;
	float l = dot(det - media, vec3(0.299, 0.587, 0.114));
	return media * (1.0 + l * pincelada * 2.2) + (det - media) * pincelada * 0.35;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

uniform vec3 grama_clara : source_color = vec3(0.62, 0.74, 0.3);
uniform vec3 grama_escura : source_color = vec3(0.24, 0.42, 0.2);
uniform vec3 terra : source_color = vec3(0.47, 0.42, 0.3);
uniform vec3 terra_batida : source_color = vec3(0.6, 0.53, 0.42);
uniform vec3 terra_pedreira : source_color = vec3(0.47, 0.44, 0.4);
uniform vec3 terra_salinas : source_color = vec3(0.74, 0.69, 0.6);
uniform vec3 terra_charco : source_color = vec3(0.4, 0.37, 0.25);
uniform vec3 terra_cinzas : source_color = vec3(0.3, 0.28, 0.28);
uniform vec3 terra_gelo : source_color = vec3(0.66, 0.79, 0.88);
uniform vec3 areia : source_color = vec3(0.91, 0.8, 0.58);

void fragment() {
	vec2 uv = mundo.xz * escala;
	mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	vec2 uv2 = giro * uv * 0.73 + vec2(0.37, 0.61);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 dx2 = dFdx(uv2);
	vec2 dy2 = dFdy(uv2);
	float m = smoothstep(0.35, 0.65, texture(ruido, mundo.xz * 0.012).r);
	vec3 cor = vec3(0.0);
	float soma = 0.0;
	// Divisa entre biomas: em vez de um degradê longo e lavado, cada bioma "avança" sobre o vizinho em
	// manchas irregulares (ruído em duas escalas, um padrão por bioma) e a passagem fica mais curta.
	float nb = texture(ruido, mundo.xz * 0.021 + vec2(0.11, 0.47)).r * 0.7 + texture(ruido, mundo.xz * 0.083 + vec2(0.71, 0.29)).r * 0.3;
	vec4 f0 = 0.5 + 0.5 * sin(6.2832 * (vec4(nb) * vec4(1.0, 1.37, 1.74, 2.11) + vec4(0.0, 0.25, 0.5, 0.75)));
	vec4 f1 = 0.5 + 0.5 * sin(6.2832 * (vec4(nb) * vec4(2.48, 2.85, 3.22, 3.59) + vec4(0.125, 0.375, 0.625, 0.875)));
	vec4 a0 = pow(max(w0, vec4(0.0)) * (0.35 + 1.3 * f0), vec4(2.2));
	vec4 a1 = pow(max(w1, vec4(0.0)) * (0.35 + 1.3 * f1), vec4(2.2));
	if (a0.r > 0.0005) { cor += ler(t0, uv, dx, dy, uv2, dx2, dy2, m) * a0.r; soma += a0.r; }
	if (a0.g > 0.0005) { cor += ler(t1, uv, dx, dy, uv2, dx2, dy2, m) * a0.g; soma += a0.g; }
	if (a0.b > 0.0005) { cor += ler(t2, uv, dx, dy, uv2, dx2, dy2, m) * a0.b; soma += a0.b; }
	if (a0.a > 0.0005) { cor += ler(t3, uv, dx, dy, uv2, dx2, dy2, m) * a0.a; soma += a0.a; }
	if (a1.r > 0.0005) { cor += ler(t4, uv, dx, dy, uv2, dx2, dy2, m) * a1.r; soma += a1.r; }
	if (a1.g > 0.0005) { cor += ler(t5, uv, dx, dy, uv2, dx2, dy2, m) * a1.g; soma += a1.g; }
	if (a1.b > 0.0005) { cor += ler(t6, uv, dx, dy, uv2, dx2, dy2, m) * a1.b; soma += a1.b; }
	if (a1.a > 0.0005) { cor += ler(t7, uv, dx, dy, uv2, dx2, dy2, m) * a1.a; soma += a1.a; }
	cor /= max(soma, 0.0001);
	// mais calmo que a arte crua, para combinar com os modelos e não brigar com a interface
	float cinza = dot(cor, vec3(0.299, 0.587, 0.114));
	cor = mix(vec3(cinza), cor, 0.82 - 0.25 * w1.b);
	// Cânion (auditoria 3, 20/12): a textura crua é vermelho-tijolo forte e gritava ao lado dos outros
	// biomas; vira ocre empoeirado (menos saturado, puxado para o barro), sem perder o tom quente
	vec3 ocre = mix(vec3(cinza), cor, 0.42) * vec3(1.07, 0.99, 0.84);
	cor = mix(cor, ocre, clamp(w1.r * 1.2, 0.0, 1.0) * 0.9);
	// Campo de Cinzas: chão de lava viva (textura do usuário, 12/12): a crosta fica cinza quente e as
	// rachaduras de lava ficam com a cor delas (e acendem lá embaixo, na EMISSION)
	vec3 c5l = textureGrad(t5, uv, dx, dy).rgb;
	float racha = smoothstep(0.12, 0.4, c5l.r - c5l.b);
	cor = mix(cor, mix(vec3(cinza) * vec3(1.02, 0.95, 0.9), cor, racha), 0.6 * w1.g);
	cor *= 0.9 * extra.x;
	// quanto do chão é grama (vila/campina, bosque, charco): é nele que entram as manchas e as flores
	float praia = clamp(-extra.y, 0.0, 1.0);
	float grama = w0.r + w0.g * 0.9 + w1.a * 0.7;
	grama *= (1.0 - extra.z) * (1.0 - praia);
	float n1 = texture(ruido, mundo.xz * 0.0045).r;
	float n2 = texture(ruido, mundo.xz * 0.017 + vec2(0.3, 0.7)).r;
	float n3 = texture(ruido, mundo.xz * 0.05 + vec2(0.61, 0.13)).r;
	// manchas grandes: clara e amarelada de um lado, verde fundo do outro
	float claro = smoothstep(0.3, 0.75, n1 * 0.7 + n2 * 0.3);
	vec3 tom = mix(grama_escura, grama_clara, claro);
	tom = mix(tom, tom * vec3(1.08, 1.0, 0.75), smoothstep(0.55, 0.8, n2));
	vec3 pintada = mix(cor, tom * (0.85 + 0.3 * dot(cor, vec3(0.333))), 0.55);
	cor = mix(cor, pintada, grama);
	// manchas de terra no meio da grama, com a beira irregular
	float mancha = smoothstep(0.71, 0.77, n2 * 0.75 + n3 * 0.35);
	cor = mix(cor, terra * (0.9 + 0.2 * n3), mancha * grama * 0.42);
	// trilhas de terra batida, com a beira tremida e um pouco mais escura
	// (o peso vem da grade de 2 m: a beira estreita e o ruído fino escondem os degraus da grade)
	float n4 = texture(ruido, mundo.xz * 0.31 + vec2(0.17, 0.83)).r;
	float tr = smoothstep(0.43, 0.53, extra.w + (n3 - 0.5) * 0.3 + (n4 - 0.5) * 0.16);
	// a terra da trilha é a do bioma: na mesma terra marrom, o gelo e as cinzas ganhavam manchas vermelhas
	vec3 terra_bioma = terra_batida;
	terra_bioma = mix(terra_bioma, terra_pedreira, clamp(w0.b, 0.0, 1.0));
	terra_bioma = mix(terra_bioma, terra_salinas, clamp(w0.a, 0.0, 1.0));
	terra_bioma = mix(terra_bioma, terra_charco, clamp(w1.a, 0.0, 1.0));
	terra_bioma = mix(terra_bioma, terra_cinzas, clamp(w1.g * 1.3, 0.0, 1.0));
	terra_bioma = mix(terra_bioma, terra_gelo, clamp(w1.b * 1.3, 0.0, 1.0));
	vec3 chao_trilha = terra_bioma * (0.88 + 0.24 * texture(ruido, mundo.xz * 0.21).r);
	cor = mix(cor, chao_trilha * mix(0.82, 1.0, smoothstep(0.62, 0.9, extra.w)), tr);
	// flores: um ponto colorido por célula de ~60 cm, só onde há grama, que some de longe
	vec2 cel = floor(mundo.xz * 1.7);
	float h = hash(cel);
	// (auditoria 3, 20/12) só em canteiros: sem o fundo de 4% espalhado pelo campo todo, que de cima
	// virava um pontilhado igual em toda a grama
	float densidade = smoothstep(0.55, 0.85, n3) * smoothstep(0.45, 0.7, n2) * 0.4;
	vec2 dentro = fract(mundo.xz * 1.7) - (hash2(cel) * 0.6 + 0.2);
	float tam = 0.11 + 0.06 * fract(h * 7.3);
	float pinta = 1.0 - smoothstep(tam * 0.7, tam, length(dentro));
	float longe = smoothstep(1.2, 0.35, length(fwidth(mundo.xz)) * 1.7);
	if (h < densidade) {
		float qual = fract(h * 13.7);
		vec3 flor = qual < 0.3 ? vec3(0.9, 0.88, 0.8) : (qual < 0.55 ? vec3(0.9, 0.78, 0.4) : (qual < 0.8 ? vec3(0.82, 0.55, 0.58) : vec3(0.62, 0.64, 0.85)));
		// tinta fosca: a flor se mistura um pouco com o verde de baixo, sem ponto chapado
		flor = mix(flor, cor, 0.3);
		cor = mix(cor, flor, pinta * longe * grama * (1.0 - tr) * (1.0 - mancha) * 0.85);
	}
	// encostas íngremes: rocha da Pedreira em projeção triplanar (de frente em X e em Z, misturadas pela
	// normal): a leitura antiga em (x+z, y) esticava a textura em listras nas encostas viradas na
	// diagonal, como as dos lados das pontes da vila. Os veios seguem a altura, mas tremidos por ruído.
	if (extra.z > 0.01) {
		vec3 bn = pow(abs(nmundo), vec3(4.0));
		bn /= max(bn.x + bn.y + bn.z, 0.0001);
		float er = escala * 1.6;
		vec2 ux = vec2(mundo.z, mundo.y * 1.15) * er;
		vec2 uz = vec2(mundo.x, mundo.y * 1.15) * er + vec2(0.37, 0.11);
		vec2 uy = mundo.xz * er + vec2(0.19, 0.63);
		vec3 rocha = textureGrad(t2, ux, dFdx(ux), dFdy(ux)).rgb * bn.x
			+ textureGrad(t2, uz, dFdx(uz), dFdy(uz)).rgb * bn.z
			+ textureGrad(t2, uy, dFdx(uy), dFdy(uy)).rgb * bn.y;
		float rq = texture(ruido, vec2(mundo.x + mundo.z, mundo.y) * 0.045).r;
		float veio = 0.88 + 0.12 * sin(mundo.y * 1.7 + rq * 9.0 + texture(ruido, mundo.xz * 0.03).r * 6.0);
		rocha = mix(vec3(dot(rocha, vec3(0.299, 0.587, 0.114))), rocha, 0.6) * vec3(0.92, 0.84, 0.78) * veio * 0.9;
		// manchas grandes de tom (musgo/pó) para a rocha não ficar lisa de longe
		rocha *= mix(vec3(1.0), vec3(0.86, 0.9, 0.8), smoothstep(0.45, 0.75, rq));
		cor = mix(cor, rocha, extra.z);
	}
	cor = mix(cor, terra_seca, max(extra.y, 0.0));
	// areia da praia, com ondulações de vento e uma faixa molhada mais escura perto da água
	if (praia > 0.0) {
		float ond = 0.94 + 0.06 * sin(mundo.x * 1.3 + mundo.z * 0.6 + texture(ruido, mundo.xz * 0.04).r * 5.0);
		vec3 a = areia * (0.9 + 0.2 * n3) * ond;
		a = mix(a, a * vec3(0.78, 0.74, 0.7), smoothstep(-15.0, -15.9, mundo.y));
		cor = mix(cor, a, smoothstep(0.0, 0.6, praia));
	}
	// quebra de repetição de longe: manchas largas de tom (a textura se repete a cada 11 m e, de cima,
	// as cópias apareciam em grade); fissuras finas onde o chão é rocha, cinza ou crosta de sal/gelo
	float nl = texture(ruido, mundo.xz * 0.0017 + vec2(0.71, 0.29)).r;
	cor *= 0.93 + 0.14 * smoothstep(0.25, 0.75, nl);
	float duro = clamp(extra.z + w0.b + w1.g * 0.7 + w0.a * 0.5 + w1.b * 0.5, 0.0, 1.0) * (1.0 - tr);
	if (duro > 0.01) {
		float fr = texture(ruido, mundo.xz * 0.14 + vec2(0.13, 0.57)).r;
		float linha = 1.0 - smoothstep(0.0, 0.025, abs(fr - 0.5));
		cor *= 1.0 - linha * duro * fosco_global.w * 1.6;
	}
	float clima_rug = max(fosco_global.x, 0.92);
	float clima_esp = 0.0;
	vec3 clima_brilho = vec3(0.0);
	vec3 clima_normal;
	float clima_molhou;
	clima_chao(mundo, abs(nmundo.y), tr, (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz, TIME, cor, clima_rug, clima_esp, clima_brilho, clima_normal, clima_molhou);
	ALBEDO = cor;
	float rug = fosco_global.x;
	float esp = fosco_global.y;
	vec2 uvb;
	if (fosco_no_mapa(fosco_area_bioma, mundo.xz, uvb) > 0.5) {
		vec4 a = texture(fosco_acabamento, uvb);
		rug = a.r;
		esp = a.g * 0.5;
	}
	// o chão é sempre a coisa mais fosca da tela; a praia molhada brilha um pouco
	ROUGHNESS = max(rug, 0.92);
	SPECULAR = mix(esp * 0.8, 0.3, praia * smoothstep(-15.0, -15.9, mundo.y));
	// brasas do Campo de Cinzas brilham um pouco
	if (w1.g > 0.004) {
		// lava viva: as rachaduras pulsam devagar, em ondas que andam pelo chão
		float brasa = smoothstep(0.18, 0.55, c5l.r - c5l.b);
		float onda = 0.65 + 0.35 * sin(TIME * 1.3 + texture(ruido, mundo.xz * 0.04).r * 9.0 + mundo.x * 0.05);
		float fluxo = 0.8 + 0.2 * sin(TIME * 3.1 + texture(ruido, mundo.xz * 0.2 + vec2(TIME * 0.02, 0.0)).r * 12.0);
		EMISSION = vec3(1.0, 0.38, 0.07) * brasa * w1.g * 1.8 * onda * fluxo;
	}
	// clima (clima.gdshaderinc): brasa na beira das queimadas; poças lisas e um pouco mais brilhantes
	EMISSION += clima_brilho;
	if (clima_molhou > 0.01) {
		NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(clima_normal, 0.0)).xyz, clima_molhou));
		SPECULAR = mix(SPECULAR, clima_esp, clima_molhou);
	}
	ROUGHNESS = min(ROUGHNESS, max(clima_rug, 0.3));
}
