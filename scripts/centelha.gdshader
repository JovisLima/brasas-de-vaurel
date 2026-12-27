// Fagulha comprida de quatro pontas (assets/efeitos/fx_centelha.png) esticada no rumo em que voa: o eixo Y da
// partícula é a direção (particle_flag_align_y) e o quadro gira para a câmera em volta dele.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D desenho : repeat_disable, filter_linear_mipmap;
uniform float forca = 1.6;
uniform float miolo = 0.2;  // quanto o meio puxa para o branco (brasa: quase nada)

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float comp = length(MODEL_MATRIX[1].xyz);
	float larg = length(MODEL_MATRIX[0].xyz);
	vec3 rumo = MODEL_MATRIX[1].xyz / max(comp, 0.0001);
	vec3 olho = normalize(CAMERA_POSITION_WORLD - centro);
	vec3 lado = normalize(cross(rumo, olho) + vec3(0.00001, 0.0, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(lado * larg, 0.0), vec4(rumo * comp, 0.0), vec4(cross(lado, rumo), 0.0), vec4(centro, 1.0));
}

void fragment() {
	float a = texture(desenho, UV).a;
	float luz = a * COLOR.a;
	// miolo claro, pontas na cor; por baixo um pouco de sombra, para ler no chão claro
	ALBEDO = mix(COLOR.rgb, vec3(1.0), a * a * miolo) * luz * forca;
	ALPHA = clamp(luz * 0.75, 0.0, 1.0);
}
