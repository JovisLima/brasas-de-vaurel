// Poça que fica no chão de um acampamento (vfx_mundo/festa.gd, poca_viva): brasa coberta de casca escura que racha e
// respira, ou lodo grosso que borbulha devagar. A beira é torta e chamusca (ou molha) a terra em volta. Acompanha o relevo e
// recebe a luz da cena. Anda pelo TIME: não tem hora para acabar.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 1.2;
uniform float lodo = 0.0;    // 0 brasa, 1 lodo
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
	float torta = lodo < 0.5 ? g.b : textureLod(ruidos, v_m.xz * 0.21 + semente, 3.5).b;
	float beira = r + (torta - 0.5) * 0.55;
	float dentro_ = smoothstep(1.02, 0.95, beira);
	float volta = smoothstep(1.42, 0.98, beira) * (1.0 - dentro_);
	vec3 c;
	vec3 luz = vec3(0.0);
	float a;
	if (lodo < 0.5) {
		vec4 g2 = texture(ruidos, v_m.xz * 0.55 + semente * 2.0 + vec2(0.0, TIME * 0.004));
		float miolo = smoothstep(1.0, 0.15, beira);
		float racha = max(smoothstep(0.52, 0.8, g.a), 0.75 * smoothstep(0.58, 0.85, g2.a));
		float respira = 0.72 + 0.28 * sin(TIME * 1.15 + g.b * 11.0 + semente * 30.0);
		float calor = (racha * (0.3 + 0.85 * miolo) + miolo * miolo * 0.55 * g2.b) * respira * dentro_;
		c = mix(vec3(0.03, 0.022, 0.02), vec3(0.15, 0.1, 0.085), g2.b);
		luz = mix(cor_borda, cor_luz, smoothstep(0.12, 0.5, calor));
		luz = mix(luz, cor_miolo, smoothstep(0.75, 1.15, calor)) * calor * 1.25;
		// a terra em volta: chamuscada, com a luz da brasa por cima
		c = mix(c, vec3(0.05, 0.04, 0.035), volta);
		luz += cor_luz * volta * 0.16 * respira;
		a = max(dentro_, volta * 0.72);
	} else {
		vec2 anda = vec2(sin(TIME * 0.13 + g.b * 5.0), cos(TIME * 0.11 + g.g * 5.0)) * 0.03;
		// ruído borrado de propósito: lodo é massa lisa, sem grão
		vec4 g2 = textureLod(ruidos, v_m.xz * 0.3 + semente * 2.0 + anda, 4.0);
		vec4 g3 = textureLod(ruidos, v_m.zx * 0.62 + semente - anda * 2.2, 3.0);
		c = mix(cor_luz, cor_borda, clamp(smoothstep(0.95, 0.25, beira) * 0.75 + (g2.b - 0.5) * 0.9, 0.0, 1.0));
		// o brilho molhado: riscos moles que escorrem
		c = mix(c, cor_miolo, smoothstep(0.5, 0.75, g3.b) * smoothstep(0.35, 0.6, g2.b) * 0.38);
		// bolhas: incham, estouram e deixam uma roda que se abre
		for (int i = 0; i < 4; i++) {
			float h = TIME * (0.28 + 0.05 * float(i)) + float(i) * 0.37 + semente * 9.0;
			float n = floor(h) + float(i) * 17.0;
			float k = fract(h);
			vec2 o = (vec2(acaso(n), acaso(n + 4.0)) - 0.5) * raio * 1.05;
			float d = length(v_p - o);
			float cresce = smoothstep(0.0, 0.55, k) * raio * 0.16;
			float bolha = smoothstep(cresce, cresce - 0.035, d) * step(k, 0.55);
			c = mix(c, mix(cor_luz, cor_miolo, smoothstep(0.7, 0.0, length(v_p - o + vec2(0.3, 0.35) * cresce) / max(cresce, 0.01))), bolha * 0.85);
			float roda = (k - 0.55) / 0.45;
			c += cor_miolo * 0.22 * step(0.0, roda) * (1.0 - roda) * smoothstep(0.06, 0.0, abs(d - raio * (0.16 + 0.2 * roda)));
		}
		// a beira molhada pega a luz
		c = mix(c, cor_miolo, smoothstep(0.86, 0.94, beira) * smoothstep(1.01, 0.96, beira) * smoothstep(0.35, 0.6, g3.b) * 0.5);
		c = mix(c, cor_borda * 0.7, volta);
		luz = c * 0.12;
		a = max(dentro_, volta * 0.5);
	}
	ALBEDO = c;
	EMISSION = luz * brilho;
	ROUGHNESS = 1.0;
	ALPHA = a;
}
