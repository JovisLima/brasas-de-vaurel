// Rasgo no ar: uma fresta alta que alguém abre com as mãos, preta por dentro, com um fio frio na beira. Vira para a câmera só
// no eixo em pé. Só visual. Uso: vfx_tinta.rasgo (_quadro: UV 0 a 1, v = 0 em cima).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

const float FOLGA = 1.12;           // ao abrir, a fresta passa da largura e volta: o quadro tem sobra para não a cortar

uniform vec2 tam = vec2(4.0, 7.0);  // m
uniform float abre = 0.22;
uniform float dura = 1.1;
uniform float fecha = 0.35;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_borda : source_color = vec3(0.01, 0.008, 0.02);
uniform vec3 cor_media : source_color = vec3(0.13, 0.1, 0.22);
uniform vec3 cor_luz : source_color = vec3(0.55, 0.42, 0.95);
uniform vec3 cor_miolo : source_color = vec3(0.93, 0.9, 1.0);

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	vec3 olho = CAMERA_POSITION_WORLD - no;
	vec3 lado = normalize(vec3(olho.z, 0.0, -olho.x));
	vec3 p = no + lado * (UV.x - 0.5) * tam.x * FOLGA + vec3(0.0, (1.0 - UV.y) * tam.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 q = vec2((UV.x * 2.0 - 1.0) * FOLGA, 1.0 - UV.y);
	float vao = mola(t / abre) * (1.0 - smoothstep(dura, dura + fecha, t));
	// amêndoa torta, de pontas finas, mais larga embaixo
	float eixo = 0.2 * sin(q.y * 3.4 + semente * 6.0) + 0.05 * sin(q.y * 9.0 + semente * 9.0);
	float forma = pow(max(0.0, sin(PI * clamp(pow(q.y, 0.85), 0.0, 1.0))), 0.95) * 0.7;
	float lado_ = sign(q.x - eixo);
	float onda = 0.5 + 0.24 * sin(q.y * 8.0 + lado_ * 2.0 + semente * 9.0 + t * 1.3) + 0.16 * sin(q.y * 17.0 - lado_ + semente * 5.0 - t * 1.9);
	float meia = forma * vao * (0.8 + 0.28 * onda);
	float d = abs(q.x - eixo) - meia;
	float w = fwidth(d) + 0.006;
	float dentro_ = (1.0 - smoothstep(-w, w, d)) * step(0.001, forma * vao);
	// por dentro: a noite de lá gira devagar
	vec2 g = vec2(q.x - eixo, q.y - 0.45);
	float n1 = texture(ruidos, g * vec2(0.22, 0.4) + vec2(t * 0.03, -t * 0.07) + semente).b;
	float n2 = texture(ruidos, g * vec2(0.5, 0.35) - vec2(t * 0.05, t * 0.02)).a;
	vec3 fundo = mix(cor_borda, cor_media * 0.85, smoothstep(0.45, 0.8, n1)) + cor_luz * 0.1 * smoothstep(0.7, 0.95, n2 + 0.2 * n1);
	float novo = exp(-t * 4.0);
	// a luz fria escorre da beira para dentro, em cerdas compridas; mais de um lado do que do outro
	float cerda = texture(ruidos, vec2((q.x - eixo) * 0.22 + semente, q.y * 0.12 - t * 0.05)).r;
	float perto = dentro_ * exp(min(0.0, d) * 8.0) * smoothstep(0.35, 0.75, cerda) * (0.35 + 0.65 * step(0.0, lado_));
	float risca = (1.0 - smoothstep(0.0, 0.03, abs(d + 0.016))) * (0.3 + 0.7 * novo) * (0.3 + 0.7 * step(0.0, lado_)) * smoothstep(0.3, 0.55, onda + 0.2 * cerda);
	float cobre = dentro_ * 0.98 * min(1.0, vao * 4.0);
	ALBEDO = fundo * cobre + (cor_luz * perto * 0.5 + mix(cor_luz, cor_miolo, 0.2 + 0.6 * novo) * risca * 0.8) * smoothstep(0.02, 0.2, forma) * min(1.0, vao * 3.0) * brilho;
	ALPHA = clamp(cobre, 0.0, 1.0);
}
