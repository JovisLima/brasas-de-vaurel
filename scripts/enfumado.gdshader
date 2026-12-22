// Enfumado do Tripo: o modelo não tem esqueleto, então o movimento é feito aqui.
// A cauda de fumaça ondula, os braços balançam ao andar e golpeiam (golpe: -1 recolhe, +1 para a frente)
// e "brilho" faz o corpo piscar ao levar dano. Os olhos lilases ganham brilho próprio.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform vec4 tinta : source_color = vec4(1.0);
uniform float altura = 0.918;
uniform float ombro_x = 0.2;
uniform float ombro_y = 0.74;

// andar, golpe e fase (cada Enfumado tem a própria cópia do material)
uniform vec3 mov = vec3(0.0);
#define andar mov.x
#define golpe mov.y
#define fase mov.z
uniform float brilho = 0.0;

vec3 girar_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

void vertex() {
	vec3 v = VERTEX;
	float h = clamp(v.y / altura, 0.0, 1.0);
	float t = TIME + fase;
	// braços: tudo que está bem para o lado do tronco gira em volta do ombro
	float braco = smoothstep(0.13, 0.25, abs(v.x)) * smoothstep(0.0, 0.08, h);
	float lado = v.x < 0.0 ? -1.0 : 1.0;
	float ang = golpe * 1.25 + andar * sin(t * 5.0) * 0.32 * lado + sin(t * 1.7) * 0.05;
	vec3 piv = vec3(lado * ombro_x, ombro_y, 0.0);
	vec3 girado = girar_x(v - piv, -ang * braco) + piv;
	NORMAL = mix(NORMAL, girar_x(NORMAL, -ang), braco);
	v = girado;
	// fumaça de baixo: ondula mais quanto mais perto do chão
	float cauda = (1.0 - smoothstep(0.0, 0.6, h)) * (1.0 - braco);
	v.x += sin(t * 3.1 + v.y * 14.0) * 0.045 * cauda;
	v.z += cos(t * 2.6 + v.y * 11.0) * 0.045 * cauda - andar * 0.06 * cauda;
	// o tronco "respira" um pouco
	float tronco = smoothstep(0.45, 0.8, h) * (1.0 - braco);
	v.xz *= 1.0 + sin(t * 2.2 + v.y * 6.0) * 0.025 * tronco;
	VERTEX = v;
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb * tinta.rgb;
	NORMAL_MAP = texture(relevo, UV).rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	float luz = max(cor.r, max(cor.g, cor.b));
	float lilas = step(cor.r + 0.12, cor.b) * smoothstep(0.55, 0.8, luz);
	// as costas e a cauda são quase pretas na textura e viravam um buraco: piso de cor e luz de borda fria
	float beirada = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = max(pow(ALBEDO, vec3(0.8)), vec3(0.05, 0.045, 0.075));
	EMISSION = cor.rgb * lilas * 3.0 + vec3(0.3, 0.28, 0.45) * beirada * 0.35
		+ (cor.rgb * 1.1 + vec3(0.1) + vec3(1.0, 0.93, 0.85) * beirada * 0.9) * brilho;
}
