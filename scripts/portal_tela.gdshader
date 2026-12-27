// Travessia de um portal na tela de quem atravessou: o vórtice cobre tudo e se abre do meio para fora, já do
// outro lado. Escuro com fios de luz (nada de clarão branco). `fecha` vai de 1 (coberto) a 0 (limpo).
shader_type canvas_item;
render_mode unshaded, blend_mix;
#include "res://scripts/portal_vortice.gdshaderinc"

uniform vec3 cor : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cor_clara : source_color = vec3(1.0, 0.85, 0.6);
uniform vec3 cor_media : source_color = vec3(0.55, 0.1, 0.03);
uniform vec3 cor_funda : source_color = vec3(0.08, 0.015, 0.02);
uniform float fecha = 0.0;
uniform float proporcao = 1.7778;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(proporcao, 1.0) * 2.0;
	float px = fwidth(p.y);
	float r = length(p);
	float t = (1.0 - fecha) * 5.0;
	vec4 longe = vortice(p * 0.8, px * 0.8, t * 0.7, 0.8, -0.35, 0.37);
	vec4 perto = vortice(p * 0.62, px * 0.62, t, 1.25, 0.45, 0.0);
	vec3 c = cor_funda * (0.8 + longe.z);
	c = mix(c, cor_media, clamp(longe.x * 0.9 + longe.y * 0.4, 0.0, 1.0));
	c = mix(c, cor_media * 1.5, smoothstep(0.02, 0.45, perto.x) * 0.8);
	c = mix(c, cor, smoothstep(0.25, 0.9, perto.x) * 0.9);
	c = mix(c, cor_clara, clamp(perto.y * (0.35 + 0.5 * perto.w), 0.0, 0.8));
	// o buraco limpo cresce do meio, com a beira roída pelos fios
	float livre = mix(-0.75, 2.7, smoothstep(1.0, 0.0, fecha));
	float beira = r + (perto.z - 0.5) * 0.7 + (perto.w - 0.5) * 0.5;
	float cobre = smoothstep(livre, livre + 0.5, beira);
	c += cor * smoothstep(livre + 0.8, livre + 0.25, beira) * 0.55;
	COLOR = vec4(c, cobre);
}
