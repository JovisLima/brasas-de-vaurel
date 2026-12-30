// Chão molhado da Âncora da Maré Funda, em roda ou em faixa, e o redemoinho dela. UV 0–1 na grade. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/agua_funda.gdshaderinc"

uniform vec2 meio = vec2(3.0);
uniform float raio = 3.0;     // m; na faixa, meia largura
uniform float faixa = 0.0;    // m de comprimento, de -x a +x (0: roda)
uniform float nasce = 0.2;
uniform float vida = 0.6;
uniform float some = 0.5;
uniform float voltas = 0.0;   // por s (0: só molha)
uniform float bracos = 4.0;   // par
uniform float torce = 1.5;

varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.05;
	v_m = m;
}

// Lugar no caracol: x entre os braços, y para o meio (0 no meio, em vezes o raio).
vec2 caracol(vec2 q) {
	float l = log(length(q) + 0.07);
	return vec2(atan(q.x, q.y) / 6.28318 * bracos + torce * l + t * voltas * bracos * 0.5, l);
}

// Altura da água no redemoinho.
float alto(vec2 q, float passo) {
	float r = length(q);
	vec2 k = caracol(q);
	float n = em_volta(vec2(k.x * 0.5, k.y * 0.55 + semente - t * 0.3), r, passo, vec2(bracos * 0.5, 1.0)).b;
	float onda = 0.5 + 0.5 * cos(k.x * 6.28318 + n * 2.6);
	return (0.55 * onda * onda + 0.75 * n) * smoothstep(0.05, 0.6, r);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * meio;
	vec3 ver = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float grao = texture(ruidos, v_m.xz * 0.22 + semente).b;
	float grande = texture(ruidos, v_m.xz * 0.07 + semente * 2.0).b;
	float fim = clamp((t - vida) / some, 0.0, 1.0);
	float r = length(p) / raio;
	float passo = fwidth(r);
	float dentro = raio * (1.0 - r);   // m até a beira
	float chega = r;                   // por onde ela entra: 1 na beira
	if (faixa > 0.0) {
		float x = p.x + faixa * 0.5;
		float y = raio * mix(0.5, 1.0, smoothstep(0.0, 2.0, x));
		float pontudo = x - (faixa - raio);
		dentro = min(y - abs(p.y), x + 0.2);
		dentro = pontudo > 0.0 ? raio - length(vec2(pontudo, p.y)) : dentro;
		chega = 1.0 - x / faixa;
		dentro -= max(0.0, x - faixa * (1.0 - fim * 1.15)) * 2.0;
	} else {
		dentro -= raio * 0.8 * fim * fim;
	}
	float beira = dentro + (grao - 0.5) * 0.5 + (grande - 0.5) * 1.2;
	// véu escuro que deixa ver o chão, mais fundo nas poças
	float poca = smoothstep(0.4, 0.75, grande * 0.6 + grao * 0.4);
	vec4 c = vec4(cor_borda * dia * 0.7, mix(0.32, 0.46, poca) * smoothstep(-0.25, 0.8, beira));
	if (voltas > 0.0) {
		vec2 k = caracol(p / raio);
		vec4 rasto = em_volta(vec2(k.x * 0.5 + 0.4, k.y * 0.8 - t * 0.5), r, passo, vec2(bracos * 0.5, 1.0));
		// a beira é rasgada pelo giro
		beira = dentro + (rasto.b - 0.5) * 1.9 + (grao - 0.5) * 0.5;
		float mar = smoothstep(-0.1, 0.75, beira);
		vec2 q = p / raio;
		float h = alto(q, passo);
		vec2 pende = vec2(alto(q + vec2(0.03, 0.0), passo) - h, alto(q + vec2(0.0, 0.03), passo) - h) / 0.03;
		vec3 n = normalize(vec3(-pende.x * 0.14, 1.0, -pende.y * 0.14));
		// a renda fica mais miúda para a beira, onde uma volta tem mais metros
		float fio = mix(em_volta(vec2(k.x, k.y * 1.6 - t * 0.8), r, passo, vec2(bracos, 2.0)).a,
				em_volta(vec2(k.x * 2.0 + 0.3, k.y * 3.2 - t * 1.2), r, passo, vec2(bracos * 2.0, 5.0)).a, smoothstep(0.35, 0.7, r));
		float olho = smoothstep(0.42, 0.05, r);
		// na abertura e no fim ele é mar; no meio deixa ver o chão, os inimigos e os avisos
		float cheio = max(1.0 - smoothstep(0.35, 0.8, t), smoothstep(vida - 0.5, vida, t));
		float esp = smoothstep(0.76, 0.95, fio * 0.6 + rasto.b * 0.4 + 0.16 * h + 0.14 * smoothstep(1.0, 0.0, beira) - 0.05 * (1.0 - cheio)) * (1.0 - olho) * mix(0.6, 0.78, cheio);
		vec4 a = agua(n, ver, clamp(h * 0.75, 0.0, 1.0) * (1.0 - olho * 0.8), esp);
		a = filtra(a.rgb, mix(mix(0.46, 0.78, olho), 0.92, max(cheio, esp * 0.5)) * mar);
		// fora da água, só o chão molhado
		c.a = 0.36 * smoothstep(-1.1, 0.2, beira);
		c = vec4(c.rgb * c.a * (1.0 - a.a) + a.rgb, c.a + a.a - c.a * a.a);
		c.rgb /= max(c.a, 0.001);
	} else {
		// o céu treme nas poças e, enquanto a água corre, há renda na beira
		vec2 i = ruga(v_m.xz * 1.2 + vec2(0.4, -0.3) * t);
		float brilha = pow(clamp(dot(reflect(-ver, normalize(vec3(i.x * 1.5, 1.0, i.y * 1.5))), SOL), 0.0, 1.0), 26.0) * poca * smoothstep(0.1, 0.9, beira);
		float esp = renda(v_m.xz + p * t * 0.15, 0.42) * smoothstep(-0.1, 0.1, beira) * (1.0 - smoothstep(0.1, 0.8, beira)) * (1.0 - smoothstep(0.4, 1.0, t / (vida + some * 0.4)));
		c.rgb = mix(c.rgb + CEU * dia * brilha * 1.3, cor_miolo * dia * 0.75, esp);
		c.a = max(c.a, max(brilha * 0.5, esp * 0.55));
	}
	float a = c.a * corpo * smoothstep(0.0, 0.14, chega - 1.0 + sai(t / max(nasce, 0.01)) * 1.2 + (grao - 0.5) * 0.12) * (1.0 - smoothstep(0.4, 1.0, fim + (grao - 0.5) * 0.3));
	ALBEDO = c.rgb * a;
	ALPHA = a;
}
