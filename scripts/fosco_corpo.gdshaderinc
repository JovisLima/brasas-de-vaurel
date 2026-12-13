// Corpo dos shaders foscos dos enfeites (fosco.gdshader e fosco_duplo.gdshader): troca o
// StandardMaterial3D do modelo do Tripo, com a mesma textura e cor, pelo acabamento de arte_fosca.gd.
#include "res://scripts/fosco.gdshaderinc"

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool tem_textura = false;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool tem_normal = false;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool cor_vertice = false;
// 0–1: fissuras (pedras, penhascos, ruínas)
uniform float rocha = 0.0;
// 0–1: musgo/cinza/geada/sal por cima
uniform float cobertura = 1.0;
// 0–1: manchas de tom pelo mundo
uniform float variacao = 1.0;
// 0–1: escuro no pé
uniform float base = 1.0;
// some de perto (árvores entre a câmera e o jogador); some_ate = 0 desliga
uniform float some_de = 0.0;
uniform float some_ate = 0.0;
uniform float corte_alfa = 0.0;

void fragment() {
	vec4 t = tem_textura ? texture(textura, UV) : vec4(1.0);
	if (corte_alfa > 0.0 && t.a * cor.a < corte_alfa) {
		discard;
	}
	if (some_ate > 0.0) {
		float f = clamp((length(VERTEX) - some_de) / max(some_ate - some_de, 0.001), 0.0, 1.0);
		if (f < fosco_bayer(FRAGCOORD.xy)) {
			discard;
		}
	}
	vec3 alb = t.rgb * cor.rgb;
	if (cor_vertice) {
		alb *= COLOR.rgb;
	}
	vec3 mundo = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rug;
	float esp;
	fosco_superficie(mundo, nm, rocha, cobertura, variacao, alb, rug, esp);
	alb *= fosco_base(mundo, base);
	ALBEDO = alb;
	ROUGHNESS = rug;
	SPECULAR = esp;
	if (tem_normal) {
		NORMAL_MAP = texture(normal_map, UV).rgb;
	}
}
