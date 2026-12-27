// Cauda da orbe que voa para quem passou perto: um risco em ponta com fios de energia. O eixo Y do nó aponta
// para trás (de onde ela veio) e o quadro gira para a câmera em volta dele.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D energia : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.1, 0.7, 1.0);
uniform vec3 cor_clara : source_color = vec3(0.8, 1.0, 1.0);
instance uniform float fase = 0.0;

varying vec2 p;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	float larg = length(MODEL_MATRIX[0].xyz);
	float comp = length(MODEL_MATRIX[1].xyz);
	vec3 rumo = MODEL_MATRIX[1].xyz / max(comp, 0.0001);
	vec3 olho = normalize(CAMERA_POSITION_WORLD - centro);
	vec3 lado = normalize(cross(rumo, olho) + vec3(0.00001, 0.0, 0.0));
	p = vec2(VERTEX.x * 2.0, VERTEX.y + 0.5);   // x de -1 a 1; y 0 na orbe, 1 na ponta da cauda
	vec3 m = centro + lado * VERTEX.x * larg + rumo * p.y * comp + olho * larg * 0.3;
	VERTEX = (VIEW_MATRIX * vec4(m, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float larg = mix(1.0, 0.12, pow(p.y, 0.7));
	float x = abs(p.x) / larg;
	float fio = textureLod(energia, vec2(p.y * 0.35 - TIME * 1.6 + fase, p.x * 0.35 + fase * 3.0), 1.0).g;
	float corpo = smoothstep(1.0, 0.1, x) * pow(1.0 - p.y, 1.3) * smoothstep(0.0, 0.08, p.y);
	float luz = corpo * (0.35 + 0.9 * fio);
	float miolo = smoothstep(0.45, 0.0, x) * pow(1.0 - p.y, 2.2) * smoothstep(0.0, 0.08, p.y);
	ALBEDO = cor * luz * 1.1 + cor_clara * miolo * 0.7;
	ALPHA = clamp(luz * 0.5 + miolo * 0.35, 0.0, 0.8);
}
