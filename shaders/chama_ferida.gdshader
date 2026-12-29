// Lençol de fogo que sobe da Ferida entre as torres, no abismo. Quadrilátero em pé, só soma luz.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 brasa : source_color = vec3(1.0, 0.34, 0.2);
uniform vec3 miolo : source_color = vec3(1.0, 0.66, 0.36);
uniform float forca = 1.0;

varying float sorte;

void vertex() {
	sorte = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// UV.y = 0 em cima
	float alto = 1.0 - UV.y;
	vec2 p = vec2(UV.x * 0.35 + sorte * 7.0, UV.y * 0.42 + TIME * 0.035 + sorte * 3.0);
	float a = texture(ruido, p).r;
	float b = texture(ruido, p * 2.1 + vec2(a * 0.3, TIME * 0.06)).r;
	float lado = 1.0 - pow(abs(UV.x - 0.5 + (a - 0.5) * 0.3 * alto) * 2.0, 1.5);
	float corpo = lado * 1.05 - alto * 1.0 + (b - 0.5) * 0.9 + (a - 0.5) * 0.8;
	// bordas largas e moles: é fogo visto através da névoa
	float fogo = smoothstep(0.0, 1.0, corpo) * smoothstep(0.0, 0.25, alto) * smoothstep(0.0, 0.45, lado);
	vec3 c = mix(brasa * 0.75, miolo, smoothstep(0.65, 1.1, corpo) * (1.0 - alto) * 0.6);
	ALBEDO = c * fogo * forca * 0.8;
}
