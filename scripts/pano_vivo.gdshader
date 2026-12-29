// O pano dos trajes que balançam (pano_vivo.gd): a mesma conta do StandardMaterial3D que Equipamento faz para as outras
// roupas (pintura, claro-escuro das pregas na cor do vértice, o que acende, luz fosca de arte_fosca.gd), com o desvio no vértice.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "res://scripts/pano_vivo.gdshaderinc"

uniform sampler2D pintura : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D brilho : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 cor : source_color = vec4(1.0);
uniform float luz = 1.3;
uniform float rugosidade = 0.85;
uniform float especular = 0.5;
uniform float beira = 0.0;

void vertex() {
	COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045)));
	pano_balanca(CUSTOM0, VERTEX, NORMAL);
}

void fragment() {
	float forro = FRONT_FACING ? 1.0 : 0.30;  // por dentro, o forro escuro
	ALBEDO = texture(pintura, UV).rgb * cor.rgb * COLOR.rgb * forro;
	METALLIC = 0.0;
	ROUGHNESS = rugosidade;
	SPECULAR = especular;
	RIM = beira;
	RIM_TINT = 0.7;
	EMISSION = texture(brilho, UV).rgb * luz * forro;
}
