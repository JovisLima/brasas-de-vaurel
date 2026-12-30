// O miolo dos monstros de fumaça (scripts/nevoa_corpo.gd): a parte de fumaça da malha deles, encolhida para dentro dos tufos
// (nevoa_tufos.gdshaderinc), escura, fervendo devagar e de beirada roída, para nenhuma silhueta lisa de escultura aparecer.
// COLOR.r = pano e garra (sólido), .g = perto do peito, onde a brasa de dentro aparece (tools/blender/noite.py).

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos.png, B = nuvem
uniform vec3 cor : source_color = vec3(0.2, 0.18, 0.25);
uniform vec3 cor_clara : source_color = vec3(0.5, 0.48, 0.58);
uniform vec3 cor_brasa : source_color = vec3(1.0, 0.42, 0.12);
uniform float brasa = 0.0;
uniform float encolhe = 0.026;  // no tamanho do arquivo
uniform float fim = 0.0;  // morte: 0 inteiro, 1 a fumaça já se foi
uniform float brilho = 0.0;
uniform float preparo = 0.0;
uniform vec3 cor_preparo = vec3(1.0, 0.3, 0.08);

varying vec3 v_p;
varying float v_brasa;

#ifdef MORTE
instance uniform float progresso = 0.0;
instance uniform float altura_min = 0.0;
instance uniform float altura_max = 1.0;
#endif

void vertex() {
	vec3 p = VERTEX;
	float n = textureLod(ruidos, vec2(p.x + p.z * 0.7, p.y) * 1.3 - vec2(0.0, TIME * 0.16), 2.0).b;
	// o pano não encolhe: a fumaça entra por baixo dele
	VERTEX -= NORMAL * ((encolhe + (0.5 - n) * 0.03) * (1.0 - 0.6 * COLOR.r) + fim * 0.05);
	v_p = VERTEX;
	v_brasa = COLOR.g;
}

void fragment() {
	float t = TIME * 0.12;
	vec3 b = abs(NORMAL);
	float n = texture(ruidos, vec2(v_p.x + v_p.z, v_p.y) * 1.15 - vec2(0.0, t)).b;
	float n2 = texture(ruidos, vec2(v_p.x - v_p.z, v_p.y) * 2.9 - vec2(t * 0.4, t * 2.1)).b;
	float gomo = n * 0.6 + n2 * 0.4;
	float some = fim;
#ifdef MORTE
	some = max(some, progresso);
#endif
	if (!IN_SHADOW_PASS) {
		float fres = 1.0 - abs(dot(normalize(NORMAL), VIEW));
		if (1.0 - fres * 0.95 + (gomo - 0.5) * 1.1 - some * 1.7 < 0.3) {
			discard;
		}
	} else if (some > 0.55) {
		discard;
	}
	// a luz desmancha o relevo esculpido: só gomos macios
	ALBEDO = mix(cor * 0.4, mix(cor, cor_clara, 0.2), smoothstep(0.25, 0.85, gomo));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	float fogo = brasa * v_brasa * v_brasa * v_brasa * smoothstep(0.6, 0.95, n2) * (0.8 + 0.2 * sin(TIME * 2.3 + v_p.y * 9.0)) * (1.0 - some);
	EMISSION = cor_brasa * fogo * 1.6 + cor_clara * (0.035 + 0.3 * brilho) + cor_preparo * preparo * 0.35 * gomo;
}
