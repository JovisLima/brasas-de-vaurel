// A Ferida no fundo do abismo das Fendas Profundas: rocha escura rasgada por veios em brasa que respiram.
// Um plano só, sem luz; `forca` sobe a cada andar.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 cor_brasa : source_color = vec3(1.0, 0.34, 0.22);
uniform vec3 cor_funda : source_color = vec3(0.45, 0.05, 0.07);
uniform vec3 cor_pedra : source_color = vec3(0.075, 0.09, 0.14);
uniform vec3 cor_ar : source_color = vec3(0.045, 0.062, 0.095);
uniform float forca : hint_range(0.0, 3.0) = 1.0;
uniform float raio = 120.0;

varying vec2 no_mundo;

void vertex() {
	no_mundo = VERTEX.xz;
}

void fragment() {
	vec2 p = no_mundo / 95.0;
	vec2 torto = vec2(texture(ruido, p * 0.5 + TIME * 0.0025).r, texture(ruido, p * 0.5 + 0.37).r) - 0.5;
	float a = abs(texture(ruido, p + torto * 0.22).r - 0.5) * 2.0;
	// só parte do fundo está aberta: o resto é rocha escura, e o vapor passa por cima
	float aberta = smoothstep(0.3, 0.55, texture(ruido, p * 0.37 + 0.71).r);
	float vapor = texture(ruido, p * 0.8 + vec2(TIME * 0.006, -TIME * 0.004)).r;
	float respira = 0.78 + 0.22 * sin(TIME * 0.8 + vapor * 9.0);
	float clarao = exp(-a * 3.6) * aberta;
	float brasa = exp(-a * 26.0) * aberta;
	float beira = 1.0 - smoothstep(raio * 0.35, raio, length(no_mundo));
	vec3 c = cor_pedra * (0.7 + 0.6 * vapor);
	c += cor_funda * clarao * 0.75 * respira * forca;
	c += cor_brasa * brasa * 0.8 * respira * forca * (1.25 - vapor);
	ALBEDO = mix(cor_ar, c, beira * (0.55 + 0.45 * smoothstep(0.3, 0.7, 1.0 - vapor)));
}
