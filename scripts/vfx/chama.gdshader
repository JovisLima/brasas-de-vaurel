// Fogo que pega num corpo: línguas soltas que nascem em volta dele, sobem, se rasgam do pé para a ponta e renascem em
// outro ponto. Entre uma e outra sobra vão: não tampa o corpo nem as pedras do golpe. Só visual.
// INSTANCE_CUSTOM = (fase 0–1, sorteio, altura da língua em m, segundos de cada vida). Uso: vfx_malhas.linguas.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float dura = 2.0;
uniform float brilho = 1.0;
uniform float corpo = 0.85;      // o quanto cobre (alfa)
uniform float puxa = 0.6;        // m: desenha como se estivesse mais perto da câmera, para o corpo não cortar a língua
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying vec2 v_i;   // idade 0–1 desta vida, sorteio dela

void vertex() {
	float conta = t / INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.x;
	float k = fract(conta);
	float s = acaso(INSTANCE_CUSTOM.y * 7.0 + floor(conta));
	v_i = vec2(k, s);
	// acende depressa no começo; no fim as línguas vão ficando menores
	float vivo = smoothstep(0.0, 0.12, t) * smoothstep(0.0, 0.35, dura - t);
	float alto = INSTANCE_CUSTOM.z * mix(0.7, 1.25, s) * mix(0.45, 1.0, sai(k * 2.2)) * vivo;
	vec3 pe = MODEL_MATRIX[3].xyz;
	vec3 olha = CAMERA_POSITION_WORLD - pe;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), olha + vec3(0.0001, 0.0, 0.0)));
	pe += lado * (s - 0.5) * INSTANCE_CUSTOM.z * 0.5;
	pe.y += INSTANCE_CUSTOM.z * (0.7 * k * k + 0.1 * k);
	vec3 p = pe + lado * VERTEX.x * alto * 0.72 + vec3(0.0, (VERTEX.y + 0.42) * alto, 0.0);
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(v * (1.0 - puxa / length(v)), 1.0);
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float k = v_i.x;
	vec2 meu = vec2(v_i.y * 7.31, v_i.y * 3.77);
	// a língua se entorta em S e a dobra sobe com ela
	x += (texture(ruidos, meu + vec2(0.13, y * 0.2 - t * 0.5)).g - 0.5) * 1.5 * smoothstep(0.0, 0.8, y);
	float n = texture(ruidos, meu + vec2(x * 0.17, y * 0.2 - t * 0.7)).g * 0.6 + texture(ruidos, meu * 1.7 + vec2(x * 0.33, y * 0.4 - t * 1.1)).b * 0.4;
	float largura = 0.78 * smoothstep(-0.1, 0.24, y) * pow(clamp(1.02 - y, 0.0, 1.0), 0.8);
	float c = 1.0 - abs(x) / max(largura, 0.02);
	// o ruído come a ponta; com a idade come do pé para cima, e a língua se solta do corpo
	float q = c * 0.85 + 0.42 - n * (0.2 + 0.85 * y) - smoothstep(0.45, 1.0, k) * (1.3 - 0.7 * y);
	float a = smoothstep(0.0, 0.1, q) * smoothstep(0.0, 0.1, y) * smoothstep(0.0, 0.08, k) * smoothstep(0.5, 0.42, abs(UV.x - 0.5));
	// veios mais frios correm por dentro da língua
	float quente = q * (1.3 - 0.75 * y) * (1.0 - 0.6 * k) + (0.5 - n) * 0.35;
	float miolo = smoothstep(0.6, 0.9, quente);
	vec3 cor = mix(mix(cor_borda, cor_luz, smoothstep(0.0, 0.42, quente)), cor_miolo, miolo);
	ALBEDO = cor * a * (corpo + (0.1 + 0.9 * miolo) * brilho * smoothstep(0.2, 0.6, quente));
	ALPHA = a * corpo;
}
