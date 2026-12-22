// Pontos de luz que passeiam no ar à noite (fauna_viva.gd): vaga-lumes na mata, fagulhas de gelo na
// Geleira. INSTANCE_CUSTOM = (fase, tamanho em metros, 0, 0); COLOR = cor. Piscam e vagueiam aqui no shader.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float forca = 0.0;
varying vec3 cor;

void vertex() {
	float f = INSTANCE_CUSTOM.x * 80.0;
	float t = TIME * 0.6 + f;
	vec3 onde = vec3(sin(t * 0.9) + 0.5 * sin(t * 2.1 + 1.0), 0.45 * sin(t * 1.3), cos(t * 0.7) + 0.5 * sin(t * 1.7)) * 0.9;
	float pisca = smoothstep(-0.2, 0.7, sin(TIME * 1.7 + f * 1.9));
	cor = COLOR.rgb * pisca * forca;
	vec3 c = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + onde, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(c + VERTEX * INSTANCE_CUSTOM.y, 1.0);
}

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float halo = pow(max(1.0 - d, 0.0), 2.5) * 0.55 + smoothstep(0.24, 0.1, d) * 1.6;
	ALBEDO = cor * halo;
}
