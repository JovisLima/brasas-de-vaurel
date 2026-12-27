// Pano da capa (capa_viva.gd). Sem a simulação ("viva" falso), fica na pose vestida no Blender, que já está na malha.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;  // sem cortar o avesso: na quina de uma dobra se vê entre as duas faces

#include "res://scripts/capa_pano.gdshaderinc"

uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform sampler2D rugas : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;  // as miúdas, da simulação fina do Blender
uniform vec4 cor : source_color = vec4(1.0);
uniform float brilho = 0.0;
uniform float rugosidade = 0.86;
uniform float especular = 0.16;
uniform float forca_rugas = 0.8;

varying float lado;
varying vec2 dobra;  // x = + na crista, - no fundo (vista deste lado); y = quanto o pano está frouxo

void vertex() {
	lado = CUSTOM0.z;
	dobra = vec2(0.0, 1.0);
	if (viva) {
		ivec2 c = ivec2(CUSTOM0.xy + 0.5);
		vec4 p = texelFetch(posicoes, c, 0);
		vec4 n = texelFetch(normais, c, 0);
		VERTEX = p.xyz + n.xyz * (grossura * lado);
		NORMAL = n.xyz * lado;
		vec3 e = texelFetch(posicoes, ivec2(max(c.x - 1, 0), c.y), 0).xyz;
		vec3 d = texelFetch(posicoes, ivec2(min(c.x + 1, textureSize(posicoes, 0).x - 1), c.y), 0).xyz;
		TANGENT = normalize(d - e + vec3(1e-6, 0.0, 0.0));
		BINORMAL = cross(NORMAL, TANGENT) * lado;
		dobra = vec2(-p.w * lado, 1.0 - smoothstep(0.985, 1.005, n.w));
	}
}

void fragment() {
	vec3 t = texture(pintura, UV).rgb;
	float forro = step(lado, 0.0);
	// por dentro é o pano liso, na sombra, com a barra virada nas beiradas
	vec3 liso = texture(pintura, vec2(mix(0.25, 0.75, UV.x), mix(0.15, 0.6, UV.y))).rgb;
	float barra = max(smoothstep(0.960, 0.966, UV.y), smoothstep(0.468, 0.474, abs(UV.x - 0.5)));
	vec3 a = mix(t, mix(liso * 0.7, t * 0.85, barra), forro) * cor.rgb;
	// o fundo das dobras escurece e a crista clareia, como numa pintura; embaixo da gola fica a sombra dela
	float sombra = (1.0 + clamp(dobra.x * 0.011, -0.32, 0.16)) * mix(0.62, 1.0, smoothstep(0.0, 0.075, UV.y));
	a *= sombra;
	ALBEDO = a;
	vec3 r = texture(rugas, UV).xyz;
	r.xy = mix(vec2(0.5), r.xy, vec2(lado));  // do avesso, a ruga que sobe é a que desce
	NORMAL_MAP = r;
	NORMAL_MAP_DEPTH = forca_rugas * mix(0.45, 1.0, dobra.y);
	ROUGHNESS = rugosidade;
	SPECULAR = especular;
	RIM = 0.3;
	RIM_TINT = 0.75;
	BACKLIGHT = a * 0.25;
	EMISSION = cor.rgb * (brilho * 0.35 * sombra * sombra);  // as que brilham também mostram as dobras
}
