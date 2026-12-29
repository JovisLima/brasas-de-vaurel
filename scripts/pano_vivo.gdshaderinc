// O balanço da barra dos trajes (pano_vivo.gd): cada vértice soma o desvio dos quatro pontos do pano em volta dele.
// CUSTOM0: coluna, linha (0 = preso no corpo), começo da grade na textura, colunas (negativo: a grade não dá a volta).
uniform sampler2D pano_desvios : filter_nearest, repeat_disable;

vec3 pano_ponto(int c, int l, int comeco, int n, bool volta) {
	c = volta ? c % n : clamp(c, 0, n - 1);
	return l <= 0 ? vec3(0.0) : texelFetch(pano_desvios, ivec2(c, comeco + l - 1), 0).xyz;
}

void pano_balanca(vec4 onde, inout vec3 ponto, inout vec3 normal) {
	if (onde.y <= 0.001) {
		return;
	}
	int n = int(abs(onde.w) + 0.5);
	int comeco = int(onde.z + 0.5);
	ivec2 q = ivec2(floor(onde.xy));
	vec2 f = onde.xy - vec2(q);
	f.x = f.x * f.x * (3.0 - 2.0 * f.x);
	bool volta = onde.w > 0.0;
	int linhas = comeco == 0 ? 4 : 5;
	int abaixo = min(q.y + 1, linhas);
	vec3 a = pano_ponto(q.x, q.y, comeco, n, volta);
	vec3 b = pano_ponto(q.x + 1, q.y, comeco, n, volta);
	vec3 c = pano_ponto(q.x, abaixo, comeco, n, volta);
	vec3 d = pano_ponto(q.x + 1, abaixo, comeco, n, volta);
	vec3 em_cima = mix(a, b, f.x);
	vec3 embaixo = mix(c, d, f.x);
	// a normal vira com o pano: o desvio cresce para baixo, uma fila a cada palmo
	vec3 cresce = (embaixo - em_cima) / 0.18;
	normal = normalize(normal + vec3(0.0, 1.0, 0.0) * dot(cresce, normal));
	ponto += mix(em_cima, embaixo, f.y);
}
