// Aviso de golpe no chão na forma exata do golpe (roda, anel, faixa ou fatia), em metros: um banho escuro, a beira de
// pincel na cor do colosso e, por dentro, o desenho da matéria dele (rachadura, geada, bolha, onda de sino, teia, tinta)
// que se enche no rumo do golpe. Cheio = bateu. Só visual. Uso: vfx_malhas.aviso.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform int forma = 0;               // 0 roda, 1 faixa, 2 fatia (a ordem de golpes_colossos.gd)
uniform vec3 abc = vec3(3.0, 0.0, 0.0);
uniform vec2 meio = vec2(3.0, 3.0);  // meio-tamanho da malha (m)
uniform vec2 onde = vec2(0.0, 0.0);  // centro da malha no espaço do golpe (m)
uniform float dura = 1.0;            // s até a pancada
uniform float corre = 0.0;           // m/s: depois da pancada, o aviso some conforme a frente passa
uniform float varre = 0.0;           // fatia: 1 ou -1 enche de um lado ao outro, 0 enche do centro para fora
uniform int desenho = 0;             // índice da matéria (vfx_malhas.MATERIAS); 9 alvo de agulha, 10 alinhavo em zigue-zague, 11 pó que dança, 12 corrente, 13 chapa rebitada
uniform float beirada = 1.0;         // 0 = sem a beira desenhada (só o que há dentro)
uniform float forca = 1.0;           // 1 = golpe principal; menos = réplica, golpe leve
uniform sampler2D rachado : filter_linear_mipmap, repeat_enable;  // pedra e magma: vfx_cratera (roda, fatia) ou vfx_fenda (faixa)
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_luz : source_color = vec3(1.0, 0.6, 0.3);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cor_borda : source_color = vec3(0.2, 0.12, 0.08);

varying vec2 v_p;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_p = onde + VERTEX.xz * meio;
	VERTEX = vec3(v_p.x, 0.0, v_p.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.08;
	// puxa só a profundidade meio metro para perto da câmera: o capim não esconde o aviso, e quem está em pé nele continua na frente
	vec4 olho = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 tela = PROJECTION_MATRIX * olho;
	vec4 perto = PROJECTION_MATRIX * vec4(olho.xyz * (1.0 - 0.55 / max(length(olho.xyz), 1.0)), 1.0);
	POSITION = vec4(tela.xy, perto.z / perto.w * tela.w, tela.w);
}

float distancia(vec2 p, float r, float ang) {
	if (forma == 0) {
		return max(r - abc.x, abc.y > 0.0 && corre <= 0.0 ? abc.y - r : -1e3);
	}
	if (forma == 1) {
		float w = mix(abc.y, abc.z > 0.0 ? abc.z : abc.y, clamp(p.x / abc.x, 0.0, 1.0));
		vec2 q = vec2(abs(p.x - abc.x * 0.5) - abc.x * 0.5 + 0.35, abs(p.y) - w + 0.35);
		return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - 0.35;
	}
	float lado = abc.y > 3.1 ? -1e3 : (abs(ang) - abc.y) * r;
	return max(max(r - abc.x, abc.z - r), lado);
}

// Desenho por dentro, 0 a 1. `f`: 0 onde o golpe começa, 1 onde termina.
float miolo(vec2 p, float r, float ang, float f, vec4 n) {
	if (desenho == 0 || desenho == 2) {  // rachadura fina, a mesma que a pancada vai abrir
		vec2 uv = clamp(p / (abc.x * 2.1) + 0.5, 0.002, 0.998);
		float fina = 0.42 * clamp(4.0 / abc.x, 0.35, 1.0);
		if (forma == 1) {
			uv = vec2(p.x / (abc.y * 8.0) + semente, clamp(p.y / (max(abc.y, abc.z) * 2.4) + 0.5, 0.01, 0.99));
			fina = 0.42;
		} else if (forma == 2 && abc.y < 0.6) {  // fatia fina: a rachadura corre pelo meio dela
			uv = vec2(r / 9.0 + semente, clamp(ang / (abc.y * 2.4) + 0.5, 0.01, 0.99));
			fina = 0.42;
		}
		vec4 v = texture(rachado, uv);
		float q = 1.0 / max(v.r, 0.004) - 1.0;
		float aa = clamp(fwidth(q), 0.03, 1.2);  // teto: ver fenda.gdshader
		return (1.0 - smoothstep(fina - aa, fina + aa, q)) + 0.22 * v.g;
	}
	if (desenho == 1) {  // geada: agulhas finas que saem do começo do golpe
		float ag = texture(ruidos, vec2(forma == 1 ? p.y * 0.35 : ang * 1.4, r * 0.05 + semente)).r;
		return smoothstep(0.5, 0.85, ag) * 0.7 + 0.8 * smoothstep(0.66, 0.92, texture(ruidos, p * 0.16 + semente).a);
	}
	if (desenho == 3) {  // bolhas
		vec2 c = floor(p * 0.9);
		float s = 0.0;
		for (int i = 0; i < 4; i++) {
			vec2 q = c + vec2(float(i % 2), float(i / 2));
			float a = acaso(q.x * 7.0 + q.y * 31.0 + semente);
			float raio = 0.5 * fract(a * 5.0 + t * (0.5 + a));
			float d = length(p * 0.9 - q - vec2(a - 0.5, fract(a * 13.0) - 0.5) * 0.7);
			s = max(s, (1.0 - smoothstep(0.03, 0.09, abs(d - raio))) * (1.0 - raio * 1.7));
		}
		return s + 0.4 * smoothstep(0.55, 0.8, n.b);
	}
	if (desenho == 4) {  // frisos de sino: dois fios e um ziguezague entre eles, em volta do golpe, tremendo como bronze batido
		float x = (forma == 1 ? p.x : r) / 1.8 + 0.12;
		float v = (fract(x) - 0.5) * 1.8 + 0.018 * sin(t * 37.0 + floor(x) * 2.0);
		float y = forma == 1 ? p.y : ang * (floor(x) + 0.38) * 1.8;
		float volta = forma == 1 ? 0.62 : TAU * (floor(x) + 0.38) * 1.8 / max(3.0, floor(TAU * (floor(x) + 0.38) * 1.8 / 0.62));
		float w = 0.022 + 0.6 * fwidth(r);
		float fios = 1.0 - smoothstep(w * 0.6, w * 1.4, min(abs(abs(v) - 0.33), abs(abs(v) - 0.45)));
		float zig = (abs(fract(y / volta) - 0.5) * 2.0 - 0.5) * 0.4;
		float dentes = (1.0 - smoothstep(w * 0.8, w * 1.8, abs(v - zig) * 0.62)) * step(abs(v), 0.3);
		return max(fios * 0.75, dentes) * 0.62 * smoothstep(0.25, 0.5, n.b + 0.12);
	}
	if (desenho == 5) {  // teia
		float raios = floor(clamp(abc.x * 1.6 + 3.5, 6.0, 14.0));
		float g = abs(fract(ang * raios / TAU + 0.5) - 0.5) * r * TAU / raios;
		float corda = r * (1.0 + 0.045 * cos(ang * raios));
		float h = abs(fract(corda * 0.62) - 0.5) / 0.62;
		return max(1.0 - smoothstep(0.03, 0.08, g), 1.0 - smoothstep(0.03, 0.08, h));
	}
	if (desenho == 6) {  // água: cristas que andam
		return pow(0.5 + 0.5 * sin((forma == 1 ? p.x : r) * 2.2 + n.b * 5.0 - t * 6.0), 5.0);
	}
	if (desenho == 7) {  // raio: ziguezague que pisca
		float z = abs(p.y + 0.5 * (texture(ruidos, vec2(p.x * 0.09, floor(t * 14.0) * 0.17 + semente)).r - 0.5) * 6.0);
		return (1.0 - smoothstep(0.05, 0.16, fract(z * 0.4) * 2.5)) * 0.9;
	}
	if (desenho == 9) {  // alvo de agulha: o furo e os quatro pontos de linha em cruz
		float cruz = (1.0 - smoothstep(0.035, 0.08, min(abs(p.x), abs(p.y)))) * step(0.5, r) * step(r, abc.x * 0.74);
		return max(1.0 - smoothstep(0.045, 0.1, abs(r - 0.3)), cruz);
	}
	if (desenho == 10) {  // alinhavo: linha tracejada que passa pelos quatro furos da costura (golpes_colossos.gd)
		float x = (p.x - 1.0) / 1.2;
		float alvo = 1.5 - 3.0 * abs(mod(x, 2.0) - 1.0);
		return (1.0 - smoothstep(0.05, 0.11, abs(p.y - alvo) / 2.69)) * step(fract(x * 4.0 + 0.2), 0.62) * step(0.0, x) * step(x, 3.0);
	}
	if (desenho == 11) {  // o pó já dança: figura de sino que muda três vezes, cada vez mais aguda
		float chapa = forma == 1 ? max(abc.y, abc.z) * 1.3 : abc.x;
		float vez = min(t / dura * 3.0, 2.99);
		vec3 c = toque((p + (n.rg - 0.5) * 0.14 + 0.012 * sin(t * vec2(150.0, 131.0))) / chapa, floor(vez) + (abc.x > 8.0 && forma == 0 ? 4.0 : 0.0));
		float fina = 0.03 + 0.007 * min(chapa, 10.0);
		float x = abs(c.x) / max(length(c.yz), 0.5) * chapa;
		return (1.0 - smoothstep(fina, fina + 0.05 + fwidth(r), x)) * smoothstep(0.0, 0.25, fract(vez)) * (0.45 + 0.55 * smoothstep(0.25, 0.5, n.b + 0.1));
	}
	if (desenho == 12) {  // elos de corrente deitados na volta
		float x = r / 2.1 + 0.15;
		float faixa_r = (floor(x) + 0.35) * 2.1;
		vec2 e = vec2(fract(ang * faixa_r / 0.62) - 0.5, (fract(x) - 0.5) * 2.1);
		float deitado = step(0.5, fract(floor(ang * faixa_r / 0.62) * 0.5));
		float elo = abs(length(vec2(e.x * 0.62 / 0.42, e.y / 0.24)) - 1.0) * 0.26;
		float barra = max(abs(e.y) - 0.05, abs(e.x * 0.62) - 0.26);
		return 1.0 - smoothstep(0.03, 0.085, mix(max(barra, 0.0), elo, deitado));
	}
	if (desenho == 13) {  // chapa rebitada: emendas em fiada e um rebite de cada lado delas
		vec2 c = p / 1.7 + vec2(0.0, 0.5);
		c.x += 0.5 * floor(mod(c.y, 2.0));
		vec2 e = (0.5 - abs(fract(c) - 0.5)) * 1.7;
		float emenda = 1.0 - smoothstep(0.02, 0.06, min(e.x, e.y));
		float rebite = 1.0 - smoothstep(0.055, 0.1, length(vec2(min(e.x, e.y) - 0.23, (fract(max(e.x, e.y) / 0.5) - 0.5) * 0.5)));
		return max(emenda * 0.8, rebite) * smoothstep(0.2, 0.45, n.b + 0.12);
	}
	// sombra: tinta pingada na água, anéis finos e tortos que se fecham devagar para o começo do golpe
	vec2 q = p + (texture(ruidos, p * 0.04 + semente).bg - 0.5) * vec2(5.5, 1.6);
	float anel = length(forma == 1 ? q * vec2(0.4, 1.0) : q) * 1.1 + t * 0.8;
	float grossa = 0.03 + 0.06 * smoothstep(0.35, 0.65, n.g);
	// distância até a linha em metros, medida na tela: a espessura não muda onde os anéis se esticam
	float metro = 0.5 * (length(dFdx(p)) + length(dFdy(p)));
	float perto = abs(fract(anel) - 0.5) * metro / max(length(vec2(dFdx(anel), dFdy(anel))), 0.4 * metro);
	return (1.0 - smoothstep(grossa, grossa + 0.03 + metro, perto)) * smoothstep(0.3, 0.5, n.b + 0.08);
}

void fragment() {
	vec2 p = v_p;
	float r = length(p);
	float ang = r > 0.001 ? atan(p.y, p.x) : 0.0;
	vec4 n = texture(ruidos, p * 0.13 + semente);
	float d = distancia(p, r, ang) + (n.b - 0.5) * 0.16;
	float tam = max(0.4, forma == 1 ? abc.x * 0.5 : abc.x);
	// nasce abrindo do começo para fora
	float nasce = sai(t / 0.16);
	d += (1.0 - nasce) * tam * 0.3;
	float dentro = 1.0 - smoothstep(-0.03, 0.05, d);
	float f = forma == 1 ? p.x / abc.x : forma == 0 ? r / abc.x : (varre != 0.0 ? 0.5 + 0.5 * ang * varre / abc.y : (r - abc.z) / max(0.1, abc.x - abc.z));
	float k = clamp(t / dura, 0.0, 1.0);
	float cheio = 1.0 - smoothstep(-0.015, 0.03, f + (n.g - 0.5) * 0.07 - k * 1.06);
	float frente = 1.0 - smoothstep(0.0, 0.045, abs(f + (n.g - 0.5) * 0.07 - k * 1.06));
	// beira de pincel: mais grossa e mais fina ao longo da volta, com falhas
	float larg = clamp(tam * 0.026, 0.085, 0.17) * (0.55 + 0.9 * n.g);
	float beira = 1.0 - smoothstep(larg * 0.45, larg, abs(d + larg * 0.55));
	beira *= (0.55 + 0.45 * smoothstep(0.3, 0.5, n.r)) * beirada;
	float halo = (1.0 - smoothstep(0.0, 0.5, d)) * (1.0 - dentro);
	float des = clamp(miolo(p, r, ang, f, n), 0.0, 1.0);
	float aperto = smoothstep(dura - 0.16, dura, t);          // o último instante acende tudo
	float pulsa = 0.9 + 0.1 * sin(t * 9.0);
	// camadas: escuro embaixo, desenho aceso na parte cheia, beira e frente por cima
	float escuro = (dentro * (0.26 + 0.18 * cheio) + halo * 0.3) * (0.75 + 0.25 * forca);
	vec3 luz = cor_luz * dentro * (cheio * (0.02 + 0.55 * des) + 0.08 * des) * (0.75 + 0.45 * aperto);
	luz += mix(cor_luz, cor_miolo, 0.2 + 0.45 * aperto) * beira * (0.85 + 0.55 * aperto) * pulsa;
	luz += cor_miolo * frente * dentro * 0.24 * (1.0 - step(1.0, k));
	float alfa_luz = clamp(beira * 0.9 + dentro * cheio * des * 0.5, 0.0, 1.0);
	float some;
	if (corre > 0.0) {
		float longe = forma == 1 ? p.x : forma == 0 ? r - abc.y : r - abc.z;
		some = 1.0 - smoothstep(-0.6, 0.4, corre * (t - dura) - longe) * step(dura, t);
		some *= 1.0 - smoothstep(0.0, 0.5, t - dura - tam * 2.0 / corre);
	} else {
		some = 1.0 - smoothstep(dura, dura + 0.12, t);
	}
	float alfa = clamp(escuro + alfa_luz * 0.75, 0.0, 0.94) * nasce * some;
	ALBEDO = (cor_borda * 0.22 * escuro + luz * brilho * (0.6 + 0.4 * forca)) * nasce * some;
	ALPHA = alfa;
}
