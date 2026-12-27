// Aviso no chão dos ataques elementais: mostra exatamente onde vai bater e enche até a hora do golpe. Só visual.
// Beira nítida (escura por fora, acesa por dentro) e, no miolo, o desenho do elemento acordando.
// Uso: vfx_elementos.aviso_roda / aviso_faixa.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec2 meio = vec2(3.0);       // meio-tamanho da malha (m)
uniform int forma = 0;               // 0 roda · 1 faixa ao longo de +x
uniform vec2 medida = vec2(0.0, 3.0);// roda: raio de dentro e de fora · faixa: comprimento e meia largura
uniform float arco = 7.0;            // roda: só ± este ângulo (rad) em volta de +x
uniform float curva = 0.0;           // faixa: barriga para o lado (m)
uniform vec4 vaos = vec4(99.0);      // roda: rumos livres (rad); 99 = não tem
uniform float meia_vao = 0.4;        // meia abertura do vão (rad)
uniform float tempo = 1.0;           // s até o golpe
uniform float some = 0.14;           // s para apagar depois dele
uniform int elemento = 0;            // 0 fogo · 1 gelo · 2 água · 3 raio · 4 terra · 5 sombra · 6 lugar seguro
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);
uniform vec3 cor_aviso : source_color = vec3(1.0, 0.36, 0.1);

varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.085;
	v_m = m;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * meio;
	float dentro;   // m até a beira (positivo = dentro)
	float k;        // 0..1 no sentido em que enche
	vec2 q = p;     // coordenada do desenho
	if (forma == 0) {
		float r = length(p);
		dentro = medida.y - r;
		if (medida.x > 0.01) {
			dentro = min(dentro, r - medida.x);
		}
		if (arco < 3.2) {
			dentro = min(dentro, (arco - abs(atan(p.y, p.x))) * r);
		}
		for (int i = 0; i < 4; i++) {
			if (vaos[i] < 50.0) {
				float q2 = abs(mod(atan(p.y, p.x) - vaos[i] + 3.14159, 6.28318) - 3.14159);
				dentro = min(dentro, (q2 - meia_vao) * r);
			}
		}
		k = (r - medida.x) / max(medida.y - medida.x, 0.01);
	} else {
		float x = p.x + medida.x * 0.5;
		float u = clamp(x / medida.x, 0.0, 1.0);
		float y = p.y - curva * 4.0 * u * (1.0 - u);
		// cantos redondos
		float canto = medida.y * 0.8;
		vec2 e = abs(vec2(x - medida.x * 0.5, y)) - vec2(medida.x * 0.5, medida.y) + canto;
		dentro = canto - length(max(e, vec2(0.0))) - min(max(e.x, e.y), 0.0);
		k = u;
		q = vec2(x, y);
	}
	float px = max(fwidth(dentro), 0.012);
	float corpo = smoothstep(0.0, px * 1.5, dentro);
	float prog = clamp(t / tempo, 0.0, 1.0);
	float cheio = smoothstep(-0.03, 0.03, prog * 1.04 - k);
	float frente = exp(-abs(prog * 1.02 - k) * 16.0) * step(0.01, prog);
	float fim = smoothstep(tempo - 0.16, tempo, t) * (1.0 - smoothstep(tempo + 0.05, tempo + 0.2, t));
	float vida = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(tempo, tempo + some, t));
	// beira: um traço de ~12 cm, com respingo de cada elemento
	float grao = texture(ruidos, v_m.xz * 0.35).b;
	float traco = 1.0 - smoothstep(0.1, 0.1 + max(px * 1.5, 0.05), abs(dentro - 0.1));
	float dobra = (1.0 - smoothstep(0.02, 0.05 + px, abs(dentro - 0.36))) * 0.55;
	float fora = (1.0 - smoothstep(0.0, 0.22, -dentro)) * (1.0 - corpo);
	// desenho do elemento
	float veio = texture(ruidos, v_m.xz * 0.13 + semente).a;
	float nuvem = texture(ruidos, v_m.xz * 0.09 - vec2(0.0, t * 0.03)).b;
	float des = 0.0;
	float base = 0.34;
	if (elemento == 0) {
		des = smoothstep(0.72, 0.95, veio + 0.1 * sin(t * 9.0 + nuvem * 12.0));
	} else if (elemento == 1) {
		float v2 = texture(ruidos, v_m.zx * 0.21 + semente * 3.0).a;
		des = max(smoothstep(0.78, 0.96, v2), smoothstep(0.8, 0.98, veio) * 0.7) + 0.16 * smoothstep(0.55, 0.8, grao);
		base = 0.24;
	} else if (elemento == 2) {
		float r = forma == 0 ? length(p) : q.x;
		float onda = sin(r * 3.4 + t * 6.0 + nuvem * 2.4);
		des = smoothstep(0.55, 1.0, onda) * 0.42 * (0.4 + nuvem);
		base = 0.36;
	} else if (elemento == 3) {
		float passo_t = floor(t * 17.0);
		float v3 = texture(ruidos, v_m.xz * 0.17 + vec2(passo_t * 0.37, passo_t * 0.21)).a;
		des = smoothstep(0.86, 0.98, v3) * (0.5 + 0.5 * step(0.35, acaso(passo_t + semente)));
		base = 0.4;
	} else if (elemento == 4) {
		des = smoothstep(0.8, 0.93, veio) * 0.9;
		base = 0.3;
	} else if (elemento == 5) {
		float a = atan(q.y, q.x);
		float r = length(q);
		float giro = texture(ruidos, vec2(a / 6.28318 * 3.0 + r * 0.12 - t * 0.12, r * 0.08 + t * 0.05)).g;
		des = smoothstep(0.55, 0.8, giro) * 0.55;
		base = 0.55;
	}
	float aceso = des * (0.25 + 0.95 * cheio) + frente * 0.5;
	vec3 cor;
	float alfa;
	if (elemento == 6) {
		// lugar seguro: claro e limpo, sem encher
		float pulsa = 0.85 + 0.15 * sin(t * 5.0);
		float luz = traco * 1.25 + dobra + (0.16 + 0.12 * exp(-max(dentro, 0.0) * 0.9)) * corpo;
		cor = mix(cor_luz, cor_miolo, traco * 0.6) * luz * pulsa;
		alfa = max(traco * 0.6, fora * 0.45);
	} else {
		float escuro = corpo * base * (0.55 + 0.45 * cheio);
		vec3 fundo = cor_borda * 0.4 * escuro;
		vec3 luz = mix(cor_luz, cor_miolo, fim * 0.7 + frente * 0.25) * aceso * corpo * (0.55 + 0.8 * fim);
		luz += cor_aviso * 0.13 * cheio * corpo;
		vec3 beira = mix(cor_aviso, cor_miolo, fim * 0.6) * (traco * (0.95 + 0.35 * fim) + dobra * 0.6 * cheio);
		cor = fundo + luz + beira;
		alfa = max(max(escuro, traco * 0.75), max(fora * 0.5, aceso * corpo * 0.3));
	}
	ALBEDO = cor * vida;
	ALPHA = clamp(alfa * vida, 0.0, 1.0);
}
