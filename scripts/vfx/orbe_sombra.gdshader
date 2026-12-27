// Orbe profano, sempre de frente para a câmera. modo 0: núcleo escuro com três línguas de luz enroladas nele; modo 1:
// eclipse, disco preto com o fio de luz em volta e a coroa que arde. Só visual. Uso: scripts/magia_profana.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float tam = 1.0;      // m, metade do quadro
uniform int modo = 0;
uniform float vida = 1.0;     // 0–1, o código acende e apaga
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(0.95, 0.85, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.6, 0.25, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.12, 0.03, 0.22);

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 x = INV_VIEW_MATRIX[0].xyz;
	vec3 y = INV_VIEW_MATRIX[1].xyz;
	vec3 m = o + (x * VERTEX.x + y * VERTEX.y) * tam * 2.0 * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float passo = fwidth(r);
	float px = passo * 1.5;
	vec3 cor;
	float luz;
	float cobre;
	if (modo == 1) {
		float disco = 0.46;
		float fio = exp(-pow((r - disco) / 0.014, 2.0));
		// a coroa são línguas longas presas no disco, mais altas em três pontos
		float alto = 0.24 + 0.2 * em_volta(vec2(a / 6.28318 * 2.0, TIME * 0.09), r, passo, vec2(2.0, 0.0)).b + 0.1 * pow(0.5 + 0.5 * cos(a * 3.0 + TIME * 0.5), 6.0);
		float k = (r - disco) / alto;
		float lingua = em_volta(vec2(a / 6.28318 * 4.0, k * 0.22 - TIME * 0.55), r, passo, vec2(4.0, 0.7)).g;
		float coroa = step(disco, r) * smoothstep(1.0, 0.0, k) * smoothstep(0.18, 0.75, lingua * 1.15 + (1.0 - k) * 0.42);
		luz = fio * 1.5 + coroa * (1.1 - 0.55 * k);
		float dentro = 1.0 - smoothstep(disco - px, disco + px, r);
		cor = mix(mix(cor_borda, cor_luz, smoothstep(0.1, 0.7, luz)), cor_miolo, smoothstep(0.85, 1.3, luz));
		// dentro do sol preto a sombra roda devagar e acende um pouco perto da beira
		float funda = em_volta(vec2(a / 6.28318 * 2.0 + r * 1.6 - TIME * 0.12, r * 0.8 + TIME * 0.05), r, passo, vec2(2.0, 1.8)).b;
		float perto = smoothstep(0.12, disco, r);
		cor = mix(cor, cor_borda * 0.12 + cor_luz * 0.55 * perto * smoothstep(0.3, 0.75, funda), dentro * (1.0 - fio));
		cobre = clamp(dentro + coroa * 0.85 + fio, 0.0, 1.0);
		luz *= 1.0 - dentro * (1.0 - fio);
	} else {
		float gira = a + r * 5.5 - TIME * 7.0;
		float braco = pow(0.5 + 0.5 * cos(gira * 3.0), 2.2);
		float risco = em_volta(vec2(gira / 6.28318 * 2.0, r * 0.4), r, passo, vec2(2.0, 1.8)).r;
		float corpo = smoothstep(0.98, 0.5, r + 0.22 * (1.0 - braco));
		float nucleo = 1.0 - smoothstep(0.2, 0.3, r);
		float fio = exp(-pow((r - 0.3) / 0.045, 2.0));
		luz = corpo * braco * (0.55 + 0.75 * risco) + fio * 1.1;
		cor = mix(mix(cor_borda, cor_luz, smoothstep(0.08, 0.6, luz)), cor_miolo, smoothstep(0.8, 1.25, luz));
		cor = mix(cor, cor_borda * 0.2, nucleo * (1.0 - fio));
		cobre = clamp(corpo * (0.4 + 0.6 * braco) + nucleo + fio * 0.8, 0.0, 1.0);
		luz *= 1.0 - nucleo * (1.0 - fio);
	}
	cobre *= vida;
	ALBEDO = cor * (cobre + vida * brilho * smoothstep(0.7, 1.3, luz) * 1.3);
	ALPHA = cobre;
}
