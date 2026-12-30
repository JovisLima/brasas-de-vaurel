// Facho sobre o colosso: de longe, diz onde ele está. Uma coluna alta de brasa em fios que sobem, cada um até a sua altura, com
// fumaça escura por fora e duas fitas acesas que a contornam. Vai num cilindro sem tampas que começa acima da cabeça dele.
shader_type spatial;
// fog_disabled: senão a névoa da cena entra até onde a coluna é transparente e desenha um cano de vidro
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, G riscos largos, B nuvem
uniform vec3 cor : source_color = vec3(1.0, 0.42, 0.22);
uniform float forca = 1.0;

// Distância de cada ponto a uma fita que sobe em espiral (0 = em cima dela).
float fita(float volta, float y, float passo, float grossa) {
	float f = abs(fract(volta - y * passo + TIME * 0.12) - 0.5);
	return smoothstep(grossa, grossa * 0.2, f);
}

void vertex() {
	// balança devagar, mais no alto, como fumaça que sobe
	float alto = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	VERTEX.xz *= 1.0 + 0.28 * sin(alto * 21.0 - TIME * 0.9);
	VERTEX.xz += vec2(sin(alto * 9.0 - TIME * 0.5), cos(alto * 7.0 - TIME * 0.38)) * 1.3 * smoothstep(0.0, 0.5, alto);
}

void fragment() {
	float frente = abs(dot(normalize(NORMAL), VIEW));
	// na lateral do CylinderMesh o UV.y vai de 0 (topo) a 0,5 (pé)
	float y = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	float largo = texture(ruidos, vec2(y * 0.5 - TIME * 0.035, UV.x)).g;
	float fino = texture(ruidos, vec2(y * 0.9 - TIME * 0.08, UV.x * 2.0 + 0.4)).r;
	float nuvem = texture(ruidos, vec2(UV.x * 2.0 + y * 0.6, y * 3.0 - TIME * 0.06)).b;
	// o pé e o topo se desfiam: cada fio começa e acaba num lugar
	float solto = texture(ruidos, vec2(UV.x * 3.0, 0.37)).b;
	float pe = smoothstep(0.0, 0.05, y - 0.05 * solto);
	float topo = 1.0 - smoothstep(0.35, 1.0, y + (solto - 0.5) * 0.5);
	float fio = smoothstep(0.45, 0.75, fino * 0.6 + largo * 0.4);
	// a beira da coluna se come em nuvem, em vez de acabar em linha reta
	float corpo = smoothstep(0.25, 0.85, frente + (nuvem - 0.5) * 0.8);
	float a = corpo * (0.2 + 0.32 * nuvem + 0.45 * fio);
	float fitas = max(fita(UV.x, y, 5.0, 0.05), fita(UV.x + 0.5, y, 3.0, 0.03) * 0.7) * smoothstep(0.2, 0.7, frente) * (0.45 + 0.55 * largo);
	a = max(a, fitas * 0.75) * pe * topo * forca;
	float luz = max(fio * corpo, fitas);
	vec3 c = mix(cor * 0.28, cor, smoothstep(0.1, 0.65, luz));
	c = mix(c, mix(cor, vec3(1.0, 0.97, 0.88), 0.55), smoothstep(0.8, 1.0, luz) * 0.45);
	ALBEDO = c * a * 1.15;
	ALPHA = clamp(a * 0.85, 0.0, 1.0);
}
