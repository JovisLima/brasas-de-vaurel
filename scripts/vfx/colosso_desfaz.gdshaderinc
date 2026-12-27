// Morte dos colossos elementais: a pele e as peças somem em placas, seguindo os veios, com a beira acesa na cor do
// elemento e a casca escura por dentro. Quem escreve as três medidas é magia_profana.desintegrar (os mesmos nomes do
// vfx_dissolver). Precisa de cor_luz e cor_miolo em quem inclui. Só visual.
// Partir em blocos e derreter vêm de quebra.gdshaderinc, como na pele comum (corpo_morte.gdshader).
#include "res://scripts/vfx/quebra.gdshaderinc"
instance uniform float progresso : hint_range(0.0, 1.0) = 0.0;
instance uniform float altura_min = 0.0;
instance uniform float altura_max = 2.0;

void desfazer(float altura, float nuvem, float veio, bool frente, inout vec3 alb, inout vec3 emi) {
	float h = clamp((altura - altura_min) / max(0.001, altura_max - altura_min), 0.0, 1.0);
	float placa = smoothstep(0.25, 0.75, nuvem) * 0.75 + (1.0 - smoothstep(0.3, 0.95, veio)) * 0.25;
	float falta = mix(h, placa, 0.45) - mix(-0.24, 1.02, progresso);
	if (falta < 0.0) {
		discard;
	}
	float beira = 1.0 - smoothstep(0.0, 0.05, falta);
	float queima = 1.0 - smoothstep(0.02, 0.22, falta);
	if (frente) {
		alb = mix(alb, alb * 0.12, queima);
		emi *= 1.0 - 0.8 * queima;
	} else {
		alb = vec3(0.01);
		emi = cor_luz * (0.05 + 0.3 * queima);
	}
	emi += mix(cor_luz, cor_miolo, beira * beira * beira) * beira * 2.4;
}
