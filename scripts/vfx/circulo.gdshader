// Círculo riscado no chão: dois aros, um de dentro e o desenho próprio de cada habilidade repetido em volta. Risca-se
// a partir de três pontos, segura e some como giz. Acompanha o relevo. Só visual. UV 0–1 na grade. Uso: vfx_cortes.circulo.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 5.0;    // m
uniform int desenho = 0;     // 0 sino, 1 onda, 2 fio, 3 casco, 4 sol, 5 lua, 6 pauta, 7 sal, 8 alvo, 9 mira
uniform float partes = 8.0;  // repetições em volta
uniform float traco = 0.045; // m, metade da largura do risco
uniform float abre = 0.28;   // s se riscando
uniform float segura = 0.6;  // s inteiro
uniform float some = 0.45;   // s se apagando
uniform float voltas = 0.05; // por segundo
uniform float pulsa = 0.0;   // batidas por segundo: uma onda de luz corre do meio para a beira
uniform float enche = 0.16;  // tinta por dentro do círculo
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.6, 0.2);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.12, 0.03);

varying vec3 v_m;

const float VOLTA = 6.28318;

// Meio lado do quadro, em raios: no círculo pequeno a luz do risco precisa de mais folga, senão sai cortada em linha reta.
float folga() {
	return max(1.1, 1.0 + 0.26 / raio);
}

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.z) * raio * folga();
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.07;
	v_m = m;
}

float segmento(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// Distância (m) ao risco mais perto. p em raios do círculo, q na célula (q.y para fora).
float desenha(vec2 p, vec2 q, float r, float a, float par, float passo) {
	float d = 9.0;
	if (desenho == 0) {
		float y = (q.y - 0.62) / 0.2;
		float w = mix(0.098, 0.05, smoothstep(0.0, 0.4, y)) * sqrt(max(0.0, 1.0 - pow(max(y, 0.0), 4.0)));
		if (y > 0.0 && y < 1.0) {
			d = abs(abs(q.x) - w);
		}
		d = min(d, segmento(q, vec2(-0.105, 0.62), vec2(0.105, 0.62)));
		d = min(d, length(q - vec2(0.0, 0.59)) - 0.012);
		d = min(d, abs(r - 0.5));
	} else if (desenho == 1) {
		// ondas baixas que andam do meio para a beira, como pedra jogada no lago
		for (int i = 0; i < 4; i++) {
			float k = fract((float(i) + t * 0.7) * 0.25);
			float bamba = 0.014 * sin(a * partes + float(i) * 2.1) + 0.02 * sin(a * 3.0 + float(i) * 4.0 + t);
			d = min(d, abs(r - 0.14 - 0.76 * k - bamba) + 0.03 * smoothstep(0.55, 1.0, abs(k * 2.0 - 1.0)));
		}
	} else if (desenho == 2) {
		float corda = cos(3.14159 * 3.0 / partes) * 0.88;
		if (r < 0.9) {
			for (int i = 0; i < int(partes); i++) {
				float n = VOLTA * (float(i) + 0.5) / partes;
				d = min(d, abs(dot(p, vec2(sin(n), cos(n))) - corda));
			}
		}
		d = min(d, abs(length(q - vec2(0.0, 0.88)) - 0.03));
	} else if (desenho == 3) {
		// placa do meio, seis em volta e doze na beira, cada uma com o veio de crescimento por dentro
		float c6 = VOLTA / 6.0;
		float a6 = mod(a + c6 * 0.5, c6) - c6 * 0.5;
		vec2 q6 = vec2(sin(a6), cos(a6)) * r;
		float a12 = mod(a + c6 * 0.25, c6 * 0.5) - c6 * 0.25;
		vec2 q12 = vec2(sin(a12), cos(a12)) * r;
		float hexa = r * cos(c6 * 0.5 - abs(a6)) - 0.26;
		float roda = r - 0.7 - 0.02 * cos(a * 12.0);
		d = min(abs(hexa), abs(roda));
		d = min(d, segmento(q6, vec2(0.0, 0.3), vec2(0.0, 0.7)));
		d = min(d, segmento(q12, vec2(0.0, 0.7), vec2(0.0, 0.93)));
		d = min(d, abs(d - 0.05) + 0.012);
	} else if (desenho == 4) {
		float topo = mix(0.72, 0.88, par);
		float w = sin(3.14159 / partes) * 0.52;
		d = segmento(vec2(abs(q.x), q.y), vec2(w * 0.92, 0.52), vec2(0.0, topo));
		d = min(d, abs(r - 0.5));
		d = min(d, abs(r - 0.44));
	} else if (desenho == 5) {
		float fora = length(q - vec2(0.0, 0.72)) - 0.095;
		float dentro = length(q - vec2(0.05, 0.735)) - 0.08;
		d = abs(max(fora, -dentro));
		d = min(d, abs(r - 0.56));
	} else if (desenho == 6) {
		float x = r + 0.012 * sin(a * 3.0);
		for (int i = 0; i < 5; i++) {
			d = min(d, abs(x - (0.6 + 0.055 * float(i))) + 0.008);
		}
		float alto = 0.6 + 0.055 * floor(acaso(floor(a * partes / VOLTA) + 3.0) * 4.0);
		vec2 n = q - vec2(0.0, alto);
		d = min(d, length(n * vec2(0.8, 1.25)) - 0.026);
		d = min(d, segmento(n, vec2(0.028, 0.0), vec2(0.028, 0.15)));
	} else if (desenho == 8) {
		// pontas cheias viradas para o meio
		float y = q.y - 0.42;
		d = max(abs(q.x) - 0.4 * y, y - 0.4);
	} else if (desenho == 9) {
		// flechas finas apontadas para o meio, uma comprida e uma curta
		float bico = mix(0.36, 0.6, par);
		vec2 m = vec2(abs(q.x), q.y - bico);
		d = segmento(m, vec2(0.0), vec2(0.0, 0.86 - bico));
		d = min(d, segmento(m, vec2(0.0), vec2(0.035, 0.09)));
		d = min(d, segmento(m, vec2(0.0, 0.17), vec2(0.035, 0.09)));
		d = min(d, segmento(m, vec2(0.0, 0.76 - bico), vec2(0.04, 0.82 - bico)));
		d = min(d, segmento(m, vec2(0.0, 0.81 - bico), vec2(0.04, 0.87 - bico)));
		d = min(d, abs(r - 0.28));
	} else {
		float nuvem = em_volta(vec2(a / VOLTA * 9.0, r * 1.3 + semente), r, passo, vec2(9.0, 1.3)).b;
		d = max(0.0, abs(r - 0.93) - 0.05 * nuvem);
	}
	return d;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * folga();
	// círculo pequeno é o de 2,4 m encolhido: com o grão do tamanho do chão, o risco dele viraria um borrão
	float miudo = max(1.0, 2.4 / raio);
	vec2 onde = v_m.xz * miudo;
	// à mão: nenhum risco sai reto nem de régua
	p += (texture(ruidos, onde * 0.16 + semente).rb - 0.5) * 0.11 / (raio * miudo) * vec2(1.0, 1.4);
	float volta0 = atan(p.x, p.y);
	float g = (t * voltas + semente) * VOLTA;
	float a = volta0 + g;
	float r = length(p);
	p = vec2(sin(a), cos(a)) * r;
	float cel = VOLTA / partes;
	float ac = mod(a + cel * 0.5, cel) - cel * 0.5;
	float par = mod(floor((a + cel * 0.5) / cel), 2.0);
	vec2 q = vec2(sin(ac), cos(ac)) * r;
	float passo = fwidth(r);
	float d = desenha(p, q, r, mod(a, VOLTA), par, passo);
	if (desenho != 7) {
		d = min(d, abs(r - 0.985) - 0.004);
		d = desenho == 8 ? d : min(d, abs(r - 0.93) + 0.004);
	}
	d = max(d, 0.0) * raio;
	float px = passo * raio;
	float larg = max(traco, px * 0.75);
	// giz: o risco falha onde o grão do chão é fundo
	float grao = texture(ruidos, onde * 0.8).b;
	float fino = em_volta(vec2(a / VOLTA * 4.0, r * 1.5), r, passo, vec2(4.0, 1.5)).r;
	float giz = smoothstep(0.16, 0.5, grao) * (0.75 + 0.35 * fino);
	larg *= 0.55 + 0.95 * grao;
	float linha = 1.0 - smoothstep(larg, larg + max(px, 0.03), d);
	float miolo = (1.0 - smoothstep(larg * 0.1, larg * 0.8, d)) * smoothstep(0.42, 0.62, grao);
	// risca-se a partir de três pontos, para os dois lados, com as pontas acesas
	float braco = abs(fract(volta0 / VOLTA * 3.0 + semente) * 2.0 - 1.0);
	float feito = t / max(abre, 0.001) * 1.12;
	float tem = smoothstep(feito, feito - 0.1, braco);
	float ponta = tem * smoothstep(0.22, 0.0, feito - braco) * step(feito, 1.12);
	float morre = clamp((t - abre - segura) / some, 0.0, 1.0);
	float corte = morre * 1.35 - 0.2;
	// some em manchas: só com o grão miúdo, a repetição da textura aparece em fileiras
	float mancha = texture(ruidos, onde * 0.13 + semente).b;
	float fica = smoothstep(corte - 0.12, corte + 0.1, grao * 0.4 + fino * 0.15 + mancha * 0.45);
	float vivo = fica * tem;
	// a tinta vem do meio para a beira, macia; só o risco corre em volta
	float cheio = fica * smoothstep(0.0, 0.45, sai(t / max(abre * 1.3, 0.001)) * 1.5 - r);
	float onda = 0.0;
	if (pulsa > 0.0) {
		float f = fract(t * pulsa);
		onda = exp(-pow((r - f * 1.05) / 0.07, 2.0)) * (1.0 - f * 0.6);
	}
	float dentro = smoothstep(1.02, 0.96, r);
	float luz = linha * giz * vivo;
	// luz e tinta de fora morrem antes da beira do quadro
	float beira = 1.0 - smoothstep(1.0, folga() - 0.035, r);
	float halo = exp(-d / (larg * 3.2)) * 0.5 * vivo * beira;
	float escuro = (1.0 - smoothstep(larg, larg * 4.0 + 0.08, d)) * 0.5 * vivo * beira;
	float tinta = enche * dentro * cheio * (0.35 + 0.65 * smoothstep(0.35, 1.0, r)) * (0.7 + 0.6 * grao) + onda * dentro * cheio * 0.45;
	if (desenho == 1) {
		// rede de luz no fundo da água
		vec2 f = v_m.xz * 0.23;
		float rede = abs(texture(ruidos, f + t * 0.03).b - texture(ruidos, f * 1.3 - t * 0.025 + 0.4).b);
		tinta = enche * dentro * cheio * (0.75 + 1.9 * smoothstep(0.09, 0.0, rede)) + onda * dentro * cheio * 0.3;
	}
	vec3 cor = mix(cor_luz, cor_miolo, clamp(miolo * (0.45 + 0.4 * onda) + ponta, 0.0, 1.0));
	if (desenho == 7) {
		// sal grosso: monte de grãos com sombra entre eles, não uma faixa branca
		float gr = texture(ruidos, v_m.xz * 1.9).b * 0.55 + texture(ruidos, v_m.xz * 4.3 + 0.3).b * 0.45;
		cor = mix(cor_luz * 0.5, cor_miolo * 0.9, clamp(smoothstep(0.32, 0.66, gr) + ponta, 0.0, 1.0));
	}
	float cobre = clamp(luz * 0.92, 0.0, 1.0);
	float pinta = clamp(tinta + halo * 0.55, 0.0, 0.85);
	float resto = 1.0 - cobre;
	ALBEDO = cor * (cobre + luz * brilho * ((desenho == 7 ? 0.05 : 0.55) * miolo + 0.9 * onda + 1.6 * ponta)) + resto * (cor_luz * pinta + cor_borda * 0.3 * escuro * (1.0 - pinta));
	ALPHA = clamp(cobre + resto * (pinta + escuro * (1.0 - pinta)), 0.0, 1.0);
}
