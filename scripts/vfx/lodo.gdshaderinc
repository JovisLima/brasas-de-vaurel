// Lodo grosso: fosco, escorrido de cima para baixo, mais claro onde a película é fina, com brasa morrendo nas dobras.
// Serve também às variantes (a cor vem de vfx_malhas._por_materia). Junte depois de comum.gdshaderinc.
uniform vec3 cor_a : source_color = vec3(0.1, 0.07, 0.04);    // fundo das dobras
uniform vec3 cor_b : source_color = vec3(0.42, 0.33, 0.2);    // crista
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);   // brasa por dentro
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform float brilho = 1.0;

// uv: m ao longo e m de altura (já com o escorrer somado); numa volta fechada, x inteiro de 1/0,12 m para não ter emenda ·
// fino: 0 massa, 1 película · calor: 0–1. Devolve o relevo (0–1), para `dobra`.
float lodo(vec2 uv, float fino, float calor, out vec3 alb, out vec3 emi) {
	// manchas largas e macias; riscos demais fazem casca de árvore
	float mancha = texture(ruidos, uv * vec2(0.12, 0.07)).b;
	float grumo = texture(ruidos, uv * vec2(0.36, 0.3) + 0.37).b;
	float escorre = texture(ruidos, vec2(uv.x * 0.12, uv.y * 0.02) + 0.61).g;
	float tom = 0.42 + 0.42 * (mancha - 0.5) + 0.2 * (grumo - 0.5) + 0.16 * (escorre - 0.5);
	alb = mix(cor_a, cor_b, clamp(tom, 0.0, 1.0));
	alb = mix(alb, cor_b * 1.5, fino * fino * 0.75);
	// brasa abafada: clareia as manchas por dentro, sem risco aceso
	emi = cor_luz * smoothstep(0.45, 1.0, mancha) * calor * (1.0 - fino) * 0.45 * brilho;
	return mancha * 0.5 + grumo * 0.5;
}

// Põe o relevo da textura na normal sem precisar de tangentes. `altura`: m que o relevo inteiro sobe.
vec3 dobra(vec3 n, vec3 vertice, float relevo, float altura) {
	vec3 px = dFdx(vertice);
	vec3 py = dFdy(vertice);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	return normalize(abs(det) * n - sign(det) * altura * (dFdx(relevo) * r1 + dFdy(relevo) * r2));
}
