// Fio torcido de cinza e brasa: dispara de um ponto a outro, vibra como corda beliscada e, no fim, queima e cai. Fita
// virada para a câmera. Só visual. Uso: vfx_fios.fios (vários fios retos) e vfx_fios.corda (um fio que se dobra).
// Fios retos: a instância traz A (origem), B − A (coluna x) e a barriga do fio (coluna y), em metros do mundo;
// INSTANCE_CUSTOM: atraso (s), hora de queimar (s), largura (×), sorteio. Corda: a curva passa pelos `nos`.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

const int NOS = 28;

uniform bool corda = false;
uniform vec3 nos[NOS];
uniform float comprido = 10.0;   // corda: metros da mão à ponta
uniform float larg = 0.16;       // meia largura da fita (m), com a beira escura
uniform float ponta = 1.0;       // corda: quanto a ponta afina (1 = some, 0 = igual)
uniform float tiro = 0.12;       // s para a ponta do fio chegar em B
uniform float frouxo = 1.0;      // quanto ele serpenteia no voo
uniform float vibra = 0.3;       // m
uniform float queima = 0.4;      // s da frente de brasa
uniform bool da_ponta = true;    // queima de B para A; falso = de A para B
uniform float corda_queima = 1e5;  // corda: hora de queimar (s)
uniform float aceso = 1.0;       // 0 = fio de cinza, 1 = em brasa
uniform float pulso = 7.0;       // m/s das ondas de calor que correm no fio
uniform float brilho = 1.0;
uniform float esvai = 0.0;       // 1 = some aos poucos perto de B (fio que vai para o céu e não prende em nada)
uniform vec3 cor_fio : source_color = vec3(0.5, 0.47, 0.44);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying vec2 v_uv;       // metros ao longo, −1 a 1 de lado
varying float v_u;       // 0 em A, 1 em B
varying float v_queima;  // 0 inteiro, 1 queimado
varying float v_sem;
varying float v_larg;    // meia largura já com o mínimo de pontos na tela (m)
varying float v_l;       // comprimento à mostra (m)
varying float v_voa;     // 1 enquanto a ponta ainda não chegou em B

vec3 na_corda(float u) {
	float x = clamp(u, 0.0, 1.0) * float(NOS - 1);
	int i = min(int(x), NOS - 2);
	float k = x - float(i);
	vec3 a = nos[max(i - 1, 0)];
	vec3 b = nos[i];
	vec3 c = nos[i + 1];
	vec3 d = nos[min(i + 2, NOS - 1)];
	return b + 0.5 * k * (c - a + k * (2.0 * a - 5.0 * b + 4.0 * c - d + k * (3.0 * (b - c) + d - a)));
}

vec3 no_fio(vec3 a, vec3 d, vec3 barriga, float u, float ti, float sem) {
	float q = 4.0 * u * (1.0 - u);
	float passou = max(0.0, ti - tiro);
	float l = length(d);
	vec3 lado = normalize(cross(d, vec3(0.013, 1.0, 0.007)));
	vec3 p = a + d * u + barriga * q;
	// no voo ele serpenteia; quando estica, vibra e para
	float voa = (1.0 - smoothstep(0.6, 1.0, ti / tiro)) * frouxo * min(1.1, l * 0.07);
	p += (lado * sin(u * l * 1.1 + sem * 6.3 - ti * 24.0) + vec3(0.0, 0.7, 0.0) * cos(u * l * 0.8 + sem * 3.0 - ti * 19.0)) * voa * smoothstep(0.0, 0.25, u);
	float treme = vibra * exp(-passou * 5.5) * step(0.0001, passou);
	float gomos = 1.0 + floor(sem * 2.99);
	p += (lado * cos(sem * 9.0) + vec3(0.0, sin(sem * 9.0), 0.0)) * treme * sin(u * PI * gomos) * cos(passou * 46.0 + sem * 6.3);
	return p;
}

void vertex() {
	float u = VERTEX.x;
	float v = VERTEX.y;
	vec3 p;
	vec3 tg;
	float l;
	float w = larg;
	if (corda) {
		p = na_corda(u);
		tg = na_corda(u + 0.012) - na_corda(u - 0.012);
		l = comprido;
		v_l = l;
		v_voa = 0.0;
		v_queima = clamp((t - corda_queima) / queima, 0.0, 1.0);
		v_sem = 0.37;
		w *= 1.0 - ponta * u * u * 0.85;
	} else {
		vec3 a = MODEL_MATRIX[3].xyz;
		vec3 d = MODEL_MATRIX[0].xyz;
		vec3 barriga = MODEL_MATRIX[1].xyz;
		float ti = t - INSTANCE_CUSTOM.x;
		float sem = INSTANCE_CUSTOM.w;
		float vai = clamp(ti / tiro, 0.0, 1.0);
		v_queima = clamp((t - INSTANCE_CUSTOM.y) / queima, 0.0, 1.0);
		l = length(d);
		v_l = l * vai;
		v_voa = 1.0 - smoothstep(0.85, 1.0, vai);
		u *= vai;
		p = no_fio(a, d, barriga, u, ti, sem);
		tg = no_fio(a, d, barriga, u + 0.015, ti, sem) - no_fio(a, d, barriga, u - 0.015, ti, sem);
		// o pedaço que arde perde a força e cai
		float cai = max(0.0, t - INSTANCE_CUSTOM.y);
		p.y -= 5.0 * cai * cai * (da_ponta ? u : 1.0 - u);
		p.y = max(p.y, chao_em(p.xz, -1e4) + 0.1);
		v_sem = sem;
		w *= INSTANCE_CUSTOM.z * step(0.0001, ti);
	}
	vec3 olho = CAMERA_POSITION_WORLD - p;
	vec3 lado = cross(normalize(tg + vec3(0.0, 1e-5, 0.0)), olho);
	lado /= max(length(lado), 1e-4);
	// de longe não fica mais fino que uns dois pontos na tela
	v_larg = max(w, step(0.0001, w) * length(olho) * 1.9 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y));
	v_uv = vec2(u * l, v);
	v_u = u;
	VERTEX = (VIEW_MATRIX * vec4(p + lado * v * v_larg, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float m = v_uv.x;
	float v = v_uv.y;
	vec4 n = texture(ruidos, vec2(m * 0.21 + v_sem, v * 0.13 + v_sem * 3.0));
	// a frente de brasa come o fio por uma ponta, que afina como pavio (em metros: igual no fio curto e no comprido)
	float comido = v_queima * (v_l + 1.0) - 0.25 + (n.r - 0.5) * 0.4;
	float resta = v_queima > 0.0 ? (da_ponta ? v_l - m : m) - comido : 1e4;
	if (resta < 0.0) {
		discard;
	}
	float arde = 1.0 - smoothstep(0.0, 1.5, resta);
	float afina = min(smoothstep(-0.1, 1.5, resta), mix(1.0, smoothstep(-0.1, 1.2, v_l - m), v_voa));
	afina = min(afina, smoothstep(-0.35, 0.6, min(m, v_l - m)));  // nas duas pontas ele fecha, não acaba cortado
	v /= max(0.12, sqrt(afina));
	// três pernas torcidas de cinza; a brasa aparece nas frestas entre elas. De longe viram uma só
	float passo = m * 1.05 / max(v_larg, 0.03);
	float nitido = 1.0 - smoothstep(0.7, 2.2, fwidth(passo));
	float pernas = 0.0;
	for (int i = 0; i < 3; i++) {
		float f = passo + float(i) * TAU / 3.0;
		float dd = abs(v - sin(f) * 0.32);
		pernas = max(pernas, (1.0 - smoothstep(0.08, 0.27, dd)) * (0.6 + 0.4 * cos(f)));
	}
	// a beira ondula com a torção: corda, não fita
	float dentro = 1.0 - smoothstep(0.4, 0.6, abs(v) + (n.r - 0.5) * 0.2 + 0.1 * nitido * sin(passo * 1.5 + (v > 0.0 ? 0.0 : PI)));
	float corpo = mix(0.62, pernas, nitido);
	float onda = 0.5 + 0.5 * sin(m * 1.7 - t * pulso * 1.7 + n.b * 4.0);
	float calor = clamp(aceso * (0.42 + 0.4 * n.g + 0.5 * onda * onda) + arde * 1.4, 0.0, 1.7);
	// a perna: cinza fosca que vai ficando em brasa por manchas
	vec3 perna = mix(cor_fio * (0.3 + 0.8 * corpo), cor_luz * (0.1 + 0.62 * corpo * corpo), smoothstep(0.35, 0.95, calor * (0.55 + 0.75 * n.g)));
	// a fresta: o miolo quente
	vec3 fresta = mix(cor_borda * 0.4, mix(cor_luz, cor_miolo, smoothstep(0.6, 1.3, calor)) * 1.2, smoothstep(0.05, 0.5, calor));
	vec3 cor = mix(fresta, perna, smoothstep(0.12, 0.5, corpo) * (1.0 - 0.35 * smoothstep(0.9, 1.4, calor))) * mix(1.0, brilho, clamp(calor, 0.0, 1.0));
	// a alma do fio: um risco claro e fino, só onde o calor passa
	cor += mix(cor_luz, cor_miolo, 0.55) * (1.0 - smoothstep(0.02, 0.2, abs(v))) * smoothstep(0.7, 1.25, calor) * 0.7 * brilho;
	// contorno queimado (segura a leitura em cima do capim claro) e um halo curto da brasa
	float fora = 1.0 - smoothstep(0.42, 1.0, abs(v));
	float escuro = fora * 0.7;
	float cobre = max(dentro, escuro);
	ALBEDO = mix(cor_borda * 0.2 * escuro, cor, dentro) + cor_luz * fora * fora * (1.0 - dentro) * 0.32 * clamp(calor, 0.0, 1.2) * brilho;
	ALPHA = cobre;
	float some = 1.0 - esvai * smoothstep(0.45, 0.95, v_u);
	ALBEDO *= some;
	ALPHA *= some;
}
