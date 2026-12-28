// Fitas que têm luz própria: chama, arco de raio e tinta de sombra (ver colosso_fita.gdshaderinc). Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://scripts/vfx/colosso_fita.gdshaderinc"

void fragment() {
	int m = int(v_s.z + 0.5);
	float x = v_uv.x;
	float y = v_uv.y;
	float s = v_s.x;
	vec2 p = vec2(x * v_s.w, y * v_s.y);
	if (m == 0) {
		float n = texture(ruidos, vec2(p.x * 0.34 + s * 7.3, p.y * 0.2 - TIME * 0.62)).b;
		float r = texture(ruidos, vec2(p.x * 0.6 + s * 3.1, p.y * 0.11 - TIME * 0.95)).g;
		float perfil = 1.0 - abs(x) / mix(0.95, 0.15, pow(y, 0.9));
		float d = perfil * 0.85 + (n - 0.5) * 1.6 + (r - 0.5) * 0.8 - y * 0.5;
		d = min(d, mix(9.0, (1.0 - abs(x)) * 3.0, presa));  // a beira da fita nunca aparece
		float pe = mix(smoothstep(0.0, 0.1, y), smoothstep(0.03, 0.24, y + (n - 0.5) * 0.2), presa);
		float a = smoothstep(0.0, 0.14, d) * pe * (1.0 - smoothstep(0.85, 1.0, y));
		float quente = smoothstep(0.25, 1.05, d + 0.3 - y * 0.7) * mix(1.0, smoothstep(0.0, 0.3, y), presa);
		vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.02, 0.4, d));
		cor = mix(cor, cor_miolo, smoothstep(0.6, 1.0, quente));
		float cobre = a * mix(0.88, 0.4, quente);
		ALBEDO = cor * (cobre + a * (0.15 + 0.95 * quente)) * forca;
		ALPHA = clamp(cobre * forca, 0.0, 1.0);
	} else if (m == 3) {
		float ax = abs(x);
		float fio = 1.0 - smoothstep(0.06, 0.2, ax);
		float halo = exp(-ax * ax * 8.0) * (1.0 - smoothstep(0.8, 1.0, ax));
		ALBEDO = (cor_miolo * fio * 2.4 + cor_luz * halo * 0.6) * v_liga * forca;
		ALPHA = clamp(halo * 0.45 + fio * 0.5, 0.0, 1.0) * v_liga * forca;
	} else {
		// tinta: rasga em fiapos quanto mais sobe; preta no corpo, roxa só na beira
		float n = texture(ruidos, vec2(p.x * 0.2 + s * 7.0, p.y * 0.15 - TIME * 0.15)).b;
		float f = texture(ruidos, vec2(p.x * 0.4 + s * 3.0, p.y * 0.07 - TIME * 0.21)).g;
		float miudo = texture(ruidos, vec2(p.x * 0.6 + s * 11.0, p.y * 0.3 - TIME * 0.26)).b;
		float perfil = 1.0 - abs(x) * mix(1.0, 1.0 + 0.95 * miudo, presa);
		float d = perfil * 0.8 + (n - 0.5) * 1.9 + (f - 0.5) * 1.1 + 0.25 - y * 1.25;
		float pe = mix(smoothstep(0.0, 0.12, y), smoothstep(0.02, 0.26, y + (miudo - 0.5) * 0.2), presa);
		d = min(d, perfil * 1.6);
		float a = smoothstep(0.0, 0.3, d) * pe;
		float beira = smoothstep(0.0, 0.1, d) * (1.0 - smoothstep(0.12, 0.42, d)) * pe;
		vec3 fumo = cor_fumaca * (0.1 + 0.9 * smoothstep(0.45, 0.75, f));
		if (presa > 0.5) {
			// de perto ela é fumaça: rala na beira, com gomos por dentro, e lá em cima acaba em fiapos, nunca no corte da fita
			d = min(d + 0.3 - y * 0.6, (1.0 - y) * 2.4 + (miudo - 0.75) * 1.1);
			a = smoothstep(0.0, 0.85, d) * pe * 0.94;
			beira = smoothstep(0.0, 0.12, d) * (1.0 - smoothstep(0.14, 0.55, d)) * pe * 0.8;
			fumo = mix(cor_fumaca * 0.08, mix(cor_fumaca, cor_luz, 0.22) * 0.5, smoothstep(0.4, 0.95, miudo * 0.6 + f * 0.5));
		}
		ALBEDO = (fumo * a + cor_luz * beira * 0.4) * forca;
		ALPHA = clamp(a * 0.9 * forca, 0.0, 1.0);
	}
}
