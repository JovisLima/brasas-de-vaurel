// Estrela de quatro pontas na ponta da arma (e no acerto): abre num quadro, gira pouco e fecha. Sempre de frente para
// a câmera e puxada um palmo para ela, para não sumir dentro da lâmina. `cheia` é a estrela pintada, de ouro
// fosco, para o que fica segundos na tela (tontura). Só visual. Uso: vfx_cortes.estrela.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float tam = 1.0;        // m, da ponta ao meio
uniform float abre = 0.05;
uniform float dura = 0.2;
uniform float giro = 0.0;
uniform float comprida = 1.0;   // >1 estica a linha deitada (clarão de lente)
uniform float brilho = 1.0;
uniform bool cheia = false;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

void vertex() {
	float k = clamp(t / dura, 0.0, 1.0);
	float fecha = cheia ? 1.0 - smoothstep(0.85, 1.0, k) : 1.0 - 0.55 * k * k;
	float e = tam * mix(0.35, 1.0, sai(t / abre)) * fecha;
	float a = giro + k * 0.35;
	vec2 p = VERTEX.xy * 2.0 * e;
	p = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
	vec4 centro = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	centro.xyz += normalize(-centro.xyz) * 0.35;
	POSITION = PROJECTION_MATRIX * vec4(centro.xy + p, centro.z, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (cheia) {
		vec2 q = abs(p);
		q = q.x > q.y ? q : q.yx;
		float lado = 1.0 - sqrt(min(q.x, 1.0));
		float d = q.y - lado * lado;  // < 0 dentro da estrela
		float px = max(fwidth(p.x), fwidth(p.y));
		float corpo = 1.0 - smoothstep(-px, px, d);
		// ouro que clareia no meio e escurece macio até a beira
		vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.02, -0.12, d));
		ALBEDO = mix(cor, cor_miolo, smoothstep(0.24, 0.02, r) * 0.85) * brilho * corpo;
		ALPHA = corpo;
	} else {
		float some = 1.0 - smoothstep(0.35, 1.0, t / dura);
		// braços finos nos eixos, com bolinha no meio
		float bx = exp(-abs(p.y) * 34.0) * pow(max(0.0, 1.0 - abs(p.x) / comprida), 2.2);
		float by = exp(-abs(p.x) * 34.0) * pow(max(0.0, 1.0 - abs(p.y)), 2.2);
		float bola = exp(-r * r * 26.0);
		float halo = pow(max(0.0, 1.0 - r), 3.0) * 0.4;
		float l = max(max(bx, by), bola) + halo;
		float m = smoothstep(0.55, 0.95, max(max(bx, by), bola));
		vec3 cor = mix(cor_luz, cor_miolo, m);
		float escuro = smoothstep(0.03, 0.4, l) * 0.35;
		ALBEDO = (cor * l * (0.8 + 1.6 * m) * brilho + cor_borda * escuro * 0.4) * some;
		ALPHA = clamp(escuro * some, 0.0, 1.0);
	}
}
