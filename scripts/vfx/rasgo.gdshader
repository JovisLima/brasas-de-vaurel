// Rasgo no ar: uma fresta alta que alguém abre com as mãos, preta por dentro, de beira esgarçada e fria. Vira para a câmera só
// no eixo em pé. Só visual. Uso: vfx_tinta.rasgo (_quadro: UV 0 a 1, v = 0 em cima).
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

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
	vec3 p = no + lado * (UV.x - 0.5) * tam.x + vec3(0.0, (1.0 - UV.y) * tam.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
	float vao = mola(t / abre) * (1.0 - smoothstep(dura, dura + fecha, t));
	// amêndoa torta, mais larga embaixo
	float eixo = 0.16 * sin(q.y * 4.2 + semente * 6.0) + 0.06 * sin(q.y * 11.0 + semente * 9.0);
	float forma = pow(max(0.0, sin(PI * clamp(q.y * 0.94 + 0.03, 0.0, 1.0))), 0.7) * mix(0.62, 0.4, q.y);
	float nervo = texture(ruidos, vec2(q.y * 0.35 + semente, sign(q.x - eixo) * 0.25)).g;
	float fio = texture(ruidos, vec2(q.y * 0.9 + semente, sign(q.x - eixo) * 0.31 + 0.2)).r;
	float meia = forma * vao * (0.72 + 0.55 * nervo) + (fio - 0.5) * 0.09 * forma * min(1.0, vao * 3.0);
	float d = abs(q.x - eixo) - meia;
	float w = fwidth(d) + 0.006;
	float dentro_ = (1.0 - smoothstep(-w, w, d)) * step(0.001, forma * vao);
	// por dentro: a noite de lá gira devagar
	vec2 g = vec2(q.x - eixo, q.y - 0.45);
	float n1 = texture(ruidos, g * vec2(0.22, 0.4) + vec2(t * 0.03, -t * 0.07) + semente).b;
	float n2 = texture(ruidos, g * vec2(0.5, 0.35) - vec2(t * 0.05, t * 0.02)).a;
	vec3 fundo = mix(cor_borda, cor_media * 0.85, smoothstep(0.45, 0.8, n1)) + cor_luz * 0.22 * smoothstep(0.7, 0.95, n2 + 0.2 * n1);
	float perto = 1.0 - smoothstep(0.0, 0.085, abs(d + 0.012));
	float novo = exp(-t * 4.0);
	// esgarçado do lado de fora: cerdas de tinta que saem da beira
	float franja = (1.0 - smoothstep(0.0, 0.3, d)) * step(0.0, d) * step(0.001, vao);
	float cerda = texture(ruidos, vec2(q.y * 1.4 + semente * 2.0, q.x * 0.12)).r;
	float tinta = franja * smoothstep(0.52, 0.72, cerda + 0.25 * (1.0 - smoothstep(0.0, 0.3, d)));
	float cobre = max(dentro_ * 0.97, tinta * 0.85) * min(1.0, vao * 4.0);
	vec3 cor = mix(cor_borda, fundo, dentro_);
	ALBEDO = cor * cobre + mix(cor_luz, cor_miolo, 0.35 + 0.5 * novo) * perto * (0.55 + 1.2 * novo) * smoothstep(0.02, 0.2, forma) * min(1.0, vao * 3.0) * brilho * (0.5 + 0.7 * fio);
	ALPHA = clamp(cobre, 0.0, 1.0);
}
