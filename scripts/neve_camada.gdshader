// Neve por cima dos objetos soltos do Tripo (telhados, muralha, torres, bancas): passe extra ligado
// por ArteFosca.neve_nos_objetos() só enquanto há neve. O material de baixo continua o mesmo.
shader_type spatial;
render_mode blend_mix, diffuse_burley, specular_disabled, cull_back, depth_draw_never, shadows_disabled;
#include "res://scripts/clima.gdshaderinc"

uniform float some_de = 0.0;
uniform float some_ate = 0.0;

void vertex() {
	// um dedo para fora (a neve tem espessura) e um pouco à frente, para não piscar com a peça
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz += normalize(-v.xyz) * 0.02;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!clima_ativo(mundo)) {
		discard;
	}
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec2 n = clima_ruido(mundo);
	float c = clima_cobre_neve(mundo, nm.y, clima_marcas(mundo), n);
	if (some_ate > 0.0) {
		c *= clamp((length(VERTEX) - some_de) / max(some_ate - some_de, 0.001), 0.0, 1.0);
	}
	ALBEDO = clima_cor_neve(n);
	ROUGHNESS = 0.95;
	ALPHA = c * 0.96;
}
