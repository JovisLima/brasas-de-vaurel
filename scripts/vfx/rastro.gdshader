// Fita que fica no caminho de uma mão, garra ou projétil: riscos que esgarçam com a idade. Só visual.
// UV.x idade (0 agora, 1 sumindo), UV.y de dentro para a ponta. Uso: vfx_malhas.rastro.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float brilho = 1.0;
uniform float corpo = 0.6;
uniform float forca = 1.0;      // 0–1: acende e apaga a fita toda
uniform float semente = 0.0;
uniform vec2 riscos = vec2(0.8, 1.2);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

void fragment() {
	float r = texture(ruidos, vec2(UV.y * riscos.y + semente, UV.x * riscos.x * 0.4 - TIME * 0.35)).r;
	float g = texture(ruidos, vec2(UV.y * riscos.y * 0.6 + semente * 3.0, UV.x * riscos.x * 0.25 - TIME * 0.2)).g;
	float idade = UV.x;
	// as duas beiras se desfazem em fiapos: de lado, a fita nunca é uma tira reta
	float lado = smoothstep(0.0, 0.5, UV.y + (r - 0.5) * 0.45) * (1.0 - smoothstep(0.72, 1.0, UV.y + (0.5 - g) * 0.4));
	float vivo = smoothstep(idade * 1.1 - 0.1, idade * 1.1 + 0.25, r * 0.6 + g * 0.4);
	float a = lado * vivo * (1.0 - smoothstep(0.7, 1.0, idade)) * smoothstep(0.0, 0.04, idade) * forca;
	float quente = (0.35 + 0.65 * UV.y) * (1.0 - idade) * (0.6 + 0.6 * r);
	float m = smoothstep(0.7, 1.05, quente);
	vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.1, 0.55, quente));
	cor = mix(cor, cor_miolo, m);
	float cobre = a * corpo * (1.0 - m * 0.8);
	ALBEDO = cor * (cobre + a * (0.4 + 1.4 * m) * brilho * smoothstep(0.05, 0.4, quente));
	ALPHA = clamp(cobre, 0.0, 1.0);
}
