// O clima mudando o mapa: neve que assenta, calor que seca e queima, chuva que molha e empoça.
// Os valores vêm de scripts/clima_mapa.gd por variáveis globais ([shader_globals] em project.godot):
//   clima_estado = (neve, calor, molhado, queimado), cada um de 0 a 1
//   clima_agua   = (gelo, seca, chuva caindo agora, fervura), cada um de 0 a 1
//   clima_mapa   = R onde queimou, G leito dos lagos, B quanta neve o lugar aceita
//   clima_area   = (x0, z0, 1/tamanho, ativo)
// Com o tempo normal tudo é zero e cada função sai logo no começo.
global uniform vec4 clima_estado;
global uniform vec4 clima_agua;
global uniform vec4 clima_area;
global uniform sampler2D clima_mapa;
global uniform sampler2D fosco_ruido;

bool clima_ativo(vec3 mundo) {
	// a Fenda e as Arenas ficam bem abaixo do mapa: lá não neva nem chove
	return clima_area.w > 0.5 && mundo.y > -60.0 && dot(clima_estado, vec4(1.0)) > 0.004;
}

// R queimada, G leito de lago, B neve (fora do mapa: nada queimado, neva normal)
vec3 clima_marcas(vec3 mundo) {
	vec2 uv = (mundo.xz - clima_area.xy) * clima_area.z;
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
		return vec3(0.0, 0.0, 1.0);
	}
	return textureLod(clima_mapa, uv, 0.0).rgb;
}

vec2 clima_ruido(vec3 mundo) {
	return vec2(textureLod(fosco_ruido, mundo.xz * 0.05, 0.0).r, texture(fosco_ruido, mundo.xz * 0.31 + vec2(0.37, 0.71)).r);
}

// O mesmo ruído para usar no vertex() (sem mipmap automático).
vec2 clima_ruido_v(vec3 mundo) {
	return vec2(textureLod(fosco_ruido, mundo.xz * 0.05, 0.0).r, textureLod(fosco_ruido, mundo.xz * 0.31 + vec2(0.37, 0.71), 0.0).r);
}

// Neve pintada: sombra azulada nas baixas, branco quente no alto das pinceladas.
vec3 clima_cor_neve(vec2 n) {
	return mix(vec3(0.42, 0.53, 0.66), vec3(0.76, 0.79, 0.8), smoothstep(0.2, 0.62, n.x * 0.55 + n.y * 0.45));
}

// Quanto de neve (0–1) cobre este ponto. Chega em manchas que crescem e se juntam.
float clima_cobre_neve(vec3 mundo, float cima, vec3 cl_marcas, vec2 n) {
	float neve = clima_estado.x * cl_marcas.b;
	if (neve < 0.005) {
		return 0.0;
	}
	float mancha = n.x * 0.6 + n.y * 0.4;
	float chegou = smoothstep(mancha - 0.12, mancha + 0.18, neve * 1.25);
	return chegou * smoothstep(0.22, 0.6, cima + (n.y - 0.5) * 0.5);
}

// Queimado e molhado (o que escurece). Serve também para o passe que só multiplica (fosco_camada).
void clima_escurecer(vec3 mundo, float cima, vec3 cl_marcas, vec2 n, inout vec3 alb, inout float rug) {
	float lum = dot(alb, vec3(0.299, 0.587, 0.114));
	// calor: tudo mais seco e amarelado
	alb = mix(alb, mix(vec3(lum), alb, 0.8) * vec3(1.1, 0.98, 0.78), clima_estado.y * 0.55);
	// e o que é verde vira palha
	float verde = clamp((alb.g - max(alb.r, alb.b)) * 9.0, 0.0, 1.0);
	alb = mix(alb, vec3(1.55, 1.15, 0.55) * lum, verde * clima_estado.y * mix(0.45, 0.8, n.x));
	float q = clima_estado.w * smoothstep(0.22, 0.6, cl_marcas.r + (n.y - 0.5) * 0.45);
	alb = mix(alb, vec3(lum) * vec3(0.2, 0.17, 0.155) + 0.006, q * 0.9);
	float m = clima_estado.z * mix(0.45, 1.0, clamp(cima, 0.0, 1.0));
	alb *= 1.0 - 0.3 * m;
	rug = mix(rug, 0.62, m * 0.6);
}

// Tudo junto para um objeto qualquer.
void clima_superficie(vec3 mundo, vec3 nm, inout vec3 alb, inout float rug) {
	if (!clima_ativo(mundo)) {
		return;
	}
	vec3 cl_marcas = clima_marcas(mundo);
	vec2 n = clima_ruido(mundo);
	clima_escurecer(mundo, nm.y, cl_marcas, n, alb, rug);
#ifndef CLIMA_SEM_NEVE
	float c = clima_cobre_neve(mundo, nm.y, cl_marcas, n);
	alb = mix(alb, clima_cor_neve(n), c * 0.95);
	rug = mix(rug, 0.95, c);
#endif
}

// Anéis dos pingos de chuva: (inclinação xz, claridade do anel).
vec3 clima_pingos(vec2 p, float t) {
	vec3 soma = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		vec2 q = p * (k == 0 ? 1.5 : 2.3) + vec2(float(k) * 5.3, float(k) * 2.1);
		vec2 c = floor(q);
		float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
		float vida = fract(t * (0.9 + h * 0.5) + h * 7.0);
		vec2 cl_meio = vec2(0.3 + 0.4 * fract(h * 13.7), 0.3 + 0.4 * fract(h * 31.3));
		vec2 d = fract(q) - cl_meio;
		float r = length(d);
		float cl_anel = (1.0 - smoothstep(0.0, 0.05, abs(r - vida * 0.3))) * (1.0 - vida);
		soma += vec3(d / max(r, 0.01) * cl_anel, cl_anel);
	}
	return soma;
}

// Poças: quanto de água parada (0–1) há neste ponto do chão. A mesma conta está em clima_mapa.gd (poca_em).
float clima_poca(vec3 mundo, float cima) {
	if (clima_estado.z < 0.02) {
		return 0.0;
	}
	float a = textureLod(fosco_ruido, mundo.xz * 0.043 + vec2(0.17, 0.59), 0.0).r;
	float b = textureLod(fosco_ruido, mundo.xz * 0.0137 + vec2(0.71, 0.23), 0.0).r;
	float cl_fundo = a * 0.7 + b * 0.3;
	float cl_nivel = mix(0.74, 0.585, clima_estado.z);
	return smoothstep(cl_nivel, cl_nivel + 0.035, cl_fundo) * smoothstep(0.93, 0.985, cima);
}

// Chão (terreno, estrada, calçamento): o mesmo da superfície, mais poças, leito rachado e brasas.
// `pisado` (0–1) = trilha e rua, onde a neve fica rala e deixa ver o caminho.
void clima_chao(vec3 mundo, float cima, float pisado, vec3 cl_vista, float t, inout vec3 alb, inout float rug, inout float esp,
		inout vec3 cl_brilho, out vec3 normal_agua, out float cl_agua) {
	normal_agua = vec3(0.0, 1.0, 0.0);
	cl_agua = 0.0;
	if (!clima_ativo(mundo)) {
		return;
	}
	vec3 cl_marcas = clima_marcas(mundo);
	vec2 n = clima_ruido(mundo);
	clima_escurecer(mundo, cima, cl_marcas, n, alb, rug);
	// beira da queimada ainda em brasa enquanto o calor dura
	float cl_borda = cl_marcas.r + (n.y - 0.5) * 0.45;
	float brasa = smoothstep(0.3, 0.36, cl_borda) * (1.0 - smoothstep(0.36, 0.43, cl_borda));
	brasa *= smoothstep(0.48, 0.66, texture(fosco_ruido, mundo.xz * 0.9).r) * (0.6 + 0.4 * sin(t * 2.3 + n.x * 30.0));
	cl_brilho += vec3(1.0, 0.2, 0.03) * brasa * clima_estado.y * clima_estado.w * 0.75;
	// leito do lago seco: lama clara rachada
	float cl_leito = cl_marcas.g * smoothstep(0.35, 0.8, clima_agua.y);
	if (cl_leito > 0.01) {
		vec2 q = mundo.xz * 1.1 + (n - 0.5) * 0.7;
		vec2 c = floor(q);
		float f1 = 9.0;
		float f2 = 9.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = c + vec2(float(i), float(j));
				vec2 o = fract(sin(vec2(dot(g, vec2(127.1, 311.7)), dot(g, vec2(269.5, 183.3)))) * 43758.5453);
				float d = length(g + 0.15 + o * 0.7 - q);
				if (d < f1) { f2 = f1; f1 = d; } else if (d < f2) { f2 = d; }
			}
		}
		float fenda = 1.0 - smoothstep(0.02, 0.1, f2 - f1);
		vec3 cl_lama = mix(vec3(0.2, 0.15, 0.1), vec3(0.31, 0.24, 0.165), n.y) * (1.0 - 0.72 * fenda);
		alb = mix(alb, cl_lama, cl_leito * 0.92);
	}
	// neve, mais rala onde se pisa
	float c = clima_cobre_neve(mundo, cima, cl_marcas, n) * (1.0 - pisado * mix(0.75, 0.35, n.y));
	alb = mix(alb, clima_cor_neve(n), c * 0.96);
	rug = mix(rug, 0.96, c);
	// poças
	cl_agua = clima_poca(mundo, cima) * (1.0 - c);
	if (cl_agua > 0.01) {
		float fres = pow(1.0 - clamp(cl_vista.y, 0.0, 1.0), 2.0);
		float pin = floor(texture(fosco_ruido, mundo.xz * vec2(0.12, 0.4) + t * 0.006).r * 5.0) / 5.0;
		vec3 cl_ceu = vec3(0.27, 0.38, 0.47);
		vec3 cl_cor = mix(alb * 0.42, cl_ceu, clamp(0.3 + fres * 0.45 + (pin - 0.5) * 0.35, 0.0, 0.85));
		if (clima_agua.z > 0.02) {
			vec3 pg = clima_pingos(mundo.xz, t) * clima_agua.z;
			cl_cor += vec3(0.2, 0.22, 0.23) * pg.z;
			normal_agua = normalize(vec3(pg.x * 0.35, 1.0, pg.y * 0.35));
		}
		alb = mix(alb, cl_cor, cl_agua);
		rug = mix(rug, 0.3, cl_agua);
		esp = mix(esp, 0.4, cl_agua);
	}
}
