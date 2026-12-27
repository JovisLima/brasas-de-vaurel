// Ponte do colosso (ponte_magica.gd): lajes enormes que sobem do mar uma a uma, com as frestas e as letras de sino acesas na
// cor dele, e afundam na mesma ordem. Só visual. Opaca de propósito: transparente, ela disputava a ordem de desenho com o mar
// e sumia. A malha é o gomo de tools/malhas_vfx.gd (lá está o que cada canal leva), repetido por um MultiMesh:
// INSTANCE_CUSTOM.x = metros do começo da ponte até o gomo.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/letras.gdshaderinc"

uniform sampler2D pedra : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float comp = 40.0;               // m
uniform vec2 agua = vec2(4.0, 36.0);     // de onde até onde há mar embaixo (m do começo): marcos e entulho só ali
uniform float vel_sobe = 7.5;            // m/s com que a subida corre pela ponte
uniform float vel_desce = 7.0;
uniform float leva = 0.75;               // s que cada laje demora para chegar
uniform float fundo = 2.6;               // m que ela sobe
uniform float fim = -99.0;               // s desde que começou a se desfazer (-99: de pé)
uniform float nivel = -16.0;             // altura do mar
uniform vec4 passos[6];                  // pisadas do colosso: x lado, y metros do começo, z quando (t), w força
uniform float brilho = 1.0;
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cor_a : source_color = vec3(0.17, 0.165, 0.17);  // pedra: lado escuro e lado claro
uniform vec3 cor_b : source_color = vec3(0.56, 0.535, 0.5);
uniform vec3 cor_areia : source_color = vec3(0.86, 0.75, 0.54);
uniform vec3 cor_espuma : source_color = vec3(0.86, 0.85, 0.78);

varying vec3 v_p;             // o ponto na ponte parada: x para o lado, y acima do tampo, z metros do começo
varying vec3 v_l;             // o mesmo, a partir do pivô da laje
varying vec3 v_m;             // no mundo
varying vec3 v_n;
varying vec3 v_cor;
varying vec4 v_e;             // quanto está acesa · 1 = acabou de sair da água · face (0 tampo, 0,5 quina, 1 lado) · 0 laje, 0,5 entulho, 1 marco
varying flat vec4 v_sorte;    // da laje: o dela, tom, letra, giro (sorteados aqui: interpolados, o acaso() vira chuvisco)

void vertex() {
	float s = CUSTOM0.w;
	vec3 piv = CUSTOM0.xyz;
	float u = INSTANCE_CUSTOM.x - piv.z;
	float idade = t - u / vel_sobe - s * 0.4;
	float k = clamp(idade / leva, 0.0, 1.0);
	float caiu = fim - u / vel_desce - acaso(s * 31.0) * 0.3;
	float f = max(caiu - 0.3, 0.0);
	float alto = fundo + (UV.y > 0.75 ? 2.8 : 0.0);  // os marcos passam do tampo: vêm de mais fundo
	// passa um palmo do lugar e assenta
	float y = -alto * (1.0 - sai(k) - 0.12 * k * sin(3.14159 * k));
	// treme antes de se soltar
	y += 0.014 * sin(t * 43.0 + s * 40.0) * smoothstep(0.0, 0.2, caiu) - min(0.5 * f + 2.2 * f * f, alto + 1.5);
	for (int i = 0; i < 6; i++) {
		float ha = t - passos[i].z;
		vec2 d = vec2(piv.x, u) - passos[i].xy;
		y -= 0.045 * passos[i].w * step(0.0, ha) * min(ha * 14.0, 1.0) * exp(-ha * 4.0 - dot(d, d) / 7.0);
	}
	float torta = (1.0 - k) * (1.0 - k) * 0.7 * (acaso(s * 17.0) - 0.5) + min(f, 1.0) * 0.6 * (acaso(s * 23.0) - 0.5);
	vec3 eixo = vec3(cos(s * 37.0), 0.0, sin(s * 37.0));
	v_cor = COLOR.rgb;
	v_n = NORMAL;
	v_l = VERTEX - piv;
	v_p = vec3(VERTEX.xy, INSTANCE_CUSTOM.x - VERTEX.z);
	v_sorte = vec4(s, acaso(s * 5.0), acaso(s * 29.0 + INSTANCE_CUSTOM.x), acaso(s * 13.0) - 0.5);
	// acende num estouro quando assenta; apaga piscando, antes de afundar
	float acesa = smoothstep(leva * 0.8, leva * 1.15, idade) * (1.0 + 1.5 * exp(-max(idade - leva, 0.0) * 2.0));
	acesa *= 1.0 - smoothstep(-0.7, 0.15, caiu) * (0.75 + 0.25 * sin(t * 37.0 + s * 20.0));
	acesa *= 1.0 - smoothstep(0.1, 0.3, caiu);
	v_e = vec4(acesa, 1.0 - smoothstep(0.0, 2.4, idade), UV);
	VERTEX = piv + gira(v_l, eixo, torta) + vec3(0.0, y, 0.0);
	NORMAL = gira(NORMAL, eixo, torta);
	bool fora = u < 0.0 || u > comp || (UV.y > 0.25 && (u < agua.x + 1.2 || u > agua.y - 1.2));
	if (fora || idade <= 0.0 || y < -alto - 1.2) {
		VERTEX = vec3(0.0, -90.0, 0.0);
	}
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Distância até o contorno de um sino de pé dentro de uma roda (de -1 a 1).
float ate_sino(vec2 p) {
	float x = abs(p.x);
	float boca = exp(-(p.y + 0.5) * 5.0);
	float larg = 0.28 + 0.2 * boca;
	float r = p.y < 0.24 ? abs(x - larg) / sqrt(1.0 + boca * boca) : abs(length(vec2(x / 0.28, (p.y - 0.24) / 0.26)) - 1.0) * 0.27;
	r = mix(r, 9.0, step(p.y, -0.5));
	r = min(r, ao_risco(p, vec2(-0.5, -0.5), vec2(0.5, -0.5)));
	r = min(r, max(length(p - vec2(0.0, -0.66)) - 0.05, 0.0));
	return min(r, abs(length(p) - 0.97));
}

float claro(vec2 uv) {
	return dot(texture(pedra, uv, 1.2).rgb, vec3(0.35, 0.45, 0.2));
}

void fragment() {
	float s = v_sorte.x;
	float prof = -v_p.y;
	float acima = v_m.y - nivel;
	bool tampo = v_e.z < 0.25;
	bool laje = v_e.w < 0.25;
	vec3 an = abs(v_n);
	// cada laje é um pedaço de pedra: a textura não continua na vizinha
	vec2 lado = an.x > an.z ? v_p.zy : v_p.xy;
	vec2 giro = vec2(cos(s * 6.283), sin(s * 6.283));
	vec2 uv = (an.y > 0.62 ? vec2(dot(v_p.xz, vec2(giro.x, -giro.y)), dot(v_p.xz, giro.yx)) : lado) * 0.16 + s * 7.0;
	float grao = texture(ruidos, uv * 2.3).b;
	float nuvem = texture(ruidos, v_p.xz * 0.055 + prof * 0.04).b;
	vec3 alb = mix(cor_a, cor_b, smoothstep(-0.12, 0.5, claro(uv))) * (0.82 + 0.36 * v_sorte.y) * (0.92 + 0.16 * v_cor.g) * mix(0.84, 1.14, nuvem);
	// quina gasta, mais clara; o lado escurece para baixo
	float beira = tampo ? v_cor.r * 2.0 : 0.0;
	float gasta = tampo ? 1.0 - smoothstep(0.0, 0.17, beira + (grao - 0.5) * 0.16) : (v_e.z < 0.75 ? 0.8 : 0.0);
	alb = mix(alb, cor_b * 1.2, gasta * mix(0.2, 0.65, smoothstep(0.35, 0.65, grao)));
	alb *= mix(1.0, 0.5, smoothstep(0.1, 1.5, prof)) * (v_e.z > 0.75 ? 0.84 + 0.3 * texture(ruidos, vec2(lado.y * 0.32, lado.x * 0.04) + s).g : 1.0);

	// as pisadas acendem em volta e soltam uma onda; no resto do tempo uma luz fraca corre no rumo dele
	float pisa = 0.0;
	for (int i = 0; i < 6; i++) {
		float ha = t - passos[i].z;
		float d = distance(v_p.xz, passos[i].xy);
		pisa += passos[i].w * step(0.0, ha) * (exp(-d * d / 6.0 - ha * 1.7) + 0.6 * exp(-pow((d - 1.0 - ha * 5.5) / 0.6, 2.0) - ha * 3.0));
	}
	float corre = pow(0.5 + 0.5 * sin(6.28318 * (v_p.z / 17.0 - t * 0.4)), 5.0);
	float acesa = v_e.x * brilho;
	vec3 emi = vec3(0.0);

	// o riscado: uma letra (ou um sino) em quase toda laje, e uma moldura que acompanha a beira dela
	float letra = 9.0;
	float moldura = 9.0;
	if (laje && tampo) {
		float a = v_sorte.w * 0.6;
		vec2 q = vec2(v_l.x * cos(a) - v_l.z * sin(a), -v_l.x * sin(a) - v_l.z * cos(a));
		if (v_sorte.z > 0.82) {
			letra = ate_sino(q / 1.1) * 1.1 - 0.07;
		} else if (v_sorte.z > 0.14) {
			letra = ate_letra(q / 1.05, floor(v_sorte.z * 97.0)) * 1.05 - 0.1;
		}
		letra = max(letra, 0.4 - beira);
		moldura = abs(beira - 0.27) - 0.022;
	} else if (v_e.w > 0.75 && an.y < 0.6) {
		letra = ate_letra(vec2(an.x > an.z ? v_l.z : v_l.x, v_l.y - 1.05) / 0.5, floor(v_sorte.z * 97.0)) * 0.5 - 0.05;
	}
	float aa = max(length(fwidth(v_p.xz)) * 0.6, 0.008);
	float inteira = mix(0.25, 1.0, smoothstep(0.2, 0.42, texture(ruidos, v_p.xz * 0.13 + s).b));  // gasto pelo tempo
	float sulco = (1.0 - smoothstep(-aa, aa, letra)) * inteira;
	float fio = (1.0 - smoothstep(-aa, aa, moldura)) * inteira;
	alb = mix(alb, cor_b * 1.15, (1.0 - smoothstep(0.0, 0.05, abs(min(letra, moldura) - 0.045))) * 0.35 * inteira);
	alb = mix(alb, cor_a * 0.35, max(sulco, fio * 0.8));
	float luz = acesa * (0.46 + 0.4 * corre + 1.6 * pisa);
	emi += mix(cor_luz, cor_miolo, clamp(luz * 0.5 - 0.35, 0.0, 0.7)) * sulco * luz;
	emi += cor_luz * fio * acesa * (0.1 + 1.1 * pisa);
	emi += cor_luz * alb * exp(-max(letra, 0.0) * 5.0) * (1.0 - sulco) * luz * inteira * 1.6;

	// frestas: a luz vem do fundo e corre em manchas
	float fluxo = smoothstep(0.32, 0.68, texture(ruidos, vec2(v_p.z * 0.07 - t * 0.035, v_p.x * 0.07)).b);
	float fresta = laje ? v_cor.b * smoothstep(0.02, 0.5, prof) * exp(-max(prof - 0.9, 0.0) * 0.6) : 0.0;
	luz = acesa * mix(0.12, 0.62, fluxo) * (0.85 + 0.3 * corre) + acesa * 1.2 * pisa;
	emi += mix(cor_luz, cor_miolo, clamp(luz * 0.45 - 0.4, 0.0, 0.6)) * fresta * luz * (0.7 + 0.5 * grao);
	if (laje && tampo) {
		emi += cor_luz * alb * exp(-beira * 7.0) * step(abs(v_p.x), 4.3) * luz * 1.1;
	}
	emi += cor_luz * alb * pisa * v_e.x * 0.7;

	// mar: pé molhado com limo, espuma na linha d'água e a água que escorre de quem acabou de subir
	float mare = 1.0 - smoothstep(0.15, 0.7, acima + (grao - 0.5) * 0.45);
	alb = mix(alb, alb * 0.4 + vec3(0.018, 0.032, 0.02), mare);
	float molhada = max(mare, v_e.y);
	alb *= mix(1.0, 0.6, v_e.y);
	float corrida = tampo ? texture(ruidos, v_p.xz * 0.12 + s).b : texture(ruidos, vec2(lado.x * 0.4, lado.y * 0.07 + t * 0.6)).r;
	alb = mix(alb, cor_espuma, (tampo ? smoothstep(0.12, 0.0, abs(corrida - 0.5)) * 0.22 : smoothstep(0.55, 0.75, corrida) * 0.7) * smoothstep(0.3, 0.9, v_e.y));
	float bate = 0.02 + 0.16 * texture(ruidos, vec2(v_m.x + v_m.z, v_m.x - v_m.z) * 0.19 + vec2(t * 0.06, 0.0)).b + 0.04 * sin(t * 1.4 + v_m.x);
	float branco = (1.0 - smoothstep(bate - 0.05, bate + 0.05, acima)) * step(-0.4, acima);
	alb = mix(alb, cor_espuma, branco);
	emi *= 1.0 - branco;
	// na praia a areia junta no pé da laje e entra em manchas pelo tampo que está rente a ela
	float sobre = v_m.y - chao_em(v_m.xz, -999.0);
	float areia = (1.0 - smoothstep(0.0, 0.07, sobre - max(grao - 0.42, 0.0) * 0.45)) * smoothstep(0.5, 0.9, acima);
	alb = mix(alb, cor_areia * (0.8 + 0.3 * grao), areia);
	emi *= 1.0 - areia * 0.9;

	ALBEDO = alb;
	EMISSION = emi;
	ROUGHNESS = mix(0.95, 0.65, molhada * (1.0 - areia));
	SPECULAR = mix(0.1, 0.28, molhada * (1.0 - areia));
}
