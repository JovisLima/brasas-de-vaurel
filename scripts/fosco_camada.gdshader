// Passe extra (next_pass) por cima dos objetos soltos do Tripo (casas, muralha, torres, ruínas,
// bancas, acampamentos): multiplica a cor já iluminada pelo escuro do pé, pelas manchas de tom
// e pelas fissuras. O material de baixo continua sendo o StandardMaterial3D (piscar, tingir e
// apagar seguem funcionando); este só escurece/varia, nunca clareia além do tom do bioma.
shader_type spatial;
render_mode unshaded, blend_mul, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
// só multiplica: a neve por cima dos telhados é outro passe (neve_camada.gdshader)
#define CLIMA_SEM_NEVE
#include "res://scripts/fosco.gdshaderinc"

uniform float rocha = 0.0;
uniform float cobertura = 0.35;
uniform float variacao = 1.0;
uniform float base = 1.0;
uniform float some_de = 0.0;
uniform float some_ate = 0.0;

void vertex() {
	// um centímetro para a frente: fica por cima da própria peça sem piscar (z-fighting)
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz += normalize(-v.xyz) * 0.01;
	POSITION = PROJECTION_MATRIX * v;
}

void fragment() {
	if (some_ate > 0.0) {
		float f = clamp((length(VERTEX) - some_de) / max(some_ate - some_de, 0.001), 0.0, 1.0);
		if (f < fosco_bayer(FRAGCOORD.xy)) {
			discard;
		}
	}
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// cor de referência cinza-média: o que sobra depois da superfície é o quanto multiplicar
	vec3 ref = vec3(0.5);
	vec3 f = ref;
	float rug;
	float esp;
	fosco_superficie(mundo, nm, rocha, cobertura, variacao, f, rug, esp);
	vec3 k = f / ref;
	// a cobertura por cima só tinge (multiplicar não deixa clarear a neve/sal sobre telhado escuro)
	// (nas Cinzas a claridade do bioma passa de 1: sem isso as ruínas escuras somem no chão escuro)
	k = min(k, vec3(1.6));
	k *= fosco_base(mundo, base);
	// some aos poucos de longe (o detalhe não aparece lá e o passe extra fica barato)
	float longe = smoothstep(90.0, 140.0, length(VERTEX));
	ALBEDO = mix(k, vec3(1.0), longe);
}
