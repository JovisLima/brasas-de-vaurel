// O que as quatro peças da Foice da Névoa têm em comum (scripts/armas/foice_nevoa.gd).
#include "res://scripts/vfx/comum.gdshaderinc"
uniform float semente = 0.0;
uniform vec3 cor_fio : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(0.4, 0.2, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.07, 0.03, 0.13);

// Em Compatibility a mistura é em sRGB, e o mesmo alfa sai quase preto.
float cobre(float a) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return 1.0 - pow(1.0 - a, 0.6);
#else
	return a;
#endif
}
