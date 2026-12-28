// Lodo grosso, pintado como o corpo da Mãe-Lodo: massa lisa e fosca, sombra fria nas dobras e claro onde ele estica; a brasa só
// abafa por dentro. Serve também às variantes (a cor vem de vfx_malhas._por_materia). Junte depois de comum.gdshaderinc.
uniform vec3 cor_a : source_color = vec3(0.1, 0.09, 0.11);    // fundo das dobras
uniform vec3 cor_b : source_color = vec3(0.4, 0.36, 0.32);    // massa
uniform vec3 cor_c : source_color = vec3(0.7, 0.66, 0.46);    // pincelada clara, onde ele estica
uniform vec3 cor_luz : source_color = vec3(1.0, 0.5, 0.16);   // brasa por dentro
uniform vec3 cor_miolo : source_color = vec3(1.0, 0.9, 0.7);
uniform float brilho = 1.0;

const float ABERTO = 4096.0;  // `volta` de quem não dá a volta

// Ruído de uma oitava só (0–1), em casas de 1 m: bolotas redondas. O das texturas tem grão, e grão em marrom vira madeira.
// Fecha em x a cada `volta` casas.
float liso(vec2 p, float volta) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	vec2 x = floor(mod(vec2(i.x, i.x + 1.0) + 0.5, floor(volta + 0.5)));  // inteiro à força: uma casa quebrada vira chuvisco na emenda
	vec2 y = mod(vec2(i.y, i.y + 1.0), 97.0) * 0.37;
	return mix(mix(acaso(x.x * 0.13 + y.x), acaso(x.y * 0.13 + y.x), u.x), mix(acaso(x.x * 0.13 + y.y), acaso(x.y * 0.13 + y.y), u.x), u.y);
}

// uv: m ao longo e m de altura (já com o escorrer somado) · volta: casas até a emenda, par (ou ABERTO)
// fino: 0 massa, 1 película · calor: 0–1. Devolve o relevo (0–1), para `dobra`.
float lodo(vec2 uv, float volta, float fino, float calor, out vec3 alb, out vec3 emi) {
	float relevo = liso(uv * vec2(0.5, 0.28), volta * 0.5) * 0.5 + liso(uv * vec2(1.0, 0.55) + vec2(0.0, 7.3), volta) * 0.33
			+ liso(uv * vec2(2.0, 1.2) + vec2(0.0, 3.1), volta * 2.0) * 0.17;
	alb = mix(cor_a, cor_b, smoothstep(0.28, 0.56, relevo));
	// pinceladas no sentido em que ele escorre, claras em cima dos gomos e escuras nas dobras, como no corpo dela; de beira
	// macia: marcada, a poça grande vira pano de camuflagem
	float pincel = liso(vec2(uv.x * 2.0 + relevo * 2.0, uv.y * 0.8 + relevo * 5.0 + 11.7), volta * 2.0);
	alb = mix(alb, cor_c, max(smoothstep(0.5, 0.95, pincel) * smoothstep(0.4, 0.62, relevo) * 0.42, fino * 0.35));
	alb = mix(alb, cor_a, smoothstep(0.42, 0.1, pincel) * smoothstep(0.62, 0.45, relevo) * 0.32);
	emi = cor_luz * smoothstep(0.52, 0.25, relevo) * calor * (1.0 - fino) * 0.7 * brilho;
	return relevo;
}

// Põe um relevo na normal sem precisar de tangentes (só com ruído liso: o de textura sai granulado). `altura`: m que ele sobe.
vec3 dobra(vec3 n, vec3 vertice, float relevo, float altura) {
	vec3 px = dFdx(vertice);
	vec3 py = dFdy(vertice);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 m = abs(det) * n - sign(det) * altura * (dFdx(relevo) * r1 + dFdy(relevo) * r2);
	float l = length(m);
	return l > 1e-12 ? m / l : n;  // num triângulo sem área na tela não há relevo a pôr (sem isto, um pixel sem valor)
}

// A mesma borda fria dos inimigos (inimigo_tripo.gdshader): solta o lodo do chão e o casa com o corpo de quem o joga.
vec3 borda_fria(vec3 n, vec3 olho) {
	return vec3(0.34, 0.42, 0.79) * pow(1.0 - clamp(dot(n, olho), 0.0, 1.0), 2.5) * 0.22;
}
