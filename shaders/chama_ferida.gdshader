// Coluna de fogo que sobe da Ferida entre as torres, no abismo. Quadrilátero em pé, só soma luz.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 brasa : source_color = vec3(1.0, 0.3, 0.17);
uniform vec3 miolo : source_color = vec3(1.0, 0.62, 0.3);
uniform float forca = 1.0;

varying float sorte;

void vertex() {
	sorte = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9898, 78.233))) * 43758.5453);
	// em pé, sempre de frente para a câmera: de lado virava um risco
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 frente = INV_VIEW_MATRIX[3].xyz - centro;
	frente = normalize(vec3(frente.x, 0.0, frente.z) + vec3(0.0001, 0.0, 0.0));
	vec3 lado = cross(vec3(0.0, 1.0, 0.0), frente);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lado * length(MODEL_MATRIX[0].xyz), 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(frente, 0.0), vec4(centro, 1.0));
}

void fragment() {
	// UV.y = 0 em cima
	float alto = 1.0 - UV.y;
	// o ruído esticado para cima faz as línguas; a segunda camada rasga as pontas
	vec2 p = vec2(UV.x * 0.3 + sorte * 7.0, UV.y * 0.8 + TIME * 0.05 + sorte * 3.0);
	float a = texture(ruido, p).r - 0.5;
	float b = texture(ruido, p * vec2(2.6, 2.0) + vec2(a * 0.25, TIME * 0.09)).r - 0.5;
	// afina para cima e serpenteia
	float eixo = abs(UV.x - 0.5 + a * 0.55 * alto) * 2.0;
	float largo = mix(0.85, 0.2, pow(alto, 0.8));
	float corpo = 1.0 - eixo / largo + b * 1.5 * (0.35 + alto) - alto * alto * 0.7;
	float fogo = smoothstep(0.0, 0.7, corpo) * smoothstep(0.0, 0.12, alto) * (1.0 - smoothstep(0.75, 1.0, alto)) * smoothstep(0.0, 0.2, 0.5 - abs(UV.x - 0.5));
	vec3 c = mix(brasa, miolo, smoothstep(0.55, 1.15, corpo) * (1.0 - 0.8 * alto));
	ALBEDO = c * fogo * forca * mix(0.95, 0.35, alto);
}
