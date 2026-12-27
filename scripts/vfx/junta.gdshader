// Luz que se junta num ponto antes do golpe: riscos curtos que caem de todo lado para a ponta da arma (ou para a mão).
// Só visual. INSTANCE_CUSTOM = (atraso, giro, distância, largura). Uso: vfx_cortes.junta.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float viagem = 0.28;    // s que cada risco leva
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying float v_k;

void vertex() {
	float k = clamp((t - INSTANCE_CUSTOM.x) / viagem, 0.0, 1.0);
	v_k = k;
	// o sentido vem da instância (coluna x); a queda acelera e dá uma volta curta
	vec3 de = normalize(MODEL_MATRIX[0].xyz);
	vec3 eixo = normalize(cross(de, vec3(0.21, 0.93, 0.31)));
	vec3 rumo = gira(de, eixo, INSTANCE_CUSTOM.y * (1.0 - k));
	float d = INSTANCE_CUSTOM.z * (1.0 - k * k);
	vec3 meio = MODEL_MATRIX[3].xyz + rumo * d;
	float comp = INSTANCE_CUSTOM.z * 0.42 * k * (1.0 - k) * 4.0 * 0.5 + 0.02;
	vec3 olha = normalize(CAMERA_POSITION_WORLD - meio);
	vec3 lado = normalize(cross(rumo, olha));
	vec3 p = meio + rumo * VERTEX.y * 2.0 * comp + lado * VERTEX.x * INSTANCE_CUSTOM.w;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float c = 1.0 - abs(UV.x * 2.0 - 1.0);
	float l = smoothstep(0.0, 0.6, c) * smoothstep(0.0, 0.35, UV.y) * (1.0 - smoothstep(0.75, 1.0, UV.y));
	l *= smoothstep(0.0, 0.2, v_k) * (1.0 - smoothstep(0.9, 1.0, v_k));
	float m = smoothstep(0.5, 1.0, c) * v_k;
	ALBEDO = mix(cor_luz, cor_miolo, m) * l * (0.8 + 1.2 * m) * brilho + cor_borda * l * 0.12;
	ALPHA = l * 0.4;
}
