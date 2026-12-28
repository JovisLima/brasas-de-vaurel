// O chão acende na cor do golpe: mancha de luz larga, sem lâmpada, com riscos que correm para fora. Só visual.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform vec2 meio = vec2(5.0, 5.0);  // meio-tamanho (m)
uniform float sobe = 0.05;           // s até o auge
uniform float dura = 0.5;            // s até apagar
uniform float brilho = 1.0;
uniform float escurece = 0.0;        // 0–1: queima o chão por baixo (deixa a cor ler de dia)
uniform float tinge = 0.0;           // 0–1: pinta o chão em vez de somar luz (de dia a soma estoura em branco)
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.1, 0.03);

varying vec3 v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.055;
	v_m = m;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	float volta = atan(p.y, p.x) / 6.28318;
	float risco = em_volta(vec2(volta * 4.0 + semente, d * 0.35 - t * 0.5), d, fwidth(d), vec2(4.0, 0.35)).g;
	float grao = texture(ruidos, v_m.xz * 0.21).b;
	float auge = clamp(t / sobe, 0.0, 1.0) * (1.0 - smoothstep(sobe, dura, t));
	float cai = 1.0 - smoothstep(0.0, 1.0, d);
	float luz = cai * cai * mix(0.55 + 0.7 * risco, 0.72 + 0.36 * risco, tinge) * (0.75 + 0.5 * grao);
	float quente = smoothstep(0.55, 1.0, luz * auge * 1.15);
	vec3 cor = mix(cor_luz, cor_miolo, quente);
	float some = 1.0 - smoothstep(dura * 0.6, dura * 1.6, t);
	// os riscos passam da roda: apagam antes da beira do quadro, que os cortaria em linha reta
	float escuro = escurece * smoothstep(0.02, 0.5, cai + (risco - 0.5) * 0.4) * (1.0 - smoothstep(0.72, 1.0, d)) * some * 0.7;
	float pinta = min(tinge * luz * auge * 0.75, 0.8);
	ALBEDO = cor * luz * auge * brilho * 0.8 * (1.0 - 0.75 * tinge) + cor_borda * 0.35 * escuro + cor_luz * pinta;
	ALPHA = clamp(escuro + pinta, 0.0, 1.0);
}
