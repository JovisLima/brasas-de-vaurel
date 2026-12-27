shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
// O fundo pintado do lobby (scripts/palco_lobby.gd): a arte da cinemática de abertura com vida própria.
// A névoa da pintura escorre devagar, o que é brasa respira e uma pintura vira outra quando muda o tipo de partida.
#include "res://scripts/lobby_tom.gdshaderinc"

uniform sampler2D arte : filter_linear_mipmap, repeat_disable;
uniform sampler2D outra : filter_linear_mipmap, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float troca : hint_range(0.0, 1.0) = 0.0;  // 0 = arte, 1 = outra
uniform vec4 nevoa = vec4(0.86, 0.72, 0.68, 0.5);
uniform float nevoa_topo = 0.42;  // altura da pintura em que a névoa que passa começa (0 = topo)
uniform float calor = 0.35;       // quanto as partes acesas respiram
uniform float claro = 1.0;

vec3 pintura(sampler2D t, vec2 uv, float n) {
	// só a metade de baixo, onde a pintura já é névoa, escorre
	float baixo = smoothstep(nevoa_topo, 0.95, uv.y);
	vec2 d = vec2(n - 0.5, 0.0) * 0.012 * baixo;
	return texture(t, uv + d).rgb;
}

void fragment() {
	vec2 quadrado = UV * vec2(1.7778, 1.0);
	float n1 = texture(ruido, quadrado * 0.45 + vec2(TIME * 0.0075, TIME * 0.002)).r;
	float n2 = texture(ruido, quadrado * 1.05 + vec2(-TIME * 0.011, TIME * 0.004)).r;
	vec3 cor = pintura(arte, UV, n1);
	if (troca > 0.0) {
		// a pintura nova entra pela névoa, não de uma vez
		float passa = smoothstep(0.0, 0.25, troca * 1.25 - n1 * 0.6 - (1.0 - UV.y) * 0.4);
		cor = mix(cor, pintura(outra, UV, n1), clamp(passa + step(0.999, troca), 0.0, 1.0));
	}
	float quente = smoothstep(0.25, 0.75, cor.r - cor.b) * smoothstep(0.45, 0.95, cor.r);
	float respiro = 0.5 + 0.3 * sin(TIME * 1.9) + (texture(ruido, vec2(TIME * 0.21, 0.2)).r - 0.5) * 0.9;
	cor += cor * quente * calor * respiro;
	float veu = smoothstep(0.38, 0.9, n1 * 0.65 + n2 * 0.45) * smoothstep(nevoa_topo, 1.0, UV.y + (n1 - 0.5) * 0.25);
	cor = mix(cor, nevoa.rgb, veu * nevoa.a);
	ALBEDO = cor_pintada(cor * claro, OUTPUT_IS_SRGB);
}
