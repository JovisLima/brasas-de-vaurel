// Mar pintado à mão, em tons de pedra e musgo (paleta fosca de 14/12, antes era turquesa de desenho): faixas de cor pela profundidade (turquesa na beira,
// azul fundo longe), duas marolas que inclinam a luz, espuma em renda onde a água encosta em qualquer coisa (costa, pedra,
// estaca, casco: pela profundidade da cena) e brilhos pequenos.
// COLOR.r traz a profundidade do fundo naquele ponto: (nível do mar - chão + 1) / 10; COLOR.g, a distância
// até a costa (/ 60 m), que dá as faixas de cor.
shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "res://scripts/clima.gdshaderinc"

uniform vec3 beira : source_color = vec3(0.47, 0.64, 0.58);
uniform vec3 raso : source_color = vec3(0.31, 0.5, 0.52);
uniform vec3 meio : source_color = vec3(0.22, 0.37, 0.46);
uniform vec3 fundo : source_color = vec3(0.15, 0.25, 0.36);
uniform vec3 espuma : source_color = vec3(0.86, 0.85, 0.78);
// peixes.gd: (x, z, raio, gelo) de cada cardume do mar, que congela numa placa só dele, e o balanço das placas (m)
uniform vec4 cardumes[2];
uniform vec2 deriva = vec2(0.0);
// ponte_magica.gd: a ponte do colosso. xy começo, zw rumo · comprimento (0 = não há), meia largura, até onde já subiu, até onde já afundou (m)
uniform vec4 ponte_onde = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 ponte_medida = vec4(0.0);
uniform vec3 ponte_cor : source_color = vec3(1.0, 0.5, 0.16);

// 0 de dia, 1 de noite (main._update_lighting)
uniform float noite = 0.0;
uniform sampler2D cena : hint_depth_texture, filter_nearest, repeat_disable;

varying vec3 mundo;
varying float prof;
varying float aberto;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	prof = COLOR.r * 10.0 - 1.0;
	aberto = COLOR.g;
	VERTEX.y += 0.05 * sin(TIME * 1.1 + mundo.x * 0.35 + mundo.z * 0.25);
	// clima: no calor o mar ferve e a superfície salta
	VERTEX.y += clima_agua.w * 0.13 * sin(TIME * 5.3 + mundo.x * 1.9) * sin(TIME * 4.1 + mundo.z * 2.3);
}

// Altura das ondas, de duas marolas que se cruzam (textura, não conta: a placa lê isto no mar inteiro).
float marola(vec2 p, float t) {
	float larga = texture(fosco_ruido, vec2(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6) * vec2(0.022, 0.036) + vec2(t * 0.007, t * 0.004)).r;
	float miuda = texture(fosco_ruido, p * vec2(0.085, 0.12) + vec2(-t * 0.016, t * 0.011)).r;
	return larga * 1.1 + miuda * 0.34;
}

// Teia da espuma: fios que se fecham em volta de buracos, de 0 (buraco) a 1 (fio)
float teia(vec2 p, float t) {
	float a = texture(fosco_ruido, p * 0.13 + vec2(t * 0.011, -t * 0.008)).r;
	float b = texture(fosco_ruido, vec2(p.y, -p.x) * 0.31 + vec2(-t * 0.014, t * 0.01) + a * 0.12).r;
	return 1.0 - min(abs(a - 0.5) * 3.4, 1.0) * 0.45 - min(abs(b - 0.5) * 3.8, 1.0) * 0.55;
}

void fragment() {
	vec2 p = mundo.xz;
	float t = TIME;
	// a beira treme um pouco (ruído), para a costa não ficar reta como a grade
	float tremor = (ruido(p * 0.35 + vec2(t * 0.15, -t * 0.1)) - 0.5) * 0.9;
	float d = prof + tremor;
	// ondas: a normal inclina a luz do sol, da lua e das lanternas; a crista clareia e a cava escurece
	const float VAO = 0.4;
	float alta = marola(p, t);
	vec2 desce = vec2(marola(p + vec2(VAO, 0.0), t) - alta, marola(p + vec2(0.0, VAO), t) - alta) / VAO;
	float calma = smoothstep(0.1, 1.6, d);  // na beirinha a água é rasa e lisa
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-desce.x * 1.15 * calma, 1.0, -desce.y * 1.15 * calma)), 0.0)).xyz);
	float crista = smoothstep(0.5, 1.0, alta);
	// faixas de cor, como pintura em camadas: pela distância da costa e pela profundidade
	float a = aberto * 60.0 + tremor * 3.0 + (alta - 0.72) * 9.0;
	vec3 cor = fundo;
	cor = mix(meio, cor, smoothstep(26.0, 38.0, a));
	cor = mix(raso, cor, smoothstep(10.0, 18.0, a));
	// turquesa colado na costa e em todo raso (os vaus dos colossos)
	cor = mix(beira, cor, min(smoothstep(4.0, 8.0, a), smoothstep(1.2, 2.8, d)));
	cor *= mix(0.8, 1.16, crista);
	// de noite a água fica funda e azul-esverdeada: o luar sozinho deixava o mar no mesmo lilás da pedra
	cor *= mix(vec3(1.0), vec3(0.55, 0.81, 0.8), noite);
	// fios claros de vento em cima das cristas, sem beira dura
	float fio = texture(fosco_ruido, p * vec2(0.035, 0.11) + vec2(t * 0.012, t * 0.005)).r;
	fio = smoothstep(0.86, 1.0, 1.0 - abs(fio - 0.5) * 5.0) * smoothstep(0.62, 0.95, alta) * smoothstep(0.8, 2.0, d);
	cor = mix(cor, vec3(0.7, 0.78, 0.78), fio * 0.2);
	// quanto de água há em cima do que está atrás dela (areia, pedra, estaca, casco): a espuma nasce ali
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 atras = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(cena, SCREEN_UV).r) * 2.0 - 1.0, 1.0);
#else
	vec4 atras = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(cena, SCREEN_UV).r, 1.0);
#endif
	float lamina = max(mundo.y - (INV_VIEW_MATRIX * vec4(atras.xyz / atras.w, 1.0)).y, 0.0);
	// espuma da costa: renda que rareia para o fundo e uma onda que chega, encosta e se desfaz
	float tela = teia(p, t);
	float esp = smoothstep(0.0, 0.3, exp(-lamina * 3.4) * 1.15 - (1.0 - tela) * 1.25);
	float ciclo = fract(t * 0.13 + texture(fosco_ruido, p * 0.012).r * 1.7);
	float onde = mix(1.15, 0.06, ciclo);
	float vem = smoothstep(onde - 0.05, onde, lamina) * (1.0 - smoothstep(onde, onde + 0.3, lamina));
	esp = max(esp, vem * smoothstep(0.3, 0.75, tela) * smoothstep(0.0, 0.3, ciclo) * (1.0 - smoothstep(0.8, 1.0, ciclo)) * 0.75);
	float clareia = 0.0;
	if (ponte_medida.x > 0.0) {
		// espuma que vai e volta em volta das lajes, água branca onde elas saem ou afundam, e a luz das letras no mar
		vec2 pd = p - ponte_onde.xy;
		vec2 pl = vec2(dot(pd, vec2(-ponte_onde.w, ponte_onde.z)), dot(pd, ponte_onde.zw));
		float mexe = ruido(p * 1.5 + vec2(t * 0.35, -t * 0.2)) * 0.7 + ruido(p * 3.7 - t * 0.3) * 0.3;
		float fora = max(abs(pl.x) - ponte_medida.y, max(ponte_medida.w - pl.y, pl.y - ponte_medida.z));
		// renda de espuma que rareia para fora, e um fio que se afasta e volta
		float leque = 0.95 + 0.45 * sin(t * 1.5 + ruido(p * 0.25) * 6.0);
		float volta = smoothstep(0.42, 0.52, mexe + 0.12 - max(fora + 0.2, 0.0) * 0.55);
		volta = max(volta, (1.0 - smoothstep(0.06, 0.14, abs(fora + (mexe - 0.5) * 1.1 - leque))) * step(0.46, ruido(p * 0.9 + t * 0.15)));
		vec2 borda = vec2(pl.y - ponte_medida.z, pl.y - ponte_medida.w) / 2.2;
		vec2 anda = vec2(step(ponte_medida.z, ponte_medida.x - 0.1), step(0.1, ponte_medida.w) * step(ponte_medida.w, ponte_medida.x - 0.1));
		float ferve = dot(exp(-borda * borda), anda) * (1.0 - smoothstep(-0.5, 2.0, abs(pl.x) - ponte_medida.y));
		volta *= smoothstep(-1.3, -0.4, fora);  // embaixo dela o mar fica escuro: é o que se vê pelas frestas
		esp = max(esp, max(volta, smoothstep(0.42, 0.52, mexe - 0.55 + ferve * 0.75)));
		clareia = exp(-max(fora, 0.0) * 0.5);
		cor = mix(cor, ponte_cor, clareia * 0.16);
	}
	cor = mix(cor, espuma * mix(1.0, 0.8, noite), esp);
	// brilhos pequenos: pontinhos que piscam
	vec2 cel = floor(p * 1.6);
	float h = hash(cel);
	vec2 dentro = fract(p * 1.6) - 0.5;
	float pisca = step(0.993, h) * (0.5 + 0.5 * sin(t * 3.0 + h * 40.0));
	float brilho = pisca * (1.0 - smoothstep(0.03, 0.09, length(dentro))) * smoothstep(1.0, 2.0, d);
	ALBEDO = cor;
	EMISSION = vec3(1.0, 1.0, 0.95) * brilho * 1.2 + espuma * esp * mix(0.12, 0.04, noite) + ponte_cor * clareia * mix(0.1, 0.03, esp);
	// só o bastante para o luar e as lanternas deixarem um rastro: não é espelho
	ROUGHNESS = mix(0.4, 1.0, esp);
	SPECULAR = mix(mix(0.22, 0.3, noite), 0.0, esp);
	// a lâmina fininha da beira deixa ver a areia molhada
	ALPHA = mix(mix(0.5, 0.96, smoothstep(0.0, 0.8, lamina)), 1.0, esp);
	// ---- clima (clima.gdshaderinc)
	if (clima_agua.z > 0.02) {
		ALBEDO += vec3(0.2, 0.22, 0.22) * clima_pingos(p, TIME).z * clima_agua.z;
	}
	if (clima_agua.w > 0.01) {
		// fervura: água turva e amarelada, bolhas que crescem e estouram, espuma em manchas que correm
		float f = clima_agua.w;
		float mancha = texture(fosco_ruido, p * 0.05 + vec2(t * 0.012, -t * 0.009)).r * 0.6 + texture(fosco_ruido, p * 0.17 - t * 0.02).r * 0.4;
		vec3 turva = mix(vec3(0.12, 0.16, 0.13), vec3(0.34, 0.33, 0.2), smoothstep(0.3, 0.65, mancha));
		ALBEDO = mix(ALBEDO, turva, f * 0.6);
		ALBEDO = mix(ALBEDO, vec3(0.62, 0.6, 0.48), f * smoothstep(0.56, 0.68, mancha) * 0.6);
		for (int k = 0; k < 3; k++) {
			vec2 bq = p * (k == 0 ? 0.8 : (k == 1 ? 1.5 : 2.7)) + float(k) * 3.7;
			vec2 bc = floor(bq);
			float bh = hash(bc);
			float bv = fract(t * (0.5 + bh * 0.6) + bh * 9.0);
			vec2 bd = fract(bq) - vec2(0.3 + 0.4 * hash(bc + 3.1), 0.3 + 0.4 * hash(bc + 7.7));
			float br = length(bd);
			float raio = 0.05 + 0.23 * sqrt(bv);
			float existe = smoothstep(0.42, 0.52, mancha + 0.12 * float(k)) * step(0.35, fract(bh * 5.3 + floor(t * (0.5 + bh * 0.6) + bh * 9.0) * 0.37)) * (1.0 - smoothstep(0.85, 1.0, bv));
			float casca = (1.0 - smoothstep(0.0, 0.035, abs(br - raio))) * existe;
			float luz = (1.0 - smoothstep(0.0, 0.05, length(bd + vec2(raio * 0.35)))) * existe;
			float cheio = (1.0 - smoothstep(raio - 0.03, raio, br)) * existe;
			ALBEDO = mix(ALBEDO, vec3(0.5, 0.5, 0.38), cheio * f * 0.45);
			ALBEDO = mix(ALBEDO, vec3(0.86, 0.84, 0.72), max(casca * 0.75, luz) * f);
		}
	}
	if (clima_agua.x > 0.01) {
		// gelo à deriva: o mar aberto não congela, mas a beira junta placas
		vec2 gq = (p - deriva) * 0.42;
		vec2 gc = floor(gq);
		float f1 = 9.0;
		float f2 = 9.0;
		vec2 gid = gc;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = gc + vec2(float(i), float(j));
				float gd = length(g + 0.15 + 0.7 * vec2(hash(g), hash(g + 5.3)) - gq);
				if (gd < f1) { f2 = f1; f1 = gd; gid = g; } else if (gd < f2) { f2 = gd; }
			}
		}
		// perto da costa quase todas as placas existem; longe, só algumas
		float perto = 1.0 - smoothstep(3.0, 20.0 * clima_agua.x + 3.0, a);
		float tem = smoothstep(0.0, 0.08, perto * clima_agua.x * 1.15 - hash(gid + 1.7));
		vec2 gm = (gid + 0.15 + 0.7 * vec2(hash(gid), hash(gid + 5.3))) / 0.42;
		for (int k = 0; k < 2; k++) {
			// as placas nascem no meio do cardume e fecham para fora
			tem = max(tem, smoothstep(0.0, 0.6, (cardumes[k].z + 4.0) * cardumes[k].w - distance(gm, cardumes[k].xy)));
		}
		float placa = smoothstep(0.05, 0.1, f2 - f1) * tem;
		vec2 rn = vec2(texture(fosco_ruido, p * 0.09).r, texture(fosco_ruido, p * 0.33).r);
		vec3 gelo = mix(vec3(0.42, 0.57, 0.64), clima_cor_neve(rn), smoothstep(0.1, 0.25, f2 - f1) * 0.85);
		ALBEDO = mix(ALBEDO, gelo, placa);
		EMISSION *= 1.0 - placa;
		ALPHA = mix(ALPHA, 1.0, placa);
	}
}
