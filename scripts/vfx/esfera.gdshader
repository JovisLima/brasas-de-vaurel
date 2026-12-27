// Orbe elemental solto no ar: quadro virado para a câmera. Raio: miolo branco com filetes que trocam de lugar e auréola
// escura. Sombra: bola preta com chama roxa em volta. Só visual. Uso: vfx_elementos.orbe.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform int elemento = 3;
uniform float forca = 1.0;
uniform float semente = 0.0;
uniform float brilho = 1.0;
uniform vec3 cor_miolo : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(0.62, 0.72, 1.0);
uniform vec3 cor_borda : source_color = vec3(0.12, 0.12, 0.34);
uniform vec3 cor_acento : source_color = vec3(1.0, 0.88, 0.4);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318;
	float h = TIME + semente * 9.0;
	if (elemento == 5) {
		float n = texture(ruidos, vec2(a * 2.0 + semente, r * 0.45 - h * 0.45)).b;
		float g = texture(ruidos, vec2(a * 3.0 - semente, r * 0.3 - h * 0.7)).g;
		// caveira de fumaça: miolo preto, língua de chama negra subindo e só a beira acesa
		vec2 q = vec2(p.x, p.y + 0.1);
		float rq = length(q * vec2(1.0, q.y < 0.0 ? 0.72 : 1.0));
		float d = 0.44 + (n - 0.5) * 0.5 + (g - 0.5) * 0.35 - rq;
		float chama = smoothstep(0.0, 0.16, d) * (1.0 - smoothstep(0.8, 1.0, r));
		float beira = smoothstep(0.0, 0.07, d) * (1.0 - smoothstep(0.07, 0.24, d));
		vec3 cor = mix(cor_luz, cor_acento, smoothstep(0.45, 0.75, g)) * beira * 0.85;
		// dois olhos
		float olhos = exp(-dot(p - vec2(-0.13, -0.03), p - vec2(-0.13, -0.03)) * 190.0) + exp(-dot(p - vec2(0.13, -0.03), p - vec2(0.13, -0.03)) * 190.0);
		cor += mix(cor_acento, cor_miolo, 0.6) * olhos * 1.3;
		float cobre = chama * 0.95;
		ALBEDO = (cor * brilho + cor_borda * 0.3 * cobre * (0.4 + n)) * forca;
		ALPHA = clamp(cobre * forca, 0.0, 1.0);
	} else {
		float passo_t = floor(h * 18.0);
		float raios = 0.0;
		for (int i = 0; i < 3; i++) {
			float fi = float(i);
			float q = texture(ruidos, vec2(a + acaso(passo_t + fi * 7.0), r * 0.32 + acaso(passo_t * 1.7 + fi) )).a;
			raios = max(raios, smoothstep(0.84, 0.97, q));
		}
		float miolo = 1.0 - smoothstep(0.08, 0.2, r + 0.03 * sin(h * 23.0));
		float bola = exp(-r * r * 9.0);
		float dentro = 1.0 - smoothstep(0.55, 0.95, r);
		vec3 cor = cor_miolo * miolo * 1.8 + cor_luz * bola * 0.9 + mix(cor_luz, cor_miolo, 0.6) * raios * dentro * 1.5;
		cor += cor_acento * exp(-pow((r - 0.3) * 9.0, 2.0)) * 0.25;
		float escuro = exp(-r * r * 4.0) * (1.0 - smoothstep(0.7, 1.0, r)) * 0.75;
		ALBEDO = (cor * brilho + cor_borda * 0.45 * escuro) * forca;
		ALPHA = clamp((escuro + miolo * 0.5 + raios * dentro * 0.5) * forca, 0.0, 1.0);
	}
}
