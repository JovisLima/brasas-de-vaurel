// Véu de névoa pendurado no corte da Foice da Névoa: cada pedaço nasce quando a lâmina passa, cai e entra para os pés de quem
// ceifou. UV.x caminho · UV.y do corte (0) à barra (1) · UV2: segundo em que nasce, metros de caminho. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/nevoa.gdshaderinc"

uniform float vida = 0.5;
varying float v_idade;
varying float v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_idade = t - UV2.x;
	v_m = UV2.y;
	float solta = 0.78 + 0.22 * sin(v_m * 1.1 + semente * 20.0) * sin(v_m * 2.3 + semente * 9.0);
	float cai = sai(v_idade / (vida * 0.75)) * solta * UV.y;
	VERTEX.xz *= 1.0 - 0.45 * cai - 0.09 * sai(v_idade / vida);
	vec2 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y = mix(VERTEX.y, chao_em(m, no.y) - no.y + 0.05, 0.97 * pow(cai, 1.25));
}

void fragment() {
	float idade = clamp(v_idade / vida, 0.0, 1.0);
	vec2 q = vec2(v_m * 0.13 - semente, UV.y * 0.32 - t * 0.5 + semente);
	float n = texture(ruidos, q).b;
	float fios = texture(ruidos, vec2(v_m * 0.16 + semente, UV.y * 0.3 - t * 0.55 + semente * 2.0)).g;
	float fumo = mix(n, fios, 0.25);
	float luz = clamp(0.5 + (n - texture(ruidos, q + vec2(0.03, 0.05)).b) * 2.0, 0.0, 1.0);
	float corte = mix(-0.33, 1.12, pow(idade, 1.3));
	float a = smoothstep(corte, corte + 0.5, fumo * 0.7 + 0.45 * (1.0 - UV.y));
	a *= smoothstep(0.0, 0.14, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x)) * smoothstep(0.0, 0.04, v_idade);
	a *= smoothstep(0.0, 0.1, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y + (n - 0.5) * 0.8));
	a *= 0.85;
	ALBEDO = mix(cor_borda, cor_luz, (0.08 + 0.6 * luz * smoothstep(0.3, 0.75, fumo)) * (1.0 - 0.5 * UV.y)) * a;
	ALPHA = cobre(a);
}
