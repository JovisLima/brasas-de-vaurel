// Fitas que recebem a luz do dia: água que cai, névoa fria, areia e a correnteza em volta do corpo
// (ver colosso_fita.gdshaderinc). Só visual.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled, world_vertex_coords;
#include "res://scripts/vfx/colosso_fita.gdshaderinc"

void fragment() {
	int m = int(v_s.z + 0.5);
	float x = v_uv.x;
	float y = v_uv.y;
	float s = v_s.x;
	vec2 p = vec2(x * v_s.w, y * v_s.y);
	vec3 cor;
	float a;
	float luz = 0.06;
	if (m == 2) {
		float n = texture(ruidos, vec2(p.x * 0.13 + s * 7.0, p.y * 0.11 - TIME * 0.09)).b;
		a = (1.0 - smoothstep(0.2, 1.0, abs(x))) * smoothstep(0.3, 0.75, n) * smoothstep(0.0, 0.25, y) * (1.0 - smoothstep(0.55, 1.0, y)) * 0.6;
		cor = mix(cor_fumaca, cor_miolo, 0.35);
	} else if (m == 5) {
		float n = texture(ruidos, vec2(p.x * 1.3 + s * 5.0, p.y * 0.14 - TIME * 0.7)).r;
		float g = texture(ruidos, vec2(p.x * 0.8 + s * 9.0, p.y * 0.3 - TIME * 1.1)).b;
		a = (1.0 - smoothstep(0.3, 1.0, abs(x))) * smoothstep(0.35, 0.7, n * 0.6 + g * 0.4 + 0.12) * smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.5, 1.0, y)) * 0.8;
		cor = mix(cor_fumaca, cor_luz, 0.4 * n);
		luz = 0.0;
	} else {
		// água: lençol rasgado, escuro no corpo, fios claros e espuma na beira
		float anda = m == 6 ? 0.2 : 0.42;
		float corre = m == 6 ? y * v_s.y * 5.2 : p.y;
		float g = texture(ruidos, vec2(p.x * 0.3 + s * 5.0, corre * 0.05 - TIME * anda)).g;
		float f = texture(ruidos, vec2(p.x * 0.45 + s * 2.0, corre * 0.07 - TIME * anda * 1.6)).g;
		float n = texture(ruidos, vec2(p.x * 0.35 + s * 8.0, corre * 0.12 - TIME * anda * 1.2)).b;
		float ax = abs(x);
		float beira = 1.0 - smoothstep(0.55, 0.98, ax + (n - 0.5) * 1.1);
		float cheio = smoothstep(0.12, 0.42, g * 0.7 + n * 0.5 + beira * 0.2 - (m == 6 ? 0.15 : 0.05 + y * 0.3));
		a = beira * cheio * smoothstep(0.0, 0.06, y) * (1.0 - smoothstep(m == 6 ? 0.94 : 0.75, 1.0, y));
		float espuma = smoothstep(0.52, 0.72, f + (n - 0.5) * 0.35 + (m == 6 ? 0.0 : y * 0.2));
		espuma = max(espuma, smoothstep(0.25, 0.7, ax + (n - 0.5) * 0.9) * 0.75);
		cor = mix(mix(cor_borda, cor_luz, 0.3 + 0.8 * g), vec3(0.84, 0.95, 1.0), espuma * 0.8);
		a *= 0.7 + 0.3 * espuma;
		luz = 0.1;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz + VIEW * 0.6);
	ALBEDO = cor;
	EMISSION = mix(cor_luz, cor, 0.5) * luz;
	ALPHA = clamp(a * forca, 0.0, 1.0);
	ROUGHNESS = 1.0;
}
