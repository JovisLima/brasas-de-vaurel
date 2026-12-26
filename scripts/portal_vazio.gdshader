// A Fenda na Névoa: um vazio quase preto com anéis finos de luz caindo para o fundo e fumaça escura
// desfiando em volta. Ver portal_comum.gdshaderinc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/portal_comum.gdshaderinc"

// Anéis finos em `q`, caindo para o centro; cada anel tem a sua força e uns são tracejados.
float aneis(vec2 q, float px, float t, float quantos, float s) {
	float r = length(q) + 0.0001;
	float a = atan(q.y, q.x) / TAU;
	float torto = ler(vec2(a * 2.0 + t * 0.05, r * 0.4 + t * 0.07) + s, log2(512.0 * px / r)).r - 0.5;
	float k = log(r + 0.10) * quantos + t * 0.55 + torto * 0.22;
	float id = floor(k);
	float f = fract(k) - 0.5;
	float sorte = ruido1(id + s * 13.0);
	float larg = clamp(px * quantos / r * 1.1, 0.02, 0.5);
	float grossa = mix(0.035, 0.10, sorte * sorte);
	float linha = smoothstep(grossa + larg, grossa * 0.4, abs(f)) * min(1.0, grossa * 2.0 / larg + 0.35);
	float brilho = exp(-abs(f) * 9.0) * 0.32;
	// tracejado: metade dos anéis se parte em arcos
	float parte = smoothstep(0.35, 0.5, ler(vec2(a * 3.0 + sorte * 7.0 + t * (sorte - 0.5) * 0.4, sorte), 2.0).g);
	return (linha + brilho) * mix(1.0, parte, step(0.45, ruido1(id + 5.0))) * mix(0.35, 1.0, sorte);
}

void fragment() {
	vec2 p = lugar;
	vec2 fw = fwidth(p);
	float t = TIME * ritmo + semente * 17.0;
	vec3 dir = normalize(vec3(p, 0.0) - olho);
	vec2 fuga = dir.xy / max(abs(dir.z), 0.25);
	fuga /= 1.0 + length(fuga);
	vec2 e2 = p / meio;
	e2.x *= gira;
	float px = max(fw.x / meio.x, fw.y / meio.y);
	float e = length(e2) + 0.0001;
	float ang = atan(e2.y, e2.x) / TAU;
	vec2 ef = vec2(fuga.x * gira, fuga.y) / meio;
	vec4 nev = vortice((e2 + ef * 0.3) * 1.2, px * 1.2, t * 0.6, 0.8, 0.5, semente);
	float perto = aneis(e2 + ef * 0.05, px, t, 4.2, semente);
	float longe = aneis((e2 + ef * 0.45) * 1.2, px * 1.2, t * 0.6, 3.1, semente + 0.5);

	// beira roída pela névoa
	float nb = ler(vec2(ang * 3.0 - t * 0.05, e * 0.5 + t * 0.04) + semente, log2(512.0 * px)).r;
	float beira = e + (nb - 0.5) * 0.26;
	float dentro = smoothstep(1.0, 0.9, beira);
	vec3 c = cor_funda * (0.25 + 1.3 * nev.z * nev.z);
	c += cor * nev.x * 0.22;
	c += cor * longe * 0.55;
	c += mix(cor, cor_clara, 0.45) * perto * 1.7;
	c += cor * exp(-e * e * 22.0) * 0.4 + cor_clara * exp(-e * e * 160.0) * 0.8;
	float aro = exp(-abs(beira - 0.9) * 20.0);
	c += mix(cor, cor_clara, 0.4) * aro * (0.35 + 1.1 * nev.w);
	float onda = exp(-abs(e - (1.0 - pulso) * 1.5) * 8.0) * pulso;
	c += cor_clara * onda * 1.8 + cor * pulso * 0.6;

	// fumaça preta que desfia para fora, em arcos largos
	float fora = clamp((e - 0.85) / 0.75, 0.0, 1.0);
	float f1 = ler(vec2(ang * 2.0 + t * 0.07 + fora * 0.25, e * 0.7 - t * 0.05 + semente), log2(512.0 * px * 0.5)).r;
	float f2 = ler(vec2(ang * 3.0 + t * 0.12 + fora * 0.4, e * 1.3 + semente), log2(512.0 * px * 0.5)).g;
	float corte = mix(0.24, 0.80, fora);
	float fumo = smoothstep(corte, corte + 0.22, f1 * 0.85 + f2 * 0.22) * smoothstep(1.0, 0.6, fora) * smoothstep(0.8, 0.95, e);

	float s = e / mix(0.02, 1.9, smoothstep(0.0, 1.0, abertura)) + (nb - 0.5) * 0.5 * (1.0 - abertura);
	float abre = smoothstep(1.0, 0.9, s);
	float quente = smoothstep(0.55, 1.0, s) * (1.0 - smoothstep(0.7, 1.0, abertura)) * dentro;
	c += cor_clara * quente * 2.0;

	vec3 cf = cor_funda * 0.5 * fumo + cor * fumo * exp(-max(e - 0.92, 0.0) * 9.0) * 0.5;
	ALBEDO = mix(cf, c, dentro) * abre;
	ALPHA = mix(fumo * 0.82, 1.0, dentro) * abre;
}
