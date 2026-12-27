// Redemoinho de luz no chão, de onde a montaria nasce e por onde ela vai embora: fios claros que correm em espiral para o
// meio, com a sombra da própria cor por baixo e o chão aparecendo entre eles. Abre da beira para o meio e, no fim, encolhe
// para dentro. Só visual. UV 0–1 na grade do vfx_malhas. Uso: vfx_mundo/bichos.gd.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 1.6;     // m
uniform float bracos = 6.0;   // par, para o sorteio fechar a volta
uniform float torce = 1.9;    // quanto os fios se enrolam
uniform float voltas = 0.7;   // por segundo
uniform float abre = 0.18;
uniform float segura = 0.35;
uniform float some = 0.4;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.95, 0.85);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.6, 0.25);
uniform vec3 cor_borda : source_color = vec3(0.25, 0.1, 0.05);

const float VOLTA = 6.28318;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.z) * raio * 1.12;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.09;
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.12;
	float r = length(p);
	float passo = fwidth(r);
	float le = log(r + 0.09);
	float s = atan(p.x, p.y) / VOLTA * bracos + torce * le + t * voltas * bracos * 0.5;
	vec4 n = em_volta(vec2(s * 0.5, le * 0.5 + semente - t * 0.35), r, passo, vec2(bracos * 0.5, 1.0));
	float onda = 0.5 + 0.5 * cos(s * VOLTA + n.b * 3.4);
	float massa = onda * 0.62 + n.b * 0.3 + n.r * 0.28;
	// abre da beira para o meio; no fim a beira corre para dentro
	float fim = clamp((t - abre - segura) / some, 0.0, 1.0);
	float grao = texture(ruidos, p * 0.5 + semente).b;
	float fora = 1.0 - fim * fim * 0.85 - 0.2 * grao;
	float dentro = 1.0 - smoothstep(fora - 0.22, fora, r);
	float abriu = 1.15 - sai(t / abre) * 1.25;
	dentro *= smoothstep(abriu - 0.05, abriu + 0.1, r + 0.12 * grao);
	// longe do meio o fio é fino; perto dele todos se juntam numa poça de luz
	float junto = smoothstep(0.42, 0.05, r);
	float corte = mix(0.62, 0.34, junto) + fim * 0.4;
	float fio = smoothstep(corte, corte + 0.2, massa);
	float sombra = smoothstep(corte - 0.26, corte + 0.02, massa);
	float quente = smoothstep(corte + 0.26, corte + 0.5, massa + junto * 0.12);
	vec3 cor = mix(cor_borda, cor_luz, fio);
	cor = mix(cor, cor_miolo, quente * 0.75);
	float a = dentro * max(sombra * 0.6, fio * 0.92) * (1.0 - fim * fim * 0.6);
	ALBEDO = cor * a * (1.0 + brilho * 0.7 * quente);
	ALPHA = a * (1.0 - 0.35 * quente);
}
