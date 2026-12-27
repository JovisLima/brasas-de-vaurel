// Poça de brasa que fica no chão de um acampamento (vfx_mundo/festa.gd, poca_viva): casca escura que racha e respira. A beira
// é torta e chamusca a terra em volta. Acompanha o relevo e recebe a luz da cena. Anda pelo TIME: não tem hora para acabar.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 1.2;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.92, 0.7);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.45, 0.1);
uniform vec3 cor_borda : source_color = vec3(0.3, 0.06, 0.02);

varying vec3 v_m;
varying vec2 v_p;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.z) * raio * 1.5;
	v_p = VERTEX.xz;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(m.xz, no.y) - no.y + 0.05;
	v_m = m;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	float r = length(v_p) / raio;
	vec4 g = texture(ruidos, v_m.xz * 0.21 + semente);
	float beira = r + (g.b - 0.5) * 0.55;
	float dentro_ = smoothstep(1.02, 0.95, beira);
	float volta = smoothstep(1.42, 0.98, beira) * (1.0 - dentro_);
	vec4 g2 = texture(ruidos, v_m.xz * 0.55 + semente * 2.0 + vec2(0.0, TIME * 0.004));
	float miolo = smoothstep(1.0, 0.15, beira);
	float racha = max(smoothstep(0.52, 0.8, g.a), 0.75 * smoothstep(0.58, 0.85, g2.a));
	float respira = 0.72 + 0.28 * sin(TIME * 1.15 + g.b * 11.0 + semente * 30.0);
	float calor = (racha * (0.3 + 0.85 * miolo) + miolo * miolo * 0.55 * g2.b) * respira * dentro_;
	vec3 c = mix(vec3(0.02, 0.016, 0.014), vec3(0.085, 0.06, 0.05), g2.b);
	vec3 luz = mix(cor_borda, cor_luz, smoothstep(0.12, 0.5, calor));
	luz = mix(luz, cor_miolo, smoothstep(0.75, 1.15, calor)) * calor * 1.25;
	// a terra em volta: chamuscada, com a luz da brasa por cima
	c = mix(c, vec3(0.05, 0.04, 0.035), volta);
	luz += cor_luz * volta * 0.16 * respira;
	ALBEDO = c;
	EMISSION = luz * brilho;
	ROUGHNESS = 1.0;
	ALPHA = max(dentro_, volta * 0.72);
}
