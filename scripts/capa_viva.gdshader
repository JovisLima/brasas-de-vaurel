// Pano da capa (capa_viva.gd): os vértices vêm da textura que capa_viva.glsl escreve a cada quadro. Sem ela
// ("viva" falso), fica na pose vestida no Blender, que já está na malha.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform bool viva = false;
uniform sampler2D posicoes : filter_nearest, repeat_disable;
uniform sampler2D normais : filter_nearest, repeat_disable;
uniform sampler2D pintura : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform vec4 cor : source_color = vec4(1.0);
uniform float brilho = 0.0;
uniform float rugosidade = 0.86;
uniform float especular = 0.16;
uniform float grossura = 0.003;

varying float lado;

void vertex() {
	lado = CUSTOM0.z;
	if (viva) {
		ivec2 c = ivec2(CUSTOM0.xy + 0.5);
		vec3 n = texelFetch(normais, c, 0).xyz;
		VERTEX = texelFetch(posicoes, c, 0).xyz + n * (grossura * lado);
		NORMAL = n * lado;
		vec3 e = texelFetch(posicoes, ivec2(max(c.x - 1, 0), c.y), 0).xyz;
		vec3 d = texelFetch(posicoes, ivec2(min(c.x + 1, textureSize(posicoes, 0).x - 1), c.y), 0).xyz;
		TANGENT = normalize(d - e + vec3(1e-6, 0.0, 0.0));
		BINORMAL = cross(NORMAL, TANGENT) * lado;
	}
}

void fragment() {
	vec3 t = texture(pintura, UV).rgb;
	float forro = step(lado, 0.0);
	// por dentro é o pano liso, na sombra
	vec3 liso = texture(pintura, vec2(mix(0.25, 0.75, UV.x), mix(0.15, 0.6, UV.y))).rgb;
	ALBEDO = mix(t, liso * 0.7, forro) * cor.rgb;
	ROUGHNESS = rugosidade;
	SPECULAR = especular;
	RIM = 0.3;
	RIM_TINT = 0.75;
	BACKLIGHT = ALBEDO * 0.25;
	EMISSION = cor.rgb * brilho * 0.35;
}
