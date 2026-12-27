// Chama viva num quadro só, que fica em pé e vira para a câmera. É a labareda dos golpes de fogo (vfx/chama.gdshader)
// posta em braseiro, tocha, fogueira, forja e incêndio: um pé gordo quase branco e línguas em ponta que nascem nele, se
// entortam subindo, se soltam e somem, com a beira cor de vinho para aparecer contra o chão claro do dia.
// Uma malha e um material para todas (Fx.fogo, fogo_no_mapa.gd): cada chama se sorteia pela posição, sem variável por
// instância (o limite delas já é usado pelos inimigos).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos.png: G riscos largos, B nuvem
uniform float forca = 1.3;
// fogo de outra cor (fogueira azulada da Geleira): troca 1 = pinta a chama com a tinta
uniform vec3 tinta : source_color = vec3(1.0);
uniform float troca = 0.0;

varying flat float fase;
varying flat float ritmo;

float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}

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
	float cresce = 1.0 + 0.09 * sin(t * 5.1) + 0.06 * sin(t * 8.7 + 1.3);
	float bal = (sin(t * 1.9) * 0.1 + sin(t * 3.7) * 0.05) * VERTEX.y * VERTEX.y * sy;
	vec3 mundo = centro + lado * (VERTEX.x * sx * 1.6 + bal) + vec3(0.0, 1.0, 0.0) * VERTEX.y * sy * 1.6 * cresce;
	VERTEX = (VIEW_MATRIX * vec4(mundo, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME * ritmo;
	vec2 meu = vec2(fase * 7.31, fase * 3.77);
	// a chama inteira se entorta em S, e a dobra sobe com ela
	float dobra = texture(ruidos, meu + vec2(0.13, y * 0.24 - t * 0.42)).g - 0.5;
	x += dobra * 1.0 * smoothstep(0.12, 0.95, y);
	float n = texture(ruidos, meu + vec2(x * 0.16, y * 0.2 - t * 0.62)).g * 0.6 + texture(ruidos, meu * 1.7 + vec2(x * 0.3, y * 0.42 - t * 1.0)).b * 0.4;
	// o pé: sempre aceso, largo e baixo
	float yp = y / 0.62;
	float larg = 0.5 * smoothstep(-0.2, 0.22, yp) * pow(clamp(1.02 - yp, 0.0, 1.0), 0.85);
	float q = (1.0 - abs(x) / max(larg, 0.02)) * 0.85 + 0.4 - n * (0.16 + 0.8 * yp);
	q = min(q, (1.0 - yp) * 2.2);
	// três línguas, uma sempre nascendo, uma cheia e uma se soltando
	for (int i = 0; i < 3; i++) {
		float conta = t * (1.0 + 0.13 * float(i)) + float(i) * 0.333 + fase * 9.0;
		float k = fract(conta);
		float s = acaso(floor(conta) * 3.1 + float(i) * 7.7 + fase * 13.0);
		float s2 = acaso(s * 57.0 + float(i));
		float cresce = 1.0 - pow(1.0 - min(k * 2.0, 1.0), 3.0);
		float alto = mix(0.62, 1.0, s) * mix(0.45, 1.0, cresce);
		float yl = (y - 0.2 * k * k) / alto;
		// nascem espalhadas no pé e se juntam para o meio
		float xl = x - (s2 - 0.5) * 0.78 * (1.0 - 0.55 * y);
		float l = 0.34 * mix(0.8, 1.15, s) * smoothstep(-0.12, 0.26, yl) * pow(clamp(1.02 - yl, 0.0, 1.0), 0.9);
		float c = 1.0 - abs(xl) / max(l, 0.015);
		// o ruído come a ponta; com a idade come do pé para cima, e a língua se solta
		float ql = c * 0.8 + 0.42 - n * (0.16 + 0.74 * yl) - smoothstep(0.5, 1.0, k) * (1.35 - 0.75 * yl);
		q = max(q, min(ql, (1.0 - yl) * 2.4));
	}
	float a = smoothstep(0.0, 0.09, q) * smoothstep(0.0, 0.1, y + (n - 0.5) * 0.08) * smoothstep(1.0, 0.86, abs(UV.x - 0.5) * 2.0);
	// degraus de tinta: vinho, laranja, âmbar e o miolo claro só embaixo
	float k = q * (1.22 - 0.72 * y) + (0.5 - n) * 0.22;
	vec3 borda = mix(vec3(0.17, 0.012, 0.004), tinta * 0.09, troca);
	vec3 viva = mix(vec3(0.96, 0.17, 0.01), tinta * 0.8, troca);
	vec3 ambar = mix(vec3(1.0, 0.4, 0.045), mix(tinta, vec3(1.0), 0.22), troca);
	vec3 miolo = mix(vec3(1.0, 0.8, 0.42), mix(tinta, vec3(1.0), 0.78), troca);
	vec3 c = mix(borda, viva, smoothstep(0.03, 0.22, k));
	c = mix(c, ambar, smoothstep(0.36, 0.56, k));
	c = mix(c, miolo, smoothstep(0.84, 1.06, k) * smoothstep(0.5, 0.14, y));
	ALBEDO = c * a * forca;
	ALPHA = a * 0.95;
}
