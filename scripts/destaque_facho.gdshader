// Coluna de luz sobre o que abre portais e locais (scripts/destaques.gd): fios que sobem em alturas diferentes, forte no pé e
// rasgada no alto, com uma fita que a contorna em espiral. Vai num cilindro sem tampas.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, G riscos largos, B nuvem
uniform vec3 cor : source_color = vec3(1.0, 0.65, 0.25);
uniform float forca = 0.8;
instance uniform float nivel = 1.0;

void fragment() {
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.4);
	// na lateral do CylinderMesh o UV.y vai de 0 (topo) a 0,5 (pé)
	float y = 1.0 - clamp(UV.y * 2.0, 0.0, 1.0);
	// cada fio tem a sua altura
	float largo = texture(ruidos, vec2(y * 0.05 - TIME * 0.05, UV.x * 1.0)).g;
	float fino = texture(ruidos, vec2(y * 0.09 - TIME * 0.11, UV.x * 2.0 + 0.4)).r;
	float ate = 0.3 + 0.7 * texture(ruidos, vec2(UV.x * 3.0, 0.37)).b;
	float corpo = smoothstep(ate, ate * 0.2, y) * smoothstep(0.0, 0.03, y) * smoothstep(1.0, 0.7, y);
	float fio = smoothstep(0.42, 0.72, fino) * 0.9 + smoothstep(0.55, 0.85, largo) * 0.35;
	// a fita dá uma volta e meia e afina no alto
	float f = abs(fract(UV.x - y * 1.5 + TIME * 0.16) - 0.5);
	float grossa = max(0.055 * (1.0 - y), 0.004);
	float fita = smoothstep(grossa, grossa * 0.22, f) * smoothstep(0.95, 0.35, y) * smoothstep(0.0, 0.08, y);
	float a = corpo * borda * (0.16 + 0.6 * fio);
	a = max(a, fita * 0.7 * (0.35 + 0.65 * borda));
	a *= forca * (0.88 + 0.12 * sin(TIME * 2.2));
	vec3 c = mix(cor * 0.7, cor, fio);
	c = mix(c, mix(cor, vec3(1.0, 0.98, 0.9), 0.55), max(fita * 0.8, smoothstep(0.2, 0.0, y) * fio * 0.7));
	ALBEDO = c * a * 1.25 * nivel;
	ALPHA = clamp(a * 0.72, 0.0, 1.0) * nivel;
}
