// Pincelada de tinta no ar: sai de um ponto a outro numa curva, firme no começo e seca no fim, com um fio claro no meio que
// estala na pancada; depois se desfaz em cerdas e sobe. Fita virada para a câmera. Só visual. Uso: vfx_tinta.pinceladas.
// A instância traz A (origem), o ponto de controle − A (coluna x), o fim − A (coluna y) e (meia largura em m, torção em rad,
// quanto é fio claro: 0 tinta, 1 só o fio) na coluna z. INSTANCE_CUSTOM: atraso (s), sorteio, × dura, × vida.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 0.12;     // s que o pincel leva de ponta a ponta
uniform float espera = 0.15;   // s inteira
uniform float vida = 0.5;      // s até sumir
uniform float estala = 0.0;    // s em que o fio do meio acende
uniform float fio = 1.0;       // quanto ele acende
uniform float sobe = 0.9;      // m que a tinta sobe enquanto se desfaz
uniform float seca = 1.0;      // 0 = pincel cheio até o fim, 1 = seca na ponta
uniform float corpo = 0.95;
uniform float brilho = 1.0;
uniform vec3 cor_borda : source_color = vec3(0.02, 0.016, 0.035);
uniform vec3 cor_media : source_color = vec3(0.13, 0.1, 0.22);
uniform vec3 cor_luz : source_color = vec3(0.55, 0.42, 0.95);
uniform vec3 cor_miolo : source_color = vec3(0.93, 0.9, 1.0);

varying vec2 v_uv;      // 0 a 1 ao longo, −1 a 1 de lado
varying float v_m;      // metros ao longo
varying float v_sem;
varying float v_passou; // s desde que o pincel passou por aqui
varying float v_solto;  // 0 inteira, 1 desfeita
varying float v_claro;
varying float v_cima;   // que lado da fita está para cima: é nele que a luz fria pega

vec3 na_curva(vec3 b, vec3 c, float u) {
	return 2.0 * u * (1.0 - u) * b + u * u * c;
}

void vertex() {
	float u = VERTEX.x;
	float v = VERTEX.y;
	vec3 a = MODEL_MATRIX[3].xyz;
	vec3 b = MODEL_MATRIX[0].xyz;
	vec3 c = MODEL_MATRIX[1].xyz;
	vec3 feitio = MODEL_MATRIX[2].xyz;
	float ti = t - INSTANCE_CUSTOM.x;
	float corre = max(0.001, dura * INSTANCE_CUSTOM.z);
	v_sem = INSTANCE_CUSTOM.y;
	v_passou = ti - u * corre;
	v_solto = clamp((ti - corre - espera - 0.1 * u) / (vida * INSTANCE_CUSTOM.w), 0.0, 1.0);
	float l = length(c - b) + length(b);
	v_m = u * l;
	v_claro = feitio.z;
	vec3 p = a + na_curva(b, c, u);
	vec3 tg = 2.0 * (1.0 - 2.0 * u) * b + 2.0 * u * c;
	tg = normalize(tg + vec3(0.0, 1e-4, 0.0));
	// quem se desfaz ondula e sobe, a ponta seca primeiro
	float leve = v_solto * v_solto;
	p += vec3(sin(v_m * 0.9 + v_sem * 17.0 + t * 1.6), 0.0, cos(v_m * 0.7 + v_sem * 11.0 + t * 1.3)) * 0.35 * leve;
	// cada trecho sobe no seu passo, sem degrau entre um e outro (com `sobe` grande a fita rasgava em blocos)
	float trecho = u * 6.0;
	float passo = mix(acaso(v_sem + floor(trecho)), acaso(v_sem + floor(trecho) + 1.0), smoothstep(0.0, 1.0, fract(trecho)));
	p.y += sobe * leve * (0.5 + 0.9 * passo);
	vec3 olho = normalize(CAMERA_POSITION_WORLD - p);
	vec3 lado = normalize(cross(tg, olho) + vec3(1e-4, 0.0, 0.0));
	lado = gira(lado, tg, feitio.y * (u - 0.4));
	v_cima = clamp(lado.y * 1.6, -1.0, 1.0);
	// gorda depois do começo, fina nas pontas; a cabeça do pincel é redonda
	float forma = pow(max(0.0, sin(PI * (0.04 + 0.94 * pow(u, 0.78)))), 0.6);
	float cabeca = sqrt(clamp(v_passou / (corre * 0.12 + 0.004), 0.0, 1.0));
	float w = feitio.x * forma * cabeca * step(0.0, v_passou);
	w = max(w, step(0.0001, w) * distance(CAMERA_POSITION_WORLD, p) * 1.2 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
	v_uv = vec2(u, v);
	VERTEX = (VIEW_MATRIX * vec4(p + lado * v * w, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float u = v_uv.x;
	float v = v_uv.y;
	float cerda = texture(ruidos, vec2(v * 0.19 + v_sem * 7.1, v_m * 0.022 + v_sem * 3.7)).r;
	float feixe = texture(ruidos, vec2(v * 0.09 + v_sem * 2.3, v_m * 0.013 + v_sem)).g;
	float nuvem = texture(ruidos, vec2(v_m * 0.045 + v_sem, v * 0.21 + v_sem * 5.0)).b;
	float enxuto = seca * smoothstep(0.3, 1.0, u);
	float dentro_ = 1.0 - abs(v);
	float cheio = dentro_ * 1.25 + (cerda - 0.5) * mix(0.35, 1.25, enxuto) + (feixe - 0.5) * mix(0.3, 0.7, enxuto);
	float corta = mix(0.1, 0.42, enxuto) + v_solto * (1.25 + 0.4 * nuvem);
	float mole = fwidth(cheio) + 0.03;
	float a = smoothstep(corta, corta + mole, cheio);
	// a tinta é preta; o que a desenha é a luz fria raspando no lado de cima, falhada, mais larga onde o pincel apertou
	float cimo = smoothstep(-0.15, 0.75, v * v_cima);
	float beira = a * exp(-max(0.0, cheio - corta - mole) * 7.0) * cimo * smoothstep(0.32, 0.62, nuvem * 0.6 + feixe * 0.45);
	// o fio do meio: torto, falhado, aceso de uma vez na pancada
	float estalo = step(estala, t) * exp(-max(0.0, t - estala) * 7.0);
	float meio = v + (feixe - 0.5) * 0.7 + sin(v_m * 1.1 + v_sem * 20.0) * 0.08;
	float grosso = mix(0.04, 0.1, estalo) * (0.45 + 0.9 * nuvem);
	float racha = (1.0 - smoothstep(grosso * 0.45, grosso, abs(meio))) * smoothstep(0.3, 0.5, nuvem + 0.35 * estalo) * smoothstep(0.02, 0.12, u) * (1.0 - smoothstep(0.86, 0.98, u));
	float fresca = exp(-max(0.0, v_passou) * 16.0);
	float acende = fio * (0.18 + 0.95 * estalo + 0.5 * fresca) * (1.0 - v_solto);
	vec3 cor = mix(cor_borda, cor_media, smoothstep(0.42, 0.85, feixe * 0.55 + cerda * 0.45) * 0.75);
	float cobre = a * corpo;
	// só o eixo do fio chega ao branco
	vec3 luz = mix(cor_luz, cor_miolo, clamp(estalo * 0.95 + 0.2 * fresca, 0.0, 1.0) * (1.0 - smoothstep(0.1, 0.75, abs(meio) / grosso)));
	ALBEDO = cor * cobre * (1.0 - racha * min(1.0, acende)) + luz * racha * a * acende * 1.25 * brilho + cor_luz * beira * (0.42 + 0.4 * estalo + 0.3 * fresca) * fio * brilho * (1.0 - 0.6 * v_solto);
	ALPHA = cobre;
	if (v_claro > 0.0) {
		// só o fio: risco fino e frio, sem corpo
		float so = smoothstep(0.0, 0.7, dentro_) * (1.0 - v_solto) * smoothstep(0.25, 0.5, nuvem + 0.3 * fresca);
		ALBEDO = mix(ALBEDO, mix(cor_luz, cor_miolo, 0.12 + 0.6 * fresca) * so * brilho * 0.85, v_claro);
		ALPHA = mix(ALPHA, so * 0.35, v_claro);
	}
}
