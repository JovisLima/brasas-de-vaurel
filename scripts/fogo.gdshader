// Chama pintada (assets/efeitos/fx_chama_4x4.png, 16 quadros) num quadro que fica em pé e vira para a câmera.
// O quadro anda pelo TIME, com uma fase sorteada pela posição de cada chama (sem variável por instância:
// o limite de instâncias com variáveis de shader já é usado pelos inimigos). Usada por Fx.fogo().
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D folha : source_color, filter_linear_mipmap, repeat_disable;
uniform float quadros_por_s = 12.0;
uniform float forca = 1.6;
// fogo de outra cor (fogueira azulada da Geleira): troca 1 = pinta a chama com a tinta
uniform vec3 tinta : source_color = vec3(1.0);
uniform float troca = 0.0;
varying float fase;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(centro.xz, vec2(12.9898, 78.233))) * 43758.5453);
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	// em pé (eixo Y do mundo) e de frente para a câmera
	vec3 para_cam = INV_VIEW_MATRIX[3].xyz - centro;
	para_cam.y = 0.0;
	para_cam = length(para_cam) > 0.001 ? normalize(para_cam) : vec3(0.0, 0.0, 1.0);
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), para_cam));
	// a chama balança um pouco no alto
	float bal = sin(TIME * 3.1 + fase * 6.28) * 0.06 * max(VERTEX.y + 0.5, 0.0);
	vec3 mundo = centro + lado * (VERTEX.x * sx + bal) + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy;
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float q = floor(mod(TIME * quadros_por_s + fase * 16.0, 16.0));
	vec2 uv = (UV + vec2(mod(q, 4.0), floor(q / 4.0))) * 0.25;
	vec4 c = texture(folha, uv);
	vec3 cor = mix(c.rgb, vec3(dot(c.rgb, vec3(0.3, 0.59, 0.11))) * tinta * 1.5, troca);
	ALBEDO = cor * forca;
	ALPHA = c.a;
}
