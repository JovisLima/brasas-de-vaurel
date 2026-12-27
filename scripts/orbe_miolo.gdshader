// Símbolo facetado que gira dentro da orbe (malhas em scripts/orbe_malhas.gd). Fica em pé para quem olha: o eixo
// do giro se inclina para a câmera, que vê tudo de cima. Sem luz da cena: as facetas acendem aqui mesmo, então a
// orbe lê igual de dia e de noite.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform float raio = 0.3;       // metros por unidade da malha (a bolha tem raio 1)
uniform float giro = 1.7;
uniform float balanca = 0.0;    // 1 = coisa chata (peixe, couro): vai e volta em vez de girar, para nunca sumir de lado
uniform vec3 tinta : source_color = vec3(1.0);
uniform vec3 aresta : source_color = vec3(1.0);
instance uniform float fase = 0.0;

varying float pisca;

void vertex() {
	float t = TIME + fase * 40.0;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	pisca = 0.0;
	if (CUSTOM0.w > 0.5) {
		// cubinho solto: nasce encolhido junto do bloco, se afasta girando e some
		float k = fract(t * 0.32 + CUSTOM0.w);
		float g = t * 2.0 + CUSTOM0.w * 9.0;
		vec3 d = (v - CUSTOM0.xyz) * smoothstep(0.0, 0.2, k) * (1.0 - k);
		d.xz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * d.xz;
		v = CUSTOM0.xyz * (0.75 + 1.5 * k) + vec3(0.0, 0.35 * k, 0.0) + d;
		pisca = 0.5;
	} else if (CUSTOM0.w < -0.5) {
		// cubo do bloco: de vez em quando um deles acende e respira para fora
		pisca = smoothstep(0.72, 1.0, sin(t * 2.3 - CUSTOM0.w * 37.0));
		v += CUSTOM0.xyz * 0.16 * pisca;
	}
	float a = mix(t * giro, sin(t * 1.3) * 0.85, balanca);
	mat2 roda = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	v.xz = roda * v.xz;
	n.xz = roda * n.xz;
	float esc = length(MODEL_MATRIX[1].xyz) * raio;
	vec3 centro = MODEL_MATRIX[3].xyz + vec3(0.0, sin(t * 2.2) * 0.22 * esc, 0.0);
	vec3 lado = INV_VIEW_MATRIX[0].xyz;
	vec3 cima = normalize(mix(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[1].xyz, 0.85));
	vec3 frente = normalize(cross(lado, cima));
	vec3 m = centro + (lado * v.x + cima * v.y + frente * v.z) * esc;
	VERTEX = (VIEW_MATRIX * vec4(m, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(lado * n.x + cima * n.y + frente * n.z, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	n = n.z < 0.0 ? -n : n;
	float luz = dot(n, normalize(vec3(-0.45, 0.62, 0.64))) * 0.5 + 0.5;
	float brilho = pow(clamp(dot(reflect(vec3(0.45, -0.62, -0.64), n), vec3(0.0, 0.0, 1.0)), 0.0, 1.0), 14.0);
	float contra = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.5);
	vec3 base = COLOR.rgb * tinta;
	vec3 c = base * mix(0.12, 1.45, luz * luz);
	c += base * contra * 0.4;
	float acesa = smoothstep(0.17, 0.03, UV.x);
	c = mix(c, aresta, acesa * 0.7);
	c = mix(c, aresta * 1.35, clamp(brilho * 0.8 + pisca * 0.45, 0.0, 0.9));
	ALBEDO = c;
}
