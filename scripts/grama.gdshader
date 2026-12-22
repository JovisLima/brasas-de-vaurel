// Lâminas da grama 3D (grama.gd): verde-musgo fosco, pé escuro e ponta clara, vento em ondas e
// abre caminho em volta do jogador. A cor de cada tufo varia um pouco (COLOR.r/g da instância).
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
#include "res://scripts/clima.gdshaderinc"

// (auditoria 3, 20/12) pé mais perto da cor do chão pintado: o pé escuro fazia cada tufo virar um
// ponto escuro visto de cima
uniform vec3 pe : source_color = vec3(0.33, 0.41, 0.2);
uniform vec3 meio : source_color = vec3(0.4, 0.47, 0.24);
uniform vec3 ponta : source_color = vec3(0.6, 0.63, 0.35);
uniform vec3 jogador = vec3(0.0);
uniform float vento = 0.12;

varying float alto;
varying float tom;
// clima no pé do tufo: x = neve, y = queimado
varying vec2 clima_tufo;

void vertex() {
	alto = UV.y;
	tom = COLOR.r;
	vec3 mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t2 = alto * alto;
	clima_tufo = vec2(0.0);
	vec3 pe_mundo = MODEL_MATRIX[3].xyz;
	if (clima_ativo(pe_mundo)) {
		vec3 marcas = clima_marcas(pe_mundo);
		vec2 n = clima_ruido_v(pe_mundo);
		clima_tufo.x = clima_cobre_neve(pe_mundo, 1.0, marcas, n);
		clima_tufo.y = clima_estado.w * smoothstep(0.22, 0.5, marcas.r + (n.y - 0.5) * 0.45);
		// a neve deita a grama e o fogo a consome
		mundo.y -= (mundo.y - pe_mundo.y) * max(clima_tufo.x * 0.5, clima_tufo.y * 0.75);
	}
	// vento: ondas largas que andam pelo campo e um tremor fino
	float onda = sin(TIME * 1.6 + mundo.x * 0.35 + mundo.z * 0.22) * 0.6 + sin(TIME * 3.7 + mundo.x * 1.3) * 0.25;
	vec3 desloca = vec3(0.8, 0.0, 0.45) * onda * vento * t2;
	// o jogador abre a grama em volta dele
	vec3 d = mundo - jogador;
	float perto = 1.0 - smoothstep(0.3, 1.3, length(d.xz));
	desloca.xz += normalize(d.xz + vec2(0.001)) * perto * 0.35 * t2;
	desloca.y -= perto * 0.2 * t2;
	mundo += desloca;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mundo, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// a lâmina tem dois lados: sem isto o verso recebia a normal virada para baixo e ficava quase preto
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec3 c = mix(pe, meio, smoothstep(0.0, 0.45, alto));
	c = mix(c, ponta, smoothstep(0.55, 1.0, alto));
	c *= 0.88 + 0.24 * tom;
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(lum) * vec3(1.35, 1.12, 0.6), clima_estado.y * 0.75);
	c *= 1.0 - 0.2 * clima_estado.z;
	c = mix(c, vec3(0.035, 0.03, 0.028), clima_tufo.y * 0.9);
	c = mix(c, vec3(0.68, 0.73, 0.78), clima_tufo.x * smoothstep(0.1, 0.7, alto) * 0.9);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	// um pouco de luz atravessando a lâmina
	BACKLIGHT = c * 0.35;
	AO = mix(0.7, 1.0, alto);
	AO_LIGHT_AFFECT = 0.6;
}
