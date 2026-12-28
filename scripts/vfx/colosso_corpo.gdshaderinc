// Pele dos colossos elementais (scripts/pele_elemental.gd): troca o shader do corpo (inimigo_tripo.gdshader) por este, com
// os MESMOS uniforms de estado (est, brilho, preparo...), então golpe, fúria, dano e morte seguem funcionando.
// A pintura do modelo vira só claro e escuro; a cor, os veios e o que escorre vêm do elemento, desenhados na pose de
// repouso (CUSTOM0 = posição, CUSTOM1 = normal) para não nadar quando ele se mexe. Só colossos com esqueleto. Só visual.
uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, G riscos largos, B nuvem, A veios

// 0 fogo · 1 gelo · 2 água · 3 raio · 4 terra · 5 sombra
uniform int elemento = 0;
uniform vec3 cor_a : source_color = vec3(0.05);
uniform vec3 cor_b : source_color = vec3(0.4);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.6);
uniform vec3 cor_acento : source_color = vec3(1.0, 0.7, 0.25);
uniform float claro = 0.13;    // luminância das partes claras da pintura (cada modelo tem a sua)
uniform float metros = 12.0;   // tamanho do modelo: o desenho tem a mesma escala em todos
uniform float nitido = 0.0;    // 1 = corpo de pintura nítida: a pedra, o tijolo e as dobras pintadas aparecem, e o elemento entra em detalhe fino
uniform vec3 fraco = vec3(0.0, -9.0, 0.0);  // a brasa das costas (ponto fraco), na pose de repouso: ali o elemento recua

// iguais aos do inimigo_tripo.gdshader (quem escreve não sabe qual dos dois está em uso)
uniform int modo = 0;
uniform float torre_y = 0.42;
uniform vec4 inteira = vec4(0.0);  // o que segue como era em qualquer elemento (o sino): x e z do meio, raio, altura mínima
uniform int olhos = 0;
uniform float forca_olhos = 2.5;
uniform float olho_brando = 0.0;  // 1 = o que acende é grande (os carretéis do Tecelão, a espiral do Eco): guarda a cor em vez de estourar em branco
uniform vec3 est = vec3(0.0);   // fase, fúria, rachada
uniform float brilho = 0.0;     // apanhou
uniform float preparo = 0.0;    // vai bater
uniform float contraluz = 0.0;  // borda fria que separa o corpo do chão escuro
uniform vec3 cor_contraluz : source_color = vec3(0.62, 0.68, 0.9);

varying vec3 v_p;
varying vec3 v_n;

#include "res://scripts/pintura_acesa.gdshaderinc"

#ifdef MORTE
#include "res://scripts/vfx/colosso_desfaz.gdshaderinc"
#endif

void vertex() {
	v_p = CUSTOM0.xyz * metros;
	v_n = CUSTOM1.xyz;
#ifdef MORTE
	FIM_VERTICE
#endif
}

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

// O mesmo desenho visto pelos três lados, para não esticar nem mostrar a emenda da pintura.
vec4 tri(vec3 p, vec3 b) {
	return texture(ruidos, p.zy) * b.x + texture(ruidos, p.xz) * b.y + texture(ruidos, p.xy) * b.z;
}

void fragment() {
	vec4 cor = texture(textura, UV);
	NORMAL_MAP = texture(relevo, UV).rgb;
	vec3 nb = pow(abs(normalize(v_n)), vec3(4.0));
	nb /= nb.x + nb.y + nb.z;
	vec3 n_mundo = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float fres = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lum = dot(cor.rgb, vec3(0.3, 0.59, 0.11));
	float tom = pow(clamp(lum / claro, 0.0, 1.0), 0.6);
	float furia = est.y;
	float vivo = 1.0 + furia * (0.7 + 0.3 * sin(TIME * 5.0));

	float veio = tri(v_p * 0.17, nb).a;
	vec4 miudo = tri(v_p * 0.55 + 0.37, nb);
	float grao = miudo.b;
	float nuvem = tri(v_p * 0.07 + 0.11, nb).b;
	// em volta da brasa das costas o elemento recua: o ponto fraco continua sendo a única brasa dali
	float longe = smoothstep(0.05 + 0.02 * nitido, 0.13 + 0.06 * nitido, distance(v_p / metros, fraco));
	float cima = smoothstep(0.1, 0.8, n_mundo.y + (grao - 0.5) * 0.9);

	vec3 alb = mix(cor_a, cor_b, tom);
	vec3 emi = vec3(0.0);
	float rug = 0.9;
	float esp = 0.2;

	if (elemento == 0) {
		// fogo: crosta apagada que racha em placas; a lava corre nas frestas e abre onde está mais quente
		float corre = tri(v_p * 0.09 + vec3(0.0, -TIME * 0.035, 0.0), nb).b;
		float quente = smoothstep(0.42, 0.75, corre) * (0.65 + 0.35 * sin(TIME * 1.3 + nuvem * 9.0));
		float abre = mix(0.9, 0.7, quente) - furia * 0.08;
		float lava = smoothstep(abre, abre + 0.13, veio) * longe;
		float miolo = smoothstep(abre + 0.1, abre + 0.3, veio + quente * 0.06) * longe;
		alb *= mix(1.0, 0.25, smoothstep(abre - 0.25, abre, veio));
		alb = mix(alb, vec3(0.3, 0.27, 0.25) * (0.5 + 0.8 * grao), cima * 0.45);
		emi = mix(cor_luz * vec3(1.0, 0.75, 0.7), cor_miolo, miolo * (0.35 + 0.65 * quente)) * lava * (0.9 + 1.5 * quente);
		emi += cor_luz * smoothstep(abre - 0.3, abre, veio) * quente * 0.16 * longe;
	} else if (elemento == 1) {
		// gelo: corpo fechado por dentro, geada em cima e nas quinas, veios azuis acesos no fundo das rachas
		float fio = smoothstep(0.84, 0.97, veio) * longe;
		float fundo = smoothstep(0.5, 0.9, veio);
		alb = mix(alb, cor_a, fundo * 0.55);
		float geada = clamp(cima * 0.8 + smoothstep(0.7, 1.0, tom) * 0.35, 0.0, 1.0);
		alb = mix(alb, vec3(0.8, 0.91, 1.0), geada * (1.0 - fio) * 0.75);
		alb *= mix(0.62, 1.0, smoothstep(0.1, 0.55, tom + cima * 0.5));
		float pulsa = 0.7 + 0.3 * sin(TIME * 1.1 + v_p.y * 0.8);
		emi = mix(cor_luz, cor_miolo, fio * 0.6) * fio * 1.25 * pulsa + cor_luz * fundo * 0.07;
		emi += cor_luz * pow(fres, 2.6) * 0.4;
		rug = mix(0.36, 0.8, geada);
		esp = 0.5;
	} else if (elemento == 2) {
		// água: pele escura e encharcada; a água desce em lençóis pelos lados e junta espuma onde cai
		vec2 lado = vec2(0.24, 0.05);
		float d1 = texture(ruidos, vec2(v_p.z, v_p.y) * lado + vec2(0.0, TIME * 0.17)).g;
		float d2 = texture(ruidos, vec2(v_p.x, v_p.y) * lado + vec2(0.4, TIME * 0.17)).g;
		float desce = mix(d2, d1, nb.x / max(nb.x + nb.z, 0.001));
		float fino = texture(ruidos, vec2(v_p.x + v_p.z, v_p.y) * vec2(0.5, 0.06) + vec2(0.0, TIME * 0.31)).r;
		float lencol = smoothstep(0.5, 0.78, desce + (nuvem - 0.5) * mix(0.7, 1.5, nitido) - 0.08 * nitido) * (1.0 - cima * 0.6);
		alb = mix(alb, cor_b * 1.25, lencol * 0.55);
		float espuma = lencol * smoothstep(0.55, 0.85, fino);
		if (nitido > 0.0) {
			// de perto, fios tortos que descem aos pedaços e juntam nas dobras: riscos paralelos parecem arranhão
			float solto = tri(v_p * vec3(0.8, 0.4, 0.8) + vec3(0.0, TIME * 0.12, 0.0), nb).b;
			float fios = tri(v_p * vec3(2.4, 0.42, 2.4) + vec3(0.0, TIME * 0.2, 0.0), nb).b;
			espuma = lencol * smoothstep(0.54, 0.8, fios * 0.58 + solto * 0.44 + (0.5 - tom) * 0.14) * 0.6;
		}
		alb = mix(alb, mix(vec3(0.78, 0.92, 0.95), vec3(0.52, 0.76, 0.84), nitido), clamp(espuma, 0.0, 1.0) * 0.8);
		// luz de bicho do fundo do mar, que acende e apaga nos veios
		float fio = smoothstep(0.86, 0.97, veio) * longe;
		emi = cor_acento * fio * (0.35 + 0.5 * smoothstep(0.35, 1.0, sin(TIME * 0.9 - v_p.y * 0.7))) * mix(1.0, 0.65, nitido);
		emi += cor_luz * (pow(fres, 3.0) * 0.35 + lencol * 0.05);
		// pedra molhada: só onde a água corre ela espelha
		rug = mix(mix(0.16, 0.62 - 0.3 * lencol, nitido), 0.5, clamp(espuma, 0.0, 1.0));
		esp = mix(0.7, 0.25 + 0.3 * lencol, nitido);
	} else if (elemento == 3) {
		// raio: pedra escura carregada; os veios piscam por pedaços e uma onda de carga sobe pelo corpo
		float fio = smoothstep(0.84, 0.95, veio) * longe;
		float fino = smoothstep(0.88, 0.98, miudo.a) * longe;
		vec3 cel = floor(v_p * 0.45 + nuvem * 1.4);
		float n = cel.x + cel.y * 7.0 + cel.z * 13.0;
		float pisca = step(0.5, acaso(n + floor(TIME * 7.0 + acaso(n)))) * (0.6 + 0.4 * acaso(floor(TIME * 24.0) + n));
		float onda = exp(-pow((fract(TIME * 0.32) * 17.0 - 2.0 - v_p.y) * 0.8, 2.0));
		float carga = clamp(0.18 + 0.75 * pisca + 1.3 * onda, 0.0, 1.6);
		alb = mix(alb, cor_a * 0.6, smoothstep(0.6, 0.9, veio) * 0.7);
		emi = mix(cor_luz, cor_miolo, fio * carga) * (fio * 2.6 + fino * 0.8 * onda) * carga;
		emi += cor_luz * smoothstep(0.55, 0.9, veio) * carga * 0.1 + cor_luz * pow(fres, 3.0) * (0.22 + 0.4 * onda);
		rug = 0.55;
		esp = 0.4;
	} else if (elemento == 4) {
		// terra: barro seco partido em placas, poeira clara por cima, um resto de musgo e luz de âmbar no fundo das frestas
		float fresta = smoothstep(0.72, 0.9, veio);
		alb *= mix(1.0, 0.22, fresta);
		alb = mix(alb, alb * vec3(1.25, 0.95, 0.72), smoothstep(0.45, 0.7, nuvem) * 0.6);
		float po = smoothstep(0.35, 0.7, cima * 0.8 + (grao - 0.5) * 0.7);
		float musgo = smoothstep(0.88, 1.05, cima * 0.75 + (nuvem - 0.5) * 1.3 + (grao - 0.5) * 0.4);
		if (nitido > 0.0) {
			// de perto: terra batida que deixa ver a pedra pintada, e musgo em tufos, mais cheio nas dobras
			float fino = tri(v_p * 1.7 + 0.21, nb).b;
			alb *= 0.6 + 0.8 * fino;
			alb = mix(alb, vec3(0.46, 0.31, 0.17) * (0.3 + 0.45 * tom + 0.6 * fino), po * (1.0 - fresta) * 0.7);
			musgo = smoothstep(0.62, 0.9, cima * 0.62 + (nuvem - 0.5) * 1.1 + (fino - 0.5) * 0.8 + (0.5 - tom) * 0.3);
			alb = mix(alb, cor_acento * vec3(0.24, 0.33, 0.15) * (0.25 + 1.25 * fino), musgo * (1.0 - fresta) * 0.9);
		} else {
			alb = mix(alb, vec3(0.8, 0.56, 0.3) * (0.6 + 0.6 * grao), po * (1.0 - fresta) * 0.75);
			alb = mix(alb, cor_acento * vec3(0.34, 0.42, 0.24) * (0.5 + 1.1 * grao), musgo * (1.0 - fresta) * 0.8);
		}
		emi = cor_luz * smoothstep(0.84, 0.97, veio) * longe * (0.45 + 0.2 * sin(TIME * 0.8 + nuvem * 11.0) + 0.95 * furia + 1.5 * preparo);
		rug = 1.0;
		esp = 0.05;
	} else {
		// sombra: tinta que sobe pelo corpo; só a beira e os veios roxos acendem
		vec3 sobe = vec3(0.0, -TIME * 0.09, 0.0);
		float fumo = tri(v_p * vec3(0.16, 0.1, 0.16) + sobe, nb).b;
		float tinta = smoothstep(0.38, 0.7, fumo);
		alb *= mix(1.0, mix(0.12, 0.4, nitido), tinta);
		float fio = smoothstep(0.83, 0.97, veio) * longe * (1.0 - tinta * 0.7);
		emi = mix(cor_luz, cor_acento, nuvem) * fio * (0.9 + 0.4 * sin(TIME * 1.7 + v_p.y));
		emi += cor_luz * pow(fres, 2.6) * (0.1 + 0.9 * smoothstep(0.35, 0.7, fumo)) * 0.6;
		rug = 1.0;
		esp = 0.05;
	}
	emi *= vivo;
	if (modo == 4 && est.z > 0.01) {
		// a torre do Carapaçu rachada: a luz do elemento vaza
		float t = smoothstep(torre_y, torre_y + 0.1, v_p.y / metros);
		emi += mix(cor_luz, cor_miolo, 0.3) * smoothstep(0.7, 0.9, veio) * t * est.z * (1.8 + 0.6 * sin(TIME * 3.0));
	}

	if (inteira.z > 0.0) {
		// o sino segue de bronze, só com a luz do elemento batendo nele
		vec3 q = v_p / metros;
		float sino = step(length(q.xz - inteira.xy), inteira.z) * step(inteira.w, q.y);
		alb = mix(alb, cor.rgb * mix(vec3(1.0), cor_luz, 0.25) * 1.3, sino);
		emi = mix(emi, cor_luz * pow(fres, 3.0) * 0.4, sino);
		rug = mix(rug, 0.5, sino);
	}

	// olhos e o que já brilhava no modelo: a mesma máscara do inimigo_tripo, na cor do elemento
	float luz = max(cor.r, max(cor.g, cor.b));
	float acesa = pintura_acesa(cor.rgb, olhos);
	vec3 cor_olho = mix(mix(cor_luz, cor_miolo, 0.45 - 0.4 * olho_brando), cor.rgb, 1.0 - longe) * mix(1.0, 0.25 + 0.4 * luz * luz * luz, olho_brando);
	emi += (cor_olho * luz * acesa + cor.rgb * pintura_brasa(cor.rgb, olhos)) * forca_olhos * vivo;
#ifndef MORTE
	// dano e preparo acendem a beira e a própria pintura
	float beirada = pow(fres, 1.6);
	emi += (alb * 1.3 + vec3(0.1) + vec3(1.0, 0.93, 0.85) * beirada * 0.9) * brilho;
	emi += cor_luz * preparo * (0.12 + 0.95 * beirada);
#endif
	emi += cor_contraluz * pow(fres, 2.5) * (0.45 + 0.55 * clamp(n_mundo.y, 0.0, 1.0)) * contraluz;
	alb = max(alb, vec3(0.012));
#ifdef MORTE
	float altura = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	desfazer(altura, tri(v_p * 0.12 + 0.5, nb).b, veio, FRONT_FACING, alb, emi);
	if (!rachar(FRONT_FACING, grao, alb, emi)) {
		discard;
	}
#endif
	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = rug;
	SPECULAR = esp;
	METALLIC = 0.0;
}
