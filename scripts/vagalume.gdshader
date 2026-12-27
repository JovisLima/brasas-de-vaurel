// Pontos de luz que passeiam no ar à noite (fauna_viva.gd): vaga-lumes na mata, fagulhas de gelo na
// Geleira. INSTANCE_CUSTOM = (fase, tamanho em metros, 0, 0); COLOR = cor. Piscam e vagueiam aqui no shader.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vagalume.gdshaderinc"

uniform float forca = 0.0;
varying vec4 cor;  // cor e piscada

void vertex() {
	float f = INSTANCE_CUSTOM.x * 80.0;
	float t = TIME * 0.6 + f;
	vec3 onde = vec3(sin(t * 0.9) + 0.5 * sin(t * 2.1 + 1.0), 0.45 * sin(t * 1.3), cos(t * 0.7) + 0.5 * sin(t * 1.7)) * 0.9;
	// cor preta = lugar sem luz (fora da mata): nada, nem sombra
	float pisca = smoothstep(-0.2, 0.7, sin(TIME * 1.7 + f * 1.9)) * step(0.02, max(COLOR.r, max(COLOR.g, COLOR.b)));
	cor = vec4(COLOR.rgb, pisca * forca);
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + onde, 1.0)).xyz;
	// o quadro é maior que o ponto: sobra lugar para o halo e as pontas
	POSITION = PROJECTION_MATRIX * vec4(c + VERTEX * INSTANCE_CUSTOM.y * 1.7 * step(0.004, pisca * forca), 1.0);
}

void fragment() {
	vec4 c = ponto_vivo(UV, cor.rgb, cor.a) * cor.a;
	ALBEDO = c.rgb;
	ALPHA = c.a;
}
