// Chama viva num quadro que fica em pé e vira para a câmera. O desenho sai de ruído que sobe e rasga a silhueta
// (nenhum quadro pronto): as línguas crescem, se soltam e somem, e cada chama tem o seu próprio movimento,
// sorteado pela posição (sem variável por instância: o limite delas já é usado pelos inimigos).
// Cores em degraus pintados, sem contorno. Usada por Fx.fogo() (braseiros, tochas) e fogo_no_mapa.gd (incêndios).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float forca = 1.3;
// fogo de outra cor (fogueira azulada da Geleira): troca 1 = pinta a chama com a tinta
uniform vec3 tinta : source_color = vec3(1.0);
uniform float troca = 0.0;
varying float fase;
varying float ritmo;

void vertex() {
	vec3 centro = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(centro.xz, vec2(12.9898, 78.233)) + centro.y * 3.7) * 43758.5453);
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	// chama pequena é ligeira, chama grande sobe mais devagar
	ritmo = 1.15 / sqrt(max(sy, 0.3));
	// em pé (eixo Y do mundo) e de frente para a câmera
	vec3 para_cam = INV_VIEW_MATRIX[3].xyz - centro;
	para_cam.y = 0.0;
	para_cam = length(para_cam) > 0.001 ? normalize(para_cam) : vec3(0.0, 0.0, 1.0);
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), para_cam));
	// respira na altura e inclina com o vento
	float t = TIME + fase * 40.0;
	float cresce = 1.0 + 0.12 * sin(t * 5.1) + 0.08 * sin(t * 8.7 + 1.3);
	float bal = (sin(t * 1.9) * 0.1 + sin(t * 3.7) * 0.05) * VERTEX.y * VERTEX.y * sy;
	vec3 mundo = centro + lado * (VERTEX.x * sx * 1.35 + bal) + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy * 1.45 * cresce;
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME * ritmo;
	vec2 meu = vec2(fase * 7.31, fase * 3.77);
	// ondulação que entorta a chama inteira e sobe com ela
	float onda = texture(ruido, meu + vec2(x * 0.15, y * 0.45 - t * 0.5)).r - 0.5;
	x += onda * 1.1 * smoothstep(0.05, 0.9, y);
	// línguas: ruído esticado para cima, em duas velocidades
	float n1 = texture(ruido, meu + vec2(x * 0.42 + 0.4, y * 0.3 - t * 0.7)).r;
	float n2 = texture(ruido, meu + vec2(x * 0.95 + 0.1, y * 0.62 - t * 1.2)).r;
	float n = smoothstep(0.2, 0.8, n1 * 0.6 + n2 * 0.4);
	// gota: pé arredondado, barriga a um quinto da altura e ponta fina, que fecha antes da borda do quadro (língua
	// alta saía cortada reta em cima)
	float pe = y - 0.13 * x * x * 2.0;
	float largura = 0.62 * smoothstep(-0.1, 0.2, pe) * pow(clamp((0.96 - y) * 1.08, 0.0, 1.0), 0.75);
	float corpo = 1.0 - abs(x) / max(largura, 0.01);
	// o ruído come a chama cada vez mais para cima: é o que solta as línguas
	float quente = corpo * 0.8 + 0.32 - n * (0.3 + 1.05 * y);
	quente = min(quente, (0.98 - y) * 2.0);
	float alfa = smoothstep(0.0, 0.07, quente);
	// degraus de tinta: vinho, laranja, âmbar, miolo claro só embaixo
	float k = quente * (1.12 - 0.62 * y) + (n2 - 0.5) * 0.1;
	vec3 c = mix(vec3(0.42, 0.03, 0.008), vec3(0.85, 0.11, 0.012), smoothstep(0.05, 0.12, k));
	c = mix(c, vec3(0.98, 0.27, 0.02), smoothstep(0.22, 0.32, k));
	c = mix(c, vec3(1.0, 0.5, 0.07), smoothstep(0.46, 0.56, k));
	c = mix(c, vec3(1.0, 0.76, 0.3), smoothstep(0.7, 0.84, k));
	vec3 cor = mix(c, vec3(dot(c, vec3(0.3, 0.59, 0.11))) * tinta * 1.5, troca);
	ALBEDO = cor * forca;
	// o pé se desfaz no chão em vez de terminar reto
	ALPHA = alfa * smoothstep(0.0, 0.12, pe + (n2 - 0.5) * 0.1) * 0.94;
}
