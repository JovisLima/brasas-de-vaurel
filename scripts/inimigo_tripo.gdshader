// Inimigos do Tripo sem esqueleto (Rastejante, Vulto, Asa-Fuligem, Bruto, Bruto Brasa-Negra,
// Pavio, Guardião da Fenda). O movimento é feito aqui, deformando os vértices por região do modelo:
//   modo 0 = bípede: pernas balançam a partir do quadril, braços a partir do ombro;
//   modo 1 = seis patas: duas trincas de patas se alternam (uma no chão, outra no ar);
//   modo 2 = alado: asas batem (giram em volta do eixo da frente), patinhas balançam;
//   modo 3 = fumaça: sem pernas, a base ondula e os braços balançam (igual ao Enfumado).
// "eixo_braco" 0 = braço vai para a frente e para trás; 1 = abre para o lado (asas).
// O arquivo olha para +Z, com os pés em y = 0 e tamanho 1 na maior medida.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D textura : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D relevo : hint_normal, filter_linear_mipmap, repeat_disable;
uniform int modo = 0;
// braços/asas: peso pela distância do meio (x0..x1) e só acima de braco_y
uniform float braco_x0 = 0.18;
uniform float braco_x1 = 0.24;
uniform float braco_y = 0.2;
uniform vec2 ombro = vec2(0.28, 0.6);
uniform int eixo_braco = 0;
uniform float balanco_braco = 0.35;
// pernas (bípede): abaixo do quadril, cada lado gira em volta dele
uniform float quadril = 0.25;
uniform float passo = 0.45;
// seis patas: patas ficam abaixo de pata_y e fora da elipse do casco
uniform float pata_y = 0.2;
uniform vec2 casco = vec2(0.36, 0.3);
// fumaça: altura até onde a base ondula
uniform float cauda_y = 0.35;
uniform float ritmo = 5.0;
// cor do brilho dos olhos/veios: 0 = lilás, 1 = brasa
uniform int olhos = 0;
uniform float forca_olhos = 2.5;

instance uniform float golpe = 0.0;
instance uniform float andar = 0.0;
instance uniform float fase = 0.0;
instance uniform float brilho = 0.0;
instance uniform float preparo = 0.0;

vec3 girar_x(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
}

vec3 girar_z(vec3 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec3(p.x * c - p.y * s, p.x * s + p.y * c, p.z);
}

void vertex() {
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float t = TIME + fase;
	float lado = v.x < 0.0 ? -1.0 : 1.0;
	float ax = abs(v.x);

	if (modo == 1) {
		// seis patas: frente/meio/trás pelo ângulo em volta do centro; trincas alternadas
		float fora = length(v.xz / casco);
		float pata = smoothstep(pata_y, pata_y * 0.45, v.y) * smoothstep(0.85, 1.05, fora);
		float ang = atan(v.z, ax);
		float fila = ang > 0.35 ? 0.0 : (ang < -0.35 ? 2.0 : 1.0);
		float grupo = mod(fila + (lado > 0.0 ? 1.0 : 0.0), 2.0);
		float ph = t * ritmo * 1.6 + grupo * PI;
		float ponta = pata * smoothstep(pata_y, 0.0, v.y);
		v.z += cos(ph) * passo * 0.09 * ponta * andar;
		v.y += max(sin(ph), 0.0) * passo * 0.07 * ponta * andar;
		// parado: as patas tamborilam de leve
		v.y += max(sin(t * 3.0 + fila * 2.0 + lado), 0.0) * 0.012 * ponta * (1.0 - andar);
		// golpe: as patas da frente sobem e cravam
		float frente = pata * step(0.35, ang);
		v.y += max(-golpe, 0.0) * 0.12 * frente;
		v.z += golpe * 0.08 * frente;
	} else {
		// braços ou asas
		float braco = smoothstep(braco_x0, braco_x1, ax) * smoothstep(braco_y - 0.04, braco_y + 0.04, v.y);
		vec3 piv = vec3(lado * ombro.x, ombro.y, 0.0);
		if (eixo_braco == 0) {
			float a = golpe * 1.2 + andar * sin(t * ritmo) * balanco_braco * lado + sin(t * 1.7) * 0.04;
			v = mix(v, girar_x(v - piv, -a) + piv, braco);
			n = mix(n, girar_x(n, -a), braco);
		} else {
			// asa: bate para cima e para baixo; "golpe" abre as asas
			float bater = modo == 2 ? sin(t * ritmo * 2.4) * balanco_braco : (sin(t * 1.4) * 0.06 + andar * sin(t * ritmo) * balanco_braco);
			float a = (bater + golpe * 0.7) * lado;
			v = mix(v, girar_z(v - piv, a) + piv, braco);
			n = mix(n, girar_z(n, a), braco);
		}
		if (modo == 0 || modo == 2) {
			// pernas: cada lado gira em volta do quadril, o pé vai mais longe que a coxa
			float perna = smoothstep(quadril, quadril - 0.08, v.y) * (1.0 - braco) * smoothstep(0.005, 0.03, ax);
			float a = andar * sin(t * ritmo) * passo * lado;
			if (modo == 2) {
				a = sin(t * 3.0) * 0.18 * lado;  // voando, as patinhas só balançam
			}
			vec3 q = vec3(0.0, quadril, 0.0);
			v = mix(v, girar_x(v - q, a) + q, perna);
			// o pé que vai para a frente sobe um pouco
			v.y += max(sin(t * ritmo) * lado, 0.0) * 0.04 * andar * perna * float(modo == 0);
		} else if (modo == 3) {
			// fumaça de baixo: ondula mais quanto mais perto do chão
			float cauda = (1.0 - smoothstep(0.0, cauda_y, v.y)) * (1.0 - braco);
			v.x += sin(t * 3.1 + v.y * 14.0) * 0.04 * cauda;
			v.z += cos(t * 2.6 + v.y * 11.0) * 0.04 * cauda - andar * 0.06 * cauda;
			float tronco = smoothstep(cauda_y, cauda_y + 0.3, v.y) * (1.0 - braco);
			v.xz *= 1.0 + sin(t * 2.2 + v.y * 6.0) * 0.02 * tronco;
		}
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	vec4 cor = texture(textura, UV);
	ALBEDO = cor.rgb;
	NORMAL_MAP = texture(relevo, UV).rgb;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	float luz = max(cor.r, max(cor.g, cor.b));
	float acesa;
	if (olhos == 0) {
		acesa = step(cor.r + 0.12, cor.b) * smoothstep(0.55, 0.8, luz);
	} else {
		// brasa: laranja forte (muito vermelho, pouco azul)
		acesa = smoothstep(0.25, 0.45, cor.r - cor.b) * smoothstep(0.5, 0.8, luz);
	}
	EMISSION = cor.rgb * acesa * forca_olhos + vec3(brilho) + vec3(1.0, 0.3, 0.08) * preparo;
}
