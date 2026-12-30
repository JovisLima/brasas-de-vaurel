// Fiapo de névoa que corre por um caminho (Foice da Névoa): cabeça em ponta, com um fio de luz dentro, e um rabo que ondula e se
// desmancha. A malha e o relógio são os de vfx_cortes.linhas. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/nevoa.gdshaderinc"

uniform float largo = 0.18;   // m, metade da largura
uniform float risca = 0.6;    // s até o fim do rabo chegar
uniform float rabo = 0.75;    // fração do caminho
uniform float some = 0.14;
varying float v_idade;
varying vec2 v_s;             // metros de caminho, sorteio

void vertex() {
	v_idade = t - UV2.y;
	v_s = vec2(UV2.x, semente + UV2.y * 7.0);
	float atras = clamp((v_idade / risca * (1.0 + rabo) - UV.x) / rabo, 0.0, 1.0);
	vec3 p = VERTEX + (textureLod(ruidos, vec2(v_s.x * 0.09, t * 0.35) + v_s.y, 3.0).rgb - 0.5) * 0.5 * atras;
	vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lado = cross(mat3(MODEL_MATRIX) * NORMAL, CAMERA_POSITION_WORLD - m);
	m += lado / max(length(lado), 1e-4) * (UV.y * 2.0 - 1.0) * largo;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}

void fragment() {
	float atras = (v_idade / risca * (1.0 + rabo) - UV.x) / rabo;  // 0 na cabeça, 1 no fim do rabo
	float x = abs(UV.y * 2.0 - 1.0);
	vec2 q = vec2(v_s.x * 0.32 - t * 0.7, UV.y * 0.22) + v_s.y;
	float n = texture(ruidos, q).b;
	float fumo = n * 0.55 + texture(ruidos, vec2(UV.y * 0.55, v_s.x * 0.2 - t * 0.9) + v_s.y).g * 0.45;
	float luz = clamp(0.5 + (n - texture(ruidos, q + vec2(0.04, 0.05)).b) * 2.5, 0.0, 1.0);
	float larg = smoothstep(0.0, 0.4, atras) * (1.0 - 0.75 * smoothstep(0.3, 1.05, atras)) * smoothstep(0.0, 0.1, UV.x);
	float vivo = step(0.0, atras) * (1.0 - clamp((v_idade - risca) / some, 0.0, 1.0));
	float corte = mix(-0.4, 1.0, pow(clamp(atras, 0.0, 1.0), 1.4));
	float a = smoothstep(0.0, 0.55, larg - x + (fumo - 0.5) * smoothstep(0.0, 0.25, atras)) * smoothstep(corte, corte + 0.45, fumo) * vivo * 0.85;
	float fio = exp(-pow(x / 0.13, 2.0)) * smoothstep(0.0, 0.08, atras) * exp(-max(atras, 0.0) / 0.3) * 0.5 * vivo;
	ALBEDO = mix(cor_borda, cor_luz, 0.12 + 0.65 * luz * smoothstep(0.3, 0.75, fumo)) * a + cor_fio * fio;
	ALPHA = cobre(min(a + fio * 0.3, 1.0));
}
