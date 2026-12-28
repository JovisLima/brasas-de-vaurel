// Pedaço arrancado do corpo de um colosso (a muralha do Carapaçu): leva a pintura do próprio modelo e, na variante, a carne
// e a luz do elemento, como a pele dele (colosso_corpo.gdshaderinc). Onde quebrou (COLOR.r = 1), pedra nova. Só visual.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
stencil_mode write, compare_always, 1;  // dura pouco e é do golpe: a silhueta do jogador não sai por cima (silhueta.gdshader)

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform float clarear = 0.0;
uniform float tinge = 0.0;   // 1 = variante elemental
uniform float claro = 0.13;
uniform vec3 cor_a : source_color = vec3(0.05);
uniform vec3 cor_b : source_color = vec3(0.4);
uniform vec3 cor_luz : source_color = vec3(1.0, 0.4, 0.08);
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.6);
uniform float calor = 0.0;
uniform float contraluz = 0.0;   // a mesma borda fria do corpo (inimigo_tripo.gdshader)
uniform vec3 cor_contraluz : source_color = vec3(0.62, 0.68, 0.9);
uniform vec3 quebra_a : source_color = vec3(0.3, 0.3, 0.32);
uniform vec3 quebra_b : source_color = vec3(0.54, 0.53, 0.52);

varying vec3 v_p;
varying vec3 v_n;
varying float v_quebra;
varying mat3 v_vista;

void vertex() {
	v_vista = mat3(MODELVIEW_MATRIX);
	v_p = VERTEX;
	v_n = NORMAL;
	v_quebra = COLOR.r;
}

vec4 tri(vec3 p, vec3 b) {
	return texture(ruidos, p.zy) * b.x + texture(ruidos, p.xz) * b.y + texture(ruidos, p.xy) * b.z;
}

// Quanto a pedra partida sai para fora (m), em facetas grandes com lascas por cima.
float altura(vec3 p, vec3 b) {
	return tri(p * 0.13 + 0.61, b).b * 0.1 + tri(p * 0.5 + 0.37, b).b * 0.013;
}

void fragment() {
	vec3 cor = texture(textura, UV).rgb;
	vec3 nb = pow(abs(normalize(v_n)), vec3(4.0));
	nb /= nb.x + nb.y + nb.z;
	float quebra = step(0.5, v_quebra);
	vec4 largo = tri(v_p * 0.3, nb);
	vec4 miudo = tri(v_p * 0.9 + 0.37, nb);
	float grao = miudo.b * 0.6 + miudo.g * 0.4;
	vec3 parede = mix(cor, pow(cor, vec3(0.62)) * 1.08, clarear) * (0.8 + 0.4 * miudo.b);
	vec3 carne = mix(cor_a, cor_b, pow(clamp(dot(cor, vec3(0.3, 0.59, 0.11)) / claro, 0.0, 1.0), 0.6));
	vec3 nova = mix(mix(quebra_a, quebra_b, smoothstep(0.15, 0.85, largo.b * 0.45 + grao * 0.55)), mix(cor_a, cor_b, grao * 0.7), tinge) * (0.75 + 0.5 * largo.b);
	ALBEDO = mix(mix(parede, carne, tinge), nova, quebra);
	NORMAL_MAP = mix(texture(relevo, UV).rgb, vec3(0.5, 0.5, 1.0), quebra);
	if (quebra > 0.5) {
		// pedra partida: a altura vem do ruído (medida na própria peça: as derivadas da tela a desenhavam em quadradinhos)
		const float D = 0.035;
		vec3 sobe = (vec3(altura(v_p + vec3(D, 0.0, 0.0), nb), altura(v_p + vec3(0.0, D, 0.0), nb), altura(v_p + vec3(0.0, 0.0, D), nb)) - altura(v_p, nb)) / D;
		vec3 n = normalize(v_n);
		NORMAL = normalize(v_vista * (n - (sobe - n * dot(sobe, n))));
	}
	float fio = smoothstep(0.84, 0.97, largo.a);
	EMISSION = mix(cor_luz, cor_miolo, fio * 0.5) * fio * (tinge * 0.8 + calor);
	EMISSION += cor_contraluz * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5) * (0.45 + 0.55 * clamp((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y, 0.0, 1.0)) * contraluz;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}
