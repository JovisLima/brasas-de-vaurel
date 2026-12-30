// Parede de ar, poeira ou som que corre rente ao chão: um arco (ou a volta inteira) que se abre a partir do golpe. De
// lado é uma onda do mar: um rabo de pó rente ao chão, a parede que sobe e a crista que tomba para a frente e se rasga. A poeira recebe a luz da cena; o fio aceso do pé e as faixas de som, não.
// Só visual. Uso: vfx_malhas.onda.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float de = 1.0;          // m: raio em que nasce
uniform float ate = 12.0;        // m: raio em que morre
uniform float vel = 24.0;        // m/s
uniform float meio_ang = 3.1416; // rad para cada lado de +x
uniform float altura = 2.4;
uniform float tomba = 0.55;      // quanto a crista passa à frente do pé (fração da altura)
uniform float dentes = 1.0;      // 0 = crista lisa (som), 1 = rasgada (poeira)
uniform float faixas = 0.0;      // >0: faixas finas deitadas, como onda de som
uniform float rabo = 1.5;        // comprimento do pó que fica para trás (vezes a altura)
uniform float corpo = 0.85;      // opacidade
uniform float fio = 1.0;         // força do risco claro no pé
uniform float macia = 0.0;       // 1 = o pé nasce esgarçado e o perfil se desfaz, sem linha dura (neve, névoa)
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.4);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_borda : source_color = vec3(0.2, 0.15, 0.1);
uniform vec3 cor_po : source_color = vec3(0.6, 0.54, 0.46);

varying float v_r;
varying float v_a;
varying vec3 v_fora;             // para onde a parede anda, no mundo
varying vec2 v_q;                // x: rabo (0 atrás, 1 no pé da parede), y: parede (0 pé, 1 crista)

// Na volta inteira as duas pontas da fita se encontram atrás de `rumo`: ali o ruído de um lado passa para o do outro, senão a
// emenda vira um degrau.
float emenda(float a) {
	return meio_ang > 3.1 ? 0.5 * smoothstep(2.3, 3.1416, abs(a)) : 0.0;
}

vec4 ruido_em_volta(vec2 uv, float volta_uv, float junta) {
	vec4 r = texture(ruidos, uv);
	if (junta > 0.0) {
		r = mix(r, textureGrad(ruidos, uv - vec2(volta_uv, 0.0), dFdx(uv), dFdy(uv)), junta);
	}
	return r;
}

float caminho() {
	return clamp(vel * t / max(abs(ate - de), 0.1), 0.0, 1.0);
}

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float a = (UV.x * 2.0 - 1.0) * meio_ang;
	float k = caminho();
	float r = mix(de, ate, k);
	float vai = sign(ate - de);
	float falha = texture(ruidos, vec2(a * r * 0.045 + semente, 0.3)).b;
	falha = mix(falha, texture(ruidos, vec2((a - 6.28318 * sign(a)) * r * 0.045 + semente, 0.3)).b, emenda(a));
	float beira = meio_ang > 3.1 ? 1.0 : 1.0 - pow(abs(UV.x * 2.0 - 1.0), 4.0);
	float h = altura * sai(t / 0.12) * mix(1.0, 0.6, k * k) * mix(1.0, 0.55 + 0.8 * falha, dentes) * (0.3 + 0.7 * beira);
	v_q = vec2(clamp(UV.y / 0.4, 0.0, 1.0), clamp((UV.y - 0.4) / 0.6, 0.0, 1.0));
	float atras = min(altura * rabo, abs(r - de) * 0.8 + 0.2);
	float rr = r + (h * tomba * v_q.y * v_q.y - atras * (1.0 - v_q.x)) * vai + (falha - 0.5) * 0.7 * dentes;
	vec2 d = vec2(cos(a), sin(a));
	VERTEX = vec3(d.x * rr, 0.0, d.y * rr);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.05 + h * (0.14 * v_q.x * v_q.x + 0.86 * v_q.y);
	NORMAL = normalize(mix(vec3(0.0, 1.0, 0.0), vec3(d.x * vai, 0.7, d.y * vai), v_q.y));
	v_r = r;
	v_a = a;
	v_fora = normalize(mat3(MODEL_MATRIX) * vec3(d.x, 0.0, d.y)) * vai;
}

void fragment() {
	float k = caminho();
	float ao_longo = v_q.y * 0.3 - (1.0 - v_q.x) * 0.35;
	float volta = v_a * v_r;
	float junta = emenda(v_a);
	float inteira = 6.28318 * sign(v_a) * v_r;
	float risco = ruido_em_volta(vec2(volta * 0.075 + semente, ao_longo * 0.7 - t * 0.35), inteira * 0.075, junta).g;
	float fino = ruido_em_volta(vec2(volta * 0.2 + semente, ao_longo - t * 0.8), inteira * 0.2, junta).r;
	float nuvem = ruido_em_volta(vec2(volta * 0.055 - t * 0.15, ao_longo * 1.1 + semente - t * 0.3), inteira * 0.055, junta).b;
	// a crista se rasga, o rabo esgarça em riscos; no fim do caminho tudo se abre em buracos
	float topo = mix(1.0, 0.5 + 0.7 * risco, dentes * 0.8);
	float parede = (1.0 - smoothstep(topo - 0.3, topo, v_q.y + (0.5 - fino) * 0.3)) * (1.0 - smoothstep(0.6, 1.0, v_q.y));
	float arrasto = smoothstep(0.15, 1.0, v_q.x + (risco - 0.5) * 0.9) * smoothstep(0.0, 0.45, v_q.x) * 0.85;
	float a = v_q.y > 0.0 ? parede : arrasto;
	float corte = smoothstep(0.5, 1.0, k) * 1.2;
	a *= smoothstep(corte - 0.25, corte + 0.2, nuvem * 0.6 + risco * 0.4 + 0.12 * (1.0 - v_q.y));
	float beira = meio_ang > 3.1 ? 1.0 : 1.0 - smoothstep(0.72, 1.0, abs(UV.x * 2.0 - 1.0) + (nuvem - 0.5) * 0.25);
	a *= beira * corpo * mix(1.0, 0.75, v_q.y);
	vec3 olho = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float solto = v_q.y > 0.0 ? smoothstep(0.0, 0.34, v_q.y + (risco - 0.62) * 0.3) : 1.0 - smoothstep(0.5, 0.95, v_q.x);
	solto = mix(1.0, solto, smoothstep(-0.1, 0.4, dot(v_fora, olho)));
	if (v_q.y > 0.0) {  // some também onde a parede dá a volta e fica de perfil
		solto *= smoothstep(0.02, 0.4, abs(dot(normalize(v_fora * 0.86 - vec3(0.0, 2.0 * tomba * v_q.y, 0.0)), olho)));
	}
	solto = mix(1.0, solto, macia);
	a *= solto;
	float linha = 0.0;
	if (faixas > 0.0) {
		linha = pow(0.5 + 0.5 * sin(v_q.y * faixas * 6.2832 - t * 22.0 + nuvem * 1.5), 5.0) * (1.0 - v_q.y * 0.6) * step(0.001, v_q.y);
	}
	// escura no pé, onde a parede nasce do chão; clara na crista
	float claro = clamp(risco * 0.45 + nuvem * 0.35 + mix(0.3 * (1.0 - v_q.x), v_q.y * 0.6 - 0.1, step(0.001, v_q.y)), 0.0, 1.0);
	vec3 cor = mix(cor_borda, cor_po, smoothstep(0.15, 0.62, claro));
	cor = mix(cor, cor_po * 1.4, smoothstep(0.62, 1.0, claro));
	float some = 1.0 - smoothstep(0.8, 1.0, k);
	float pe = (1.0 - smoothstep(0.0, 0.16, v_q.y)) * smoothstep(0.75, 1.0, v_q.x) * fio * beira * some * solto;
	float aceso = fino * 0.45 + risco * 0.55;
	vec3 luz = mix(cor_luz, cor_miolo, smoothstep(0.35, 0.8, aceso)) * pe * (0.4 + 0.5 * aceso);
	luz += cor_luz * linha * beira * some * 0.4 * (0.4 + 0.6 * a);
	float lente = longe_da_lente(VERTEX);
	ALBEDO = cor * a * lente;
	EMISSION = (luz * brilho + cor * a * 0.06) * lente;
	ALPHA = clamp(a + (pe * 0.3 + linha * 0.25) * beira * some, 0.0, 0.97) * lente;
}
