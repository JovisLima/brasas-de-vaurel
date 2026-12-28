// Rolo de fumaça ou de vapor (Fx.malha_fumaca: chaminé, incêndio, vulcão, vapor de fogo apagado). Quadro virado para a
// câmera com volume de mentira: a luz da cena (sol, lua, fogueira) bate nele, então de noite não vira pipoca branca. Vai se
// rasgando com a idade em vez de só ficar transparente. `brasa` acende por baixo o que acabou de sair do fogo.
// Partícula: INSTANCE_CUSTOM.x giro, .y idade 0–1; COLOR cor e alfa (rampa de quem emite).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, diffuse_lambert_wrap, specular_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos.png, B = nuvem
uniform vec4 tinta : source_color = vec4(1.0);
uniform float brasa = 0.0;

varying vec2 v_uv;
varying vec2 v_giro;
varying vec2 v_i;  // idade, sorteio

void vertex() {
	float s = fract(float(INSTANCE_ID) * 0.618034 + 0.137);  // só o número da partícula: aqui NODE_POSITION_WORLD é a posição dela, que anda
	float k = clamp(INSTANCE_CUSTOM.y, 0.0, 1.0);
	float a = INSTANCE_CUSTOM.x + s * 6.283 + (s - 0.5) * k * 1.6;
	float tam = length(MODEL_MATRIX[0].xyz);
	v_uv = UV - 0.5;
	v_giro = vec2(cos(a), sin(a));
	v_i = vec2(k, s);
	vec4 v = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	// anda um terço do tamanho para a câmera, sem sair do lugar na tela: senão o chão corta o tufo numa linha reta
	float perto = 1.0 - min(abs(VERTEX.x) * 2.0 * tam * 0.34 / length(v.xyz), 0.4);
	VERTEX = (v.xyz + vec3(VERTEX.xy * tam, 0.0)) * perto;
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 g = vec2(v_uv.x * v_giro.x - v_uv.y * v_giro.y, v_uv.x * v_giro.y + v_uv.y * v_giro.x);
	vec2 uv = g * 0.36 + v_i.y * 7.0;
	float n = texture(ruidos, uv + vec2(0.0, v_i.x * 0.1)).b;
	float n2 = texture(ruidos, uv * 2.4 - vec2(v_i.x * 0.16, 0.0)).b;
	float d = length(v_uv) * 2.0;
	// contorno em gomos, não um disco
	float massa = 1.0 - smoothstep(0.1, 0.98, d + (n - 0.5) * 0.85 + (n2 - 0.5) * 0.3);
	massa *= 1.0 - smoothstep(0.64, 0.95, d);
	float corte = 0.05 + 0.75 * v_i.x * v_i.x;
	float e = 0.03;
	vec2 rel = vec2(n - texture(ruidos, uv + vec2(e, v_i.x * 0.1)).b, n - texture(ruidos, uv + vec2(0.0, e + v_i.x * 0.1)).b) * 2.0;
	rel = vec2(rel.x * v_giro.x + rel.y * v_giro.y, -rel.x * v_giro.y + rel.y * v_giro.x);
	NORMAL = normalize(vec3(v_uv * vec2(1.8, -1.8) + rel, 0.7));
	vec3 c = COLOR.rgb * tinta.rgb;
	ALBEDO = c * (0.72 + 0.6 * n2);
	// o pé do rolo novo pega a luz do fogo; o resto só o bastante para ler no escuro
	float quente = brasa * (1.0 - smoothstep(0.0, 0.34, v_i.x)) * smoothstep(-0.15, 0.5, v_uv.y + (n - 0.5) * 0.5);
	EMISSION = c * (0.03 + 0.05 * n2) + vec3(1.0, 0.22, 0.03) * quente;
	ALPHA = smoothstep(corte, corte + 0.55, massa * (0.5 + 0.75 * n2)) * COLOR.a * tinta.a;
}
