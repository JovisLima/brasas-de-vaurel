// Gelo que se espalha no chão em lascas (as células de um Voronoi esticado): cada uma nasce, brilha e derrete na sua hora,
// e a beira é a das lascas inteiras. Corre do começo ao fim de uma faixa (atrás da flecha) ou do meio para a beira de uma
// roda. Só visual (arco_sentinela.gd).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform bool comprida = true;        // true: faixa ao longo de x; false: roda
uniform vec2 meio = vec2(4.0, 0.7);  // meio-tamanho em x e z (m)
uniform float abre = 0.3;            // s até chegar ao fim
uniform float vida = 1.6;            // s até sumir
uniform float semente = 0.0;
uniform float corpo = 0.62;
uniform float brilho = 1.0;
uniform vec3 cor_luz : source_color = vec3(0.48, 0.84, 1.0);
uniform vec3 cor_miolo : source_color = vec3(0.94, 1.0, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.1, 0.28, 0.46);

varying vec2 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.06;
	v_m = VERTEX.xz;
}

vec2 sorteia(vec2 c) {
	return fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3))) + semente * 40.0) * 43758.5453);
}

void fragment() {
	// lascas compridas: no rumo da faixa, ou do centro para fora na roda
	vec2 esc = comprida ? vec2(1.25, 2.9) : vec2(2.1, 2.1);
	vec2 q = v_m * esc + (texture(ruidos, v_m * 0.11 + semente).b - 0.5) * 0.9;
	vec2 c0 = floor(q);
	float d1 = 9.0;
	vec2 perto = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			vec2 o = c + 0.15 + 0.7 * sorteia(c) - q;
			float d = dot(o, o);
			if (d < d1) {
				d1 = d;
				perto = o;
				id = c;
			}
		}
	}
	float beira = 9.0;  // distância até a lasca vizinha
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			vec2 c = c0 + vec2(float(x), float(y));
			vec2 o = c + 0.15 + 0.7 * sorteia(c) - q;
			vec2 v = o - perto;
			if (dot(v, v) > 0.0001) {
				beira = min(beira, dot(0.5 * (perto + o), normalize(v)));
			}
		}
	}
	vec2 sorte = sorteia(id + 7.3);
	vec2 meu = (q + perto) / esc / meio;  // o centro da lasca, de -1 a 1
	float corre = comprida ? meu.x * 0.5 + 0.5 : length(meu) * 0.9;
	float fora = comprida ? abs(meu.y) + 0.35 * smoothstep(0.7, 1.05, abs(meu.x)) : length(meu);
	float existe = step(fora, 0.5 + 0.5 * sorte.x);
	float nasce = t - corre * abre - sorte.y * 0.05;
	float ja = smoothstep(0.0, 0.05, nasce);
	float acaba = vida * (0.5 + 0.38 * (1.0 - fora) + 0.12 * sorte.y);
	float some = smoothstep(acaba - 0.28, acaba, t);
	// a lasca encolhe para o meio quando derrete
	float folga = 0.012 + (1.0 - ja) * 0.3 + some * 0.42;
	float aa = fwidth(beira) + 0.004;
	float cheia = smoothstep(folga, folga + aa * 1.5, beira) * existe * ja * (1.0 - smoothstep(0.85, 1.0, some));
	// cada lasca é uma face: um tom só, com um lado mais claro
	float lado = dot(normalize(sorte - 0.5 + 0.001), perto) * 0.9;
	float tom = clamp(0.25 + 0.6 * sorte.x + lado * 0.5, 0.0, 1.0);
	float fio = 1.0 - smoothstep(folga, folga + 0.05 + aa, beira);
	float risco = smoothstep(0.62, 0.95, texture(ruidos, v_m * vec2(0.12, 0.5) + sorte).r);
	float novo = exp(-max(nasce, 0.0) * 13.0);
	vec3 cor = mix(cor_borda * 1.15, cor_luz * 0.78, tom);
	cor = mix(cor, mix(cor_luz, cor_miolo, 0.55), clamp(fio * 0.7 + risco * 0.3, 0.0, 1.0));
	cor = mix(cor, cor_miolo, novo * 0.6);
	float a = cheia * clamp(corpo + 0.18 * tom + fio * 0.2 + novo * 0.2, 0.0, 0.95);
	ALBEDO = cor * a * brilho;
	ALPHA = a;
}
