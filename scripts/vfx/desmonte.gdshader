// Construção que se parte em pedaços e desaba (scripts/desmonte.gd). A malha chega com o centro e o raio do pedaço de cada
// triângulo em CUSTOM0: aqui cada pedaço voa, gira, bate no chão e fica. Tudo sai do relógio `t`, sem física. O que está
// perto do chão quase não anda: sobra o toco da parede. Só visual.
shader_type spatial;
render_mode world_vertex_coords, cull_disabled, specular_disabled, diffuse_burley;

uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform vec4 cor : source_color = vec4(1.0);
uniform bool cor_vertice = false;
uniform vec3 uv_escala = vec3(1.0);
uniform vec3 uv_desloc = vec3(0.0);
uniform float corte_alfa = 0.0;
uniform float t = 0.0;            // segundos desde que o sino quebrou
uniform vec3 origem;              // de onde vem o empurrão
uniform vec4 brasa : source_color = vec4(1.0, 0.45, 0.12, 1.0);

instance uniform float atraso = 0.0;  // quando a onda chega aqui
instance uniform float chao = 0.0;    // y do chão
instance uniform float topo = 4.0;    // altura da peça (m)
instance uniform float forca = 1.0;
instance uniform float toco = 1.0;    // 0 = não sobra nada de pé

const float G = 15.0;

varying float quente;
varying float partido;
varying float miolo;

float acaso(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

vec3 gira(vec3 v, vec3 eixo, float a) {
	return v * cos(a) + cross(eixo, v) * sin(a) + eixo * dot(eixo, v) * (1.0 - cos(a));
}

void vertex() {
	vec3 c = (MODEL_MATRIX * vec4(CUSTOM0.xyz, 1.0)).xyz;
	float raio = abs(CUSTOM0.w);  // negativo: vértice do miolo de pedra
	vec3 k = floor(c * 64.0) / 64.0;
	float s1 = acaso(k);
	float s2 = acaso(k + 3.1);
	float s3 = acaso(k + 7.7);
	float alto = clamp((c.y - chao) / max(topo, 0.1), 0.0, 1.0);
	// a base cede, e o que está em cima dela vem logo depois
	float tt = max(t - atraso - 0.22 * alto - 0.16 * s1, 0.0);
	float fica = toco * step(alto, 0.12 + 0.2 * s2);
	vec3 fora = c - origem;
	fora.y = 0.0;
	fora = normalize(fora + vec3(0.001, 0.0, 0.0));
	vec3 rumo = normalize(fora + vec3(s2 - 0.5, 0.0, s3 - 0.5) * 1.3);
	vec3 v0 = (rumo * mix(1.2, 5.6, s3) * (0.35 + alto) + vec3(0.0, mix(0.2, 4.2, s1 * s1), 0.0)) * forca;
	float pousa = chao + raio * mix(0.25, 0.6, s2);
	float cai = max(c.y - pousa, 0.0);
	float t1 = (v0.y + sqrt(v0.y * v0.y + 2.0 * G * cai)) / G;
	float voo = min(tt, t1);
	vec3 anda = v0 * voo;
	anda.y -= 0.5 * G * voo * voo;
	// bate, dá um pulo pequeno e escorrega
	float depois = max(tt - t1, 0.0);
	float v1 = min(G * t1 - v0.y, 9.0) * 0.16;
	float pulo = min(depois, 2.0 * v1 / G);
	anda.y += v1 * pulo - 0.5 * G * pulo * pulo;
	anda.xz += v0.xz * 0.16 * (1.0 - exp(-5.0 * depois));
	anda *= 1.0 - fica;
	float giro = (mix(-5.0, 5.0, s1) + sign(s1 - 0.5) * 1.2) * (voo + 0.18 * (1.0 - exp(-6.0 * depois)));
	giro = mix(giro, (s1 - 0.5) * 0.22 * (1.0 - exp(-9.0 * tt)), fica);
	vec3 eixo = normalize(vec3(s2 - 0.5, (s1 - 0.5) * 0.4, s3 - 0.5) + vec3(0.01));
	miolo = step(CUSTOM0.w, 0.0);
	vec3 daqui = (VERTEX - c) * mix(1.0, step(0.0001, tt), miolo);
	VERTEX = c + anda + gira(daqui, eixo, giro);
	NORMAL = gira(NORMAL, eixo, giro);
	quente = exp(-tt * 2.2) * step(0.0001, tt) * mix(0.3, 1.0, s3);
	partido = smoothstep(0.0, 0.5, tt);
	UV = UV * uv_escala.xy + uv_desloc.xy;
}

void fragment() {
	vec4 a = texture(textura, UV) * cor;
	if (cor_vertice) {
		a *= COLOR;
	}
	if (corte_alfa > 0.0 && a.a < corte_alfa) {
		discard;
	}
	vec3 c = a.rgb;
	// o pó da queda assenta por cima
	c = mix(c, vec3(dot(c, vec3(0.34))) * vec3(1.02, 0.96, 0.88), partido * 0.38) * mix(1.0, 0.86, partido);
	bool dentro = !FRONT_FACING && miolo < 0.5;
	if (dentro) {
		c *= 0.5;
	} else if (miolo > 0.5) {
		// quebrado de pouco: a pedra por dentro é mais lisa e mais clara que a face pintada
		c = mix(c, vec3(dot(c, vec3(0.34))) + 0.05, 0.4);
	}
	ALBEDO = c;
	ROUGHNESS = 0.95;
	EMISSION = brasa.rgb * quente * (dentro ? 0.8 : mix(0.06, 0.22, miolo));
}
