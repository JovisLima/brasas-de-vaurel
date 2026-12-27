// Corpo de luz de uma malha fechada (sino, casco): beira acesa, miolo escuro que lê de dia, faixas gravadas e rasgos de
// luz quando some. Só visual. UV.x em volta, UV.y do pé ao alto. Uso: vfx_cortes.sino e quem tiver uma malha própria.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float nasce = 0.18;     // s aparecendo, do pé para o alto
uniform float segura = 0.8;
uniform float some = 0.5;
uniform float corpo = 0.55;     // quanto o miolo escuro cobre
uniform float brilho = 1.0;
uniform float bate = 0.0;       // 0–1: clarão da batida (o código acende)
uniform vec4 faixas = vec4(0.09, 0.2, 0.62, 0.7);  // alturas (UV.y) das linhas gravadas
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.7, 0.3);
uniform vec3 cor_borda : source_color = vec3(0.2, 0.1, 0.05);

void fragment() {
	float v = UV.y;
	float olha = abs(dot(normalize(NORMAL), VIEW));
	float beira = pow(1.0 - clamp(olha, 0.0, 1.0), 2.4);
	float nuvem = texture(ruidos, vec2(UV.x * 2.0 + semente, v * 0.7 - t * 0.25)).b;
	float risco = texture(ruidos, vec2(UV.x * 3.0 + semente, v * 0.5 - t * 0.5)).r;
	float w = max(fwidth(v) * 1.2, 0.008);
	vec4 g = 1.0 - smoothstep(vec4(w), vec4(w * 2.4), abs(vec4(v) - faixas));
	float gravado = max(max(g.x, g.y), max(g.z, g.w)) * 0.75;
	gravado = max(gravado, 1.0 - smoothstep(0.0, 0.035 + w, v));
	float luz = clamp(beira * (0.7 + 0.5 * risco) + gravado * (0.45 + 0.5 * risco) + bate * (0.35 + 0.5 * risco), 0.0, 1.4);
	float quente = smoothstep(0.75, 1.2, luz);
	float sobe = smoothstep(0.0, 1.0, t / nasce * 1.3 - v);
	float morre = clamp((t - nasce - segura) / some, 0.0, 1.0);
	float corte = morre * 1.35 - 0.2;
	float n = nuvem * 0.75 + risco * 0.25;
	float vivo = smoothstep(corte - 0.05, corte + 0.05, n) * sobe;
	float brasa = smoothstep(corte + 0.2, corte + 0.02, n) * step(0.001, morre);
	luz = max(luz, brasa);
	vec3 cor = mix(cor_borda, cor_luz, smoothstep(0.05, 0.6, luz));
	cor = mix(cor, cor_miolo, max(quente, brasa * 0.7));
	float cobre = clamp(corpo * (0.55 + 0.6 * nuvem) * (0.45 + 0.75 * luz) + luz * 0.45, 0.0, 1.0) * vivo;
	ALBEDO = cor * (cobre + vivo * brilho * (0.25 * luz + 1.1 * quente));
	ALPHA = cobre;
}
