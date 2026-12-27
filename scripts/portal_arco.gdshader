// Vão de um arco de pedra cheio de energia girando (Portal do Guardião). Ver portal_comum.gdshaderinc.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://scripts/portal_comum.gdshaderinc"

// Distância até a beira do vão (positiva dentro): lados retos, topo redondo e soleira.
float dentro(vec2 p) {
	float topo = meio.y - meio.x;
	return min(meio.x - length(vec2(p.x, max(p.y - topo, 0.0))), p.y + meio.y);
}

void fragment() {
	vec2 p = lugar;
	vec2 fw = fwidth(p);
	float px = max(fw.x, fw.y / estica) / raio;
	float t = TIME * ritmo + semente * 17.0;
	float d = dentro(p);
	// a câmera olha de cima: o fundo escorrega um pouco para dar profundidade, sem sair do vão
	vec3 dir = normalize(vec3(p, 0.0) - olho);
	vec2 fuga = dir.xy / max(abs(dir.z), 0.25);
	fuga /= 1.0 + length(fuga);
	vec2 q = vec2(p.x * gira, p.y / estica) / raio;
	vec2 qf = vec2(fuga.x * gira, fuga.y / estica) / raio;
	vec4 longe = vortice((q + qf * 0.42) * 1.35, px * 1.35, t * 0.7, 0.8, -0.35, semente + 0.37);
	vec4 perto = vortice(q + qf * 0.08, px, t, 1.25, 0.45, semente);
	float r = length(q);

	vec3 c = cor_funda * (0.6 + 0.8 * longe.z);
	c = mix(c, cor_media, clamp(longe.x * 0.9 + longe.y * 0.35, 0.0, 1.0));
	c = mix(c, cor_media * 1.5, smoothstep(0.02, 0.45, perto.x) * 0.8);
	c = mix(c, cor * 1.25, smoothstep(0.25, 0.9, perto.x));
	c += cor * perto.x * perto.x * 0.7;
	c += cor_clara * perto.y * (0.55 + 0.75 * perto.w);
	// miolo: um redemoinho pequeno e claro dentro de um olho escuro
	float olho_v = smoothstep(0.42, 0.12, r);
	c = mix(c, cor_funda * 1.4, olho_v * 0.55 * (1.0 - perto.x));
	c += cor_clara * exp(-r * r * 260.0) * 0.45;
	// onde a energia encosta na pedra
	float beira = exp(-max(d, 0.0) * 11.0);
	c += mix(cor, cor_clara, beira * 0.6) * beira * (0.25 + 0.75 * perto.w);
	// onda de quem atravessa
	float onda = exp(-abs(r - (1.0 - pulso) * 2.1) * 7.0) * pulso;
	c += cor_clara * onda * 1.6 + cor * pulso * 0.5;

	float a = smoothstep(0.0, 0.03, d);
	// abre como um risco de luz que cresce em altura e depois em largura, com a beira em brasa viva
	float ax = mix(0.02, 1.35, smoothstep(0.25, 1.0, abertura));
	float ay = mix(0.0, 1.35, smoothstep(0.0, 0.5, abertura));
	float s = max(abs(p.x) / (meio.x * ax), abs(p.y) / (meio.y * ay)) + (perto.z - 0.5) * 0.5 * (1.0 - abertura);
	float abre = smoothstep(1.0, 0.94, s);
	float quente = smoothstep(0.55, 1.0, s) * (1.0 - smoothstep(0.75, 1.0, abertura));
	c += cor_clara * quente * 2.2;
	a *= abre;
	ALBEDO = c * a;
	ALPHA = a;
}
