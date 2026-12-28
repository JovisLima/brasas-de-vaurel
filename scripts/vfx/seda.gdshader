// Fiapo de seda solto no ar (bichos.rastro "fio": o Tecelãozinho): fita fina que ondula, virada para a câmera, com um brilho
// que corre por ela e a beira escura para ler no capim claro. Só visual. Partícula: COLOR cor e alfa; UV.y ao longo do fio.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float comprido = 0.5;  // m
uniform float larg = 0.014;    // meia largura (m), com a beira escura
varying float v_s;

vec3 no_fio(vec3 centro, vec3 rumo, float u, float f, float esc) {
	vec3 onda = vec3(sin(f + u * 5.0), 0.8 * sin(f * 0.8 + u * 6.5 + 1.0), cos(f * 0.9 + u * 4.0));
	return centro + (rumo * (u - 0.5) * comprido + onda * 0.075) * esc;
}

void vertex() {
	float s = fract(sin(float(INSTANCE_ID) * 12.9898 + 4.1) * 43758.5453);
	float esc = length(MODEL_MATRIX[1].xyz);
	float a = s * 6.283 + TIME * (s - 0.5) * 0.8;
	vec3 rumo = normalize(vec3(cos(a), s - 0.35, sin(a)));
	float f = TIME * 1.7 + s * 40.0;
	vec3 centro = MODEL_MATRIX[3].xyz;
	vec3 p = no_fio(centro, rumo, UV.y, f, esc);
	vec3 tg = no_fio(centro, rumo, UV.y + 0.03, f, esc) - no_fio(centro, rumo, UV.y - 0.03, f, esc);
	vec3 olho = CAMERA_POSITION_WORLD - p;
	vec3 lado = cross(tg, olho);
	lado /= max(length(lado), 1e-5);
	// de longe não fica mais fino que um ponto e meio na tela
	float w = max(larg * esc, length(olho) * 1.5 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y)) * step(0.01, COLOR.a);
	VERTEX = (VIEW_MATRIX * vec4(p + lado * (UV.x * 2.0 - 1.0) * w, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	v_s = s;
}

void fragment() {
	float v = abs(UV.x * 2.0 - 1.0);
	float pontas = smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y) * COLOR.a;
	float fio = (1.0 - smoothstep(0.25, 0.6, v)) * pontas;
	float beira = (1.0 - smoothstep(0.4, 1.0, v)) * pontas;
	float corre = pow(0.5 + 0.5 * sin(UV.y * 5.0 - TIME * 3.2 + v_s * 20.0), 5.0);
	ALBEDO = mix(COLOR.rgb, vec3(1.0), 0.25 + 0.55 * corre) * fio * (0.75 + 0.8 * corre);
	ALPHA = max(fio * 0.85, beira * 0.4);
}
