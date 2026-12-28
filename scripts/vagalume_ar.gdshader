// Vaga-lume em partícula (vida_mapa.gd, luzes_mata.gd): o mesmo desenho do vagalume.gdshader. Vagueia e pisca aqui, cada um
// no seu ritmo; a rampa de quem emite só o faz nascer e sumir. COLOR = cor e alfa.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vagalume.gdshaderinc"

uniform float passeio = 0.5;  // m
uniform float varia = 1.0;    // 0 = todos na mesma cor
varying vec4 v_cor;

void vertex() {
	float f = fract(float(INSTANCE_ID) * 0.618034 + 0.137) * 80.0;  // só o número da partícula: aqui NODE_POSITION_WORLD é a posição dela, que anda
	float t = TIME * 0.7 + f;
	vec3 onde = vec3(sin(t * 0.9) + 0.5 * sin(t * 2.1 + 1.0), 0.45 * sin(t * 1.3), cos(t * 0.7) + 0.5 * sin(t * 1.7)) * passeio;
	// acende depressa, segura e apaga devagar
	float k = fract(TIME * mix(0.24, 0.42, fract(f * 1.7)) + f);
	float pisca = smoothstep(0.0, 0.14, k) * smoothstep(0.72, 0.3, k);
	// uns esverdeados, outros mais âmbar
	v_cor = vec4(COLOR.rgb * mix(vec3(1.0), mix(vec3(0.8, 1.0, 0.85), vec3(1.15, 0.92, 0.7), fract(f * 3.1)), varia), pisca * COLOR.a);
	float tam = length(MODEL_MATRIX[0].xyz) * step(0.004, v_cor.a);
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + onde, 1.0)).xyz + vec3(VERTEX.xy * tam, 0.0);
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec4 c = ponto_vivo(UV, v_cor.rgb, v_cor.a) * v_cor.a;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
