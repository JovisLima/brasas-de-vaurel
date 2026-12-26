// Portal solto no ar: oval de energia com fitas girando por fora da beira (Pedra-Portal, saída da Arena e
// volta à vila). Ver portal_comum.gdshaderinc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/portal_comum.gdshaderinc"

void fragment() {
	vec2 p = lugar;
	vec2 fw = fwidth(p);
	float t = TIME * ritmo + semente * 17.0;
	vec3 dir = normalize(vec3(p, 0.0) - olho);
	vec2 fuga = dir.xy / max(abs(dir.z), 0.25);
	fuga /= 1.0 + length(fuga);
	// `e` = 1 na beira do oval
	vec2 e2 = p / meio;
	e2.x *= gira;
	float px = max(fw.x / meio.x, fw.y / meio.y);
	float e = length(e2) + 0.0001;
	float ang = atan(e2.y, e2.x) / TAU;
	vec2 ef = vec2(fuga.x * gira, fuga.y) / meio;
	vec4 longe = vortice((e2 + ef * 0.3) * 1.3, px * 1.3, t * 0.7, 0.9, -0.35, semente + 0.37);
	vec4 perto = vortice(e2 + ef * 0.05, px, t, 1.35, 0.5, semente);

	float beira = e + (perto.z - 0.5) * 0.10;
	float dentro = smoothstep(1.0, 0.93, beira);
	vec3 c = cor_funda * (0.7 + 0.9 * longe.z);
	c = mix(c, cor_media, clamp(longe.x + longe.y * 0.35, 0.0, 1.0));
	c = mix(c, cor_media * 1.5, smoothstep(0.02, 0.45, perto.x) * 0.8);
	c = mix(c, cor * 1.25, smoothstep(0.25, 0.9, perto.x));
	c += cor * perto.x * perto.x * 0.65;
	c += cor_clara * perto.y * (0.6 + 0.8 * perto.w);
	c += cor_clara * exp(-e * e * 260.0) * 0.45;
	// aro aceso na beira
	float aro = exp(-abs(beira - 0.95) * 16.0);
	c += mix(cor, cor_clara, 0.5) * aro * (0.5 + 0.9 * perto.w);
	float onda = exp(-abs(e - (1.0 - pulso) * 1.5) * 8.0) * pulso;
	c += cor_clara * onda * 1.6 + cor * pulso * 0.5;

	// fitas em ponta que orbitam por fora, em duas velocidades
	float fora = clamp((e - 0.9) / 0.55, 0.0, 1.0);
	float lodf = log2(512.0 * px * 0.5);
	float g1 = ler(vec2(ang * 2.0 + t * 0.16 + fora * 0.18, e * 1.5 - t * 0.02 + semente), lodf).g;
	float g2 = ler(vec2(ang * 3.0 + t * 0.26 + fora * 0.3, e * 2.1 + 0.4 + semente), lodf).g;
	float corte = mix(0.42, 0.86, fora);
	float fita = smoothstep(corte, corte + 0.16, g1) + 0.8 * smoothstep(corte + 0.02, corte + 0.18, g2);
	fita *= smoothstep(0.86, 1.0, e) * smoothstep(1.0, 0.55, fora);
	float halo = exp(-max(e - 0.95, 0.0) * 7.0) * smoothstep(0.86, 1.0, e) * smoothstep(1.5, 1.25, e);

	// abre do meio para fora, girando
	float s = e / mix(0.02, 1.7, smoothstep(0.0, 1.0, abertura)) + (perto.z - 0.5) * 0.4 * (1.0 - abertura);
	float abre = smoothstep(1.0, 0.9, s);
	float quente = smoothstep(0.55, 1.0, s) * (1.0 - smoothstep(0.7, 1.0, abertura)) * dentro;
	c += cor_clara * quente * 2.0;

	vec3 cf = mix(cor, cor_clara, 0.35 * fita) * fita * 1.1 + cor * halo * 0.55;
	float af = clamp(fita * 0.75 + halo * 0.35, 0.0, 1.0);
	float a = mix(af, 1.0, dentro);
	ALBEDO = mix(cf, c, dentro) * abre;
	ALPHA = a * abre;
}
