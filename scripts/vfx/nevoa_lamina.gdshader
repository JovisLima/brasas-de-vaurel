// Lâmina de foice feita de névoa (Foice da Névoa): o gume é lâmina, o dorso e o talão viram fumaça. UV do talão à ponta e do gume ao
// dorso · UV2.x a largura ali (m) · INSTANCE_CUSTOM: sorteio, quanto já sumiu, quanto falta cair. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/nevoa.gdshaderinc"

varying vec3 v_face;
varying float v_gume;  // m até o gume
varying vec3 v_i;      // sorteio, quanto já sumiu, quanto falta cair

void vertex() {
	v_face = (VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_gume = UV.y * UV2.x * length(MODEL_MATRIX[0].xyz);
	v_i = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	float risco = texture(ruidos, vec2(UV.y * 0.9 + v_i.x, UV.x * 0.55 - t * 0.5 + v_i.x * 2.0)).r;
	float n = texture(ruidos, vec2(UV.x * 0.55 + v_i.x, UV.y * 0.35 - t * 0.45 + v_i.x * 3.0)).b;
	// o gume é lâmina; para o dorso e para o talão ela vira fumaça
	float a = mix(0.35, 0.95, 1.0 - smoothstep(0.35, 1.05, UV.y + (n - 0.5) * 0.8)) * smoothstep(0.0, 0.16, UV.x + (n - 0.5) * 0.12);
	float corte = v_i.y * 1.25 - 0.3;
	a *= smoothstep(corte, corte + 0.35, n * 0.55 + risco * 0.15 + (1.0 - UV.y) * 0.3 + 0.05) * (1.0 - smoothstep(0.8, 1.0, v_i.y)) * (1.0 - 0.8 * v_i.z);
	float luz = 0.5 + 0.5 * dot(normalize(v_face), vec3(-0.45, 0.75, 0.48));
	float claro = 0.06 + 0.5 * luz * luz * (0.45 + 0.9 * risco) * (1.0 - 0.55 * UV.y) + 0.3 * exp(-v_gume / 0.07) * (1.0 - v_i.y);
	float fio = exp(-pow(v_gume / max(0.018, fwidth(v_gume)), 2.0)) * smoothstep(0.0, 0.1, UV.x) * pow(1.0 - v_i.y, 1.5) * (0.55 + 0.45 * risco);
	ALBEDO = mix(cor_borda, cor_luz, min(claro, 1.0)) * a + cor_fio * fio * 0.8;
	ALPHA = cobre(min(a + fio * 0.4, 1.0));
}
