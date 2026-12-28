// Rachadura quente no chão: abre do centro (ou da ponta) para fora, mostra o fundo aceso em profundidade falsa,
// solta clarão em volta e esfria até virar risco escuro. Só visual. Uso: vfx_malhas.fenda / cratera.
// Textura (tools/texturas_vfx.py): R perto do meio da rachadura (q = 1/R - 1), G calor em volta, B sorteio do ramo.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform sampler2D desenho : filter_linear_mipmap, repeat_enable;
uniform bool comprida = false;       // false: roda (cratera); true: risco ao longo de x
uniform vec2 meio = vec2(3.0, 3.0);  // meio-tamanho da malha em x e z (m)
uniform float ladrilho = 1.0;        // comprida: quantas vezes o desenho cabe no comprimento
uniform float curva = 0.0;           // comprida: 1/raio (m) do arco em que ela se dobra, para o lado de +z
uniform float semente = 0.0;
uniform float abre = 0.18;           // s para chegar à ponta
uniform float abertura = 1.0;        // largura da boca (1 = a do desenho)
uniform float fundura = 0.5;         // m, só aparência
uniform float vida = 2.6;            // s até sumir
uniform float esfria = 0.9;          // s até o calor cair a 1/e
uniform float brilho = 1.0;
uniform float arco = 7.0;            // roda: só ± este ângulo (rad) em volta de +x
uniform vec3 cor_luz : source_color = vec3(1.0, 0.45, 0.12);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform vec3 cor_fundo : source_color = vec3(0.06, 0.04, 0.035);

varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	if (abs(curva) > 0.001) {
		float raio = 1.0 / curva - VERTEX.z;
		VERTEX = vec3(sin(VERTEX.x * curva) * raio, 0.0, 1.0 / curva - cos(VERTEX.x * curva) * raio);
	}
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.07;
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 ler(vec2 p) {
	// p em -1..1 na malha
	if (comprida) {
		return texture(desenho, vec2((p.x * 0.5 + 0.5) * ladrilho + semente, clamp(p.y * 0.5 + 0.5, 0.004, 0.996))).rgb;
	}
	return texture(desenho, clamp(p * 0.5 + 0.5, vec2(0.002), vec2(0.998))).rgb;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 a = ler(p);
	float longe = comprida ? UV.x : length(p);
	// a frente da rachadura corre aos trancos: cada ramo tem o seu atraso
	float frente = t / abre * 1.25 - longe - (a.b - 0.5) * 0.22;
	float ja = smoothstep(0.0, 0.16, frente);
	float ponta = comprida ? smoothstep(0.0, 0.1, UV.x) * smoothstep(0.0, 0.22, 1.0 - UV.x) : 1.0 - smoothstep(0.7, 1.0, longe);
	if (!comprida && arco < 3.2) {
		ponta *= 1.0 - smoothstep(arco * 0.8, arco, abs(atan(p.y, p.x)));
	}
	float fecha = 1.0 - smoothstep(vida * 0.72, vida, t);
	float boca = abertura * ja * ponta * (0.45 + 0.55 * fecha);
	float q = 1.0 / max(a.r, 0.004) - 1.0;
	// com teto: longe da rachadura a distância do desenho dá degraus retos, e a beira macia deles virava um risco escuro
	float aa = clamp(fwidth(q), 0.02, 1.2);
	float buraco = (1.0 - smoothstep(boca - aa, boca + aa, q)) * smoothstep(0.0, 0.25, boca);
	// o fundo: a mesma rachadura vista mais embaixo, deslocada pelo olhar
	vec3 olho = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 des = olho.xz / max(olho.y, 0.35) * fundura;
	des = (vec4(des.x, 0.0, des.y, 0.0) * MODEL_MATRIX).xz / meio;
	vec3 b = ler(p - des);
	float q2 = 1.0 / max(b.r, 0.004) - 1.0;
	float chao = 1.0 - smoothstep(boca * 0.35, boca * 1.05, q2);
	float calor = exp(-max(t - longe * abre, 0.0) / esfria);
	float ferve = 0.7 + 0.6 * texture(ruidos, v_m.xz * 0.13 + vec2(0.0, t * 0.12)).b;
	vec3 lava = mix(cor_luz, cor_miolo, smoothstep(0.35, 1.0, calor * chao * ferve)) * (0.25 + 2.3 * calor) * ferve;
	vec3 parede = cor_fundo + cor_luz * 0.4 * calor * (1.0 - smoothstep(0.0, 1.6, q2));
	vec3 dentro = mix(parede, lava * mix(0.12, 1.0, calor), chao);
	// sombra rente à boca e clarão em volta
	float sombra = (1.0 - smoothstep(boca, boca + 1.1, q)) * 0.55 * ja * ponta;
	// a luz morre antes da beira: na roda pequena ela virava um disco claro no chão; na comprida, um retângulo
	float clarao = a.g * ja * ponta * calor * calor * (comprida ? 1.0 - smoothstep(0.5, 1.0, abs(p.y)) : (1.0 - longe) * (1.0 - longe * 0.4));
	float some = fecha;
	float alfa = max(buraco, sombra * (1.0 - buraco)) * some;
	vec3 cor = mix(cor_fundo * 0.6, dentro * vec3(brilho), buraco) * alfa;
	cor += cor_luz * clarao * 0.5 * brilho * (1.0 - buraco) * some;
	ALBEDO = cor;
	ALPHA = clamp(alfa, 0.0, 1.0);
}
