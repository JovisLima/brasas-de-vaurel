// Lava cuspida das fendas (Montante da Caldeira): cada fio sobe, dobra com o peso e se desfaz na descida; a gota cai inteira. Todos os
// fios de um golpe numa malha só. CUSTOM0: velocidade (m/s) e atraso (s) · CUSTOM1: sorteio, meia largura (m), s entre a ponta e a
// cauda, 1 = gota. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec3 cor_miolo : source_color;
uniform vec3 cor_luz : source_color;
uniform vec3 cor_borda : source_color;
uniform float peso = 22.0;
varying vec2 v_uv;
varying vec4 v_fio;  // sorteio, comprimento (m), quanto já voou (0 a 1), 1 = gota
void vertex() {
	// CUSTOM0: velocidade (m/s) e atraso (s); CUSTOM1: sorteio, meia largura (m), s entre a ponta e a cauda, 1 = gota
	float voo = 2.0 * CUSTOM0.y / peso;
	float idade = t - CUSTOM0.w;
	float q = clamp(idade - UV.y * CUSTOM1.z, 0.0, voo);
	vec3 c = vec3(VERTEX.x, chao_em(VERTEX.xz, VERTEX.y), VERTEX.z) + CUSTOM0.xyz * q - vec3(0.0, 0.5 * peso * q * q, 0.0);
	vec3 lado = cross(CUSTOM0.xyz - vec3(0.0, peso * q, 0.0), CAMERA_POSITION_WORLD - c);
	VERTEX = c + normalize(lado + vec3(0.0001, 0.0, 0.0)) * UV.x * CUSTOM1.y;
	v_uv = UV;
	v_fio = vec4(CUSTOM1.x, length(CUSTOM0.xyz) * CUSTOM1.z, clamp(idade / voo, 0.0, 1.0), CUSTOM1.w);
}
void fragment() {
	float come = smoothstep(0.5, 1.0, v_fio.z) * (1.0 - v_fio.w);
	float n = texture(ruidos, vec2(v_uv.x * 0.06 + v_fio.x * 7.3, v_uv.y * v_fio.y * 0.6 + v_fio.x * 3.1)).b;
	float corpo = pow(sin(3.1416 * clamp(v_uv.y * 0.94 + 0.05, 0.0, 1.0)), 0.75);
	float d = 1.0 - abs(v_uv.x) / max(corpo, 0.02) + (n - 0.5) * (0.9 + 1.8 * come) - 1.1 * come;
	float a = smoothstep(0.0, 0.2, d);
	// sai quente até a beira; é na descida que a casca escurece
	float frio = smoothstep(0.35, 0.85, v_fio.z);
	float quente = smoothstep(0.15, 0.8, d) * (1.0 - 0.75 * v_fio.z);
	vec3 cor = mix(cor_luz * (1.0 - 0.45 * frio), cor_borda, (1.0 - smoothstep(0.0, 0.35, d)) * frio);
	ALBEDO = mix(cor, cor_miolo, quente) * (0.55 + 1.35 * quente) * a;
	ALPHA = a;
}
