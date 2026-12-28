// Vulto de raio: a cópia do corpo que o Eco deixa parada no golpe. Miolo violeta, contorno azul aceso, fatias que escorregam
// para o lado e o corpo que se rasga ao sumir. Só visual (presas_eco.gd).
shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float segura = 0.1;                 // s inteiro, antes de se rasgar
uniform float some = 0.3;                   // s até sumir
uniform vec3 lado = vec3(1.0, 0.0, 0.0);    // para onde as fatias escorregam (mundo)
uniform vec3 cor_miolo : source_color;
uniform vec3 cor_luz : source_color;
uniform vec3 cor_borda : source_color;

varying vec3 v_m;
varying float v_morre;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_m = m;
	v_morre = clamp((t - segura) / some, 0.0, 1.0);
	float vez = floor(t * 24.0);
	float fatia = floor(m.y * 6.0 + vez * 0.41);
	float pula = step(0.6 - 0.35 * v_morre, acaso(fatia * 3.1 + vez * 7.7)) * (acaso(fatia + vez * 17.0) - 0.5);
	m += lado * pula * (0.09 + 0.7 * v_morre);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}

void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec4 r = texture(ruidos, vec2((v_m.x + v_m.z) * 0.5, v_m.y * 0.45 - t * 0.9));
	float luz = smoothstep(0.25, 0.85, f + 0.3 * (r.r - 0.4));
	float corte = v_morre * 1.2 - 0.12;
	float n = r.b * 0.65 + r.r * 0.35;
	float rasga = smoothstep(corte + 0.16, corte + 0.02, n) * step(0.001, v_morre);
	// a beira rasgada acende branca e morre azul: branca até o fim, sobrava um rabisco claro solto no chão
	float acesa = rasga * (1.0 - smoothstep(0.2, 0.6, v_morre));
	vec3 cor = mix(cor_borda, cor_luz, clamp(0.14 + luz + 0.5 * rasga, 0.0, 1.0));
	cor = mix(cor, cor_miolo, clamp(0.8 * smoothstep(0.88, 1.12, f + 0.2 * r.r) * (1.0 - v_morre) + acesa * 0.5, 0.0, 1.0));
	ALBEDO = cor * (1.0 + 0.45 * luz + 0.7 * acesa);
	ALPHA = step(corte, n) * (0.62 + 0.38 * luz) * (1.0 - smoothstep(0.8, 1.0, v_morre));
}
