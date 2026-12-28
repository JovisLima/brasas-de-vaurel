// O poço de onde o colosso sobe (vfx_mundo/inimigos.poco): a boca escura no chão e a névoa que transborda dela em rolos lentos
// e se desfaz antes das rochas. Fica no mapa o tempo todo, na cor da hora, como a névoa em volta da terra (main._material_nevoa).
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float boca = 0.0;      // 0 = só névoa (a camada de cima); 1 = com o buraco no chão
uniform float alto = 0.1;      // m acima do chão
uniform float torce = 2.4;     // rad que a boca torce os rolos
uniform float voltas = 0.01;   // por segundo
uniform float semente = 0.0;
uniform vec4 cor : source_color = vec4(0.88, 0.9, 0.93, 0.6);  // a da hora, e quanto cobre

const float VOLTA = 6.28318;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// a névoa incha onde sai e deita na beira
	VERTEX.y = chao_em(m.xz, no.y) - no.y + alto * (1.0 - 0.6 * smoothstep(0.2, 1.0, length(VERTEX.xz)));
}

// Quanto de névoa há em `p` (-1 a 1): rolos de nuvem que o giro estica em volta da boca e que se transformam enquanto andam.
float fumo(vec2 p) {
	float a = torce * exp(-dot(p, p) * 2.2) + TIME * voltas * VOLTA;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
	float n = texture(ruidos, q * 0.34 + semente + TIME * 0.004).b * 0.6;
	n += texture(ruidos, q * 0.81 - semente * 1.7 - vec2(TIME * 0.011, TIME * 0.006)).b * 0.28;
	return n + texture(ruidos, q * 1.7 + semente * 3.1 + vec2(0.0, TIME * 0.02)).b * 0.12;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = fumo(p);
	// luz pintada: o lado de cima à esquerda de cada rolo é o claro
	float luz = clamp(0.5 + (n - fumo(p + vec2(-0.06, -0.08))) * 3.2, 0.0, 1.0);
	float dentro = smoothstep(0.1, 0.62, r + (n - 0.5) * 0.35);
	float fora = (1.0 - smoothstep(0.35, 0.97, r + (0.5 - n) * 0.9)) * (1.0 - smoothstep(0.8, 1.0, r));
	float a = smoothstep(0.36, 0.72, n) * dentro * fora * cor.a;
	vec3 tinta = cor.rgb * mix(vec3(0.1, 0.095, 0.15), vec3(0.42, 0.41, 0.47), 0.1 + 0.85 * luz * smoothstep(0.35, 0.7, n));
	if (boca > 0.0) {
		// a boca: escura no meio, com a beira comida
		float chao = texture(ruidos, p * 0.42 + semente).b;
		float buraco = 0.94 * (1.0 - smoothstep(0.26, 0.62, r + (chao - 0.5) * 0.5));
		buraco = max(buraco, 0.42 * (1.0 - smoothstep(0.5, 0.95, r + (chao - 0.5) * 0.4)));
		float junto = a + buraco * (1.0 - a);
		tinta = (tinta * a + cor.rgb * vec3(0.05, 0.045, 0.07) * buraco * (1.0 - a)) / max(junto, 0.001);
		a = junto;
	}
	ALBEDO = tinta;
	ALPHA = a;
}
