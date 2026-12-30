// Lençóis de poeira do vendaval num MultiMesh só (scripts/tempo.gd): folhas compridas, deitadas a meia altura, que o
// vento arrasta por cima do chão. O lugar de cada uma é preso ao mundo, como na chuva.gdshader. Nada roda na CPU.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: R riscos finos, G riscos largos, B nuvem
uniform vec3 centro = vec3(0.0);
uniform vec3 caixa = vec3(64.0, 3.0, 52.0);
uniform vec3 vento = vec3(12.0, 0.0, 9.0);
uniform vec3 cor : source_color = vec3(0.76, 0.6, 0.4);
// 0 a 1: o vendaval chega e vai embora aos poucos
uniform float forca = 1.0;
// quanto a poeira escorre por dentro da folha (a bruma da neblina quase não anda)
uniform float corre = 1.0;
varying float claro;
varying vec2 fase;

vec3 sorteio(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 37.719) + vec3(0.7, 2.3, 5.1)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	vec3 s = sorteio(float(INSTANCE_ID) * 0.137 + 1.0);
	vec3 s2 = sorteio(float(INSTANCE_ID) * 0.071 + 9.0);
	vec3 vel = vec3(vento.x, 0.0, vento.z) * mix(0.75, 1.2, s2.x);
	vec3 canto = centro - caixa * vec3(0.5, 0.0, 0.5);
	vec3 p = canto + mod(s * caixa + vel * TIME - canto, caixa);
	p.y = centro.y + 0.45 + s.y * caixa.y;
	vec2 beira = abs(p.xz - centro.xz) / (caixa.xz * 0.5);
	claro = (1.0 - smoothstep(0.7, 1.0, max(beira.x, beira.y))) * mix(0.55, 1.0, s2.z) * forca;
	vec3 eixo = normalize(vec3(vento.x, 0.0, vento.z));
	vec3 lado = vec3(-eixo.z, 0.0, eixo.x);
	float comprido = mix(16.0, 28.0, s2.y);
	p += eixo * VERTEX.y * comprido + lado * VERTEX.x * mix(4.5, 8.5, s2.z);
	// a folha ondula de leve ao longo do vento
	p.y += sin(VERTEX.y * 5.0 + TIME * 2.3 * corre + s.x * 40.0) * 0.25;
	fase = s.xz * 7.0;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	// a nuvem entorta os riscos (retos, pareciam arranhões no chão) e tudo corre mais depressa que a folha: a poeira
	// escorre por dentro dela
	float torce = texture(ruidos, vec2(UV.x * 0.4, UV.y * 0.7 + TIME * 0.07 * corre) + fase).b;
	vec2 uv = vec2(UV.x + (torce - 0.5) * 0.4, UV.y);
	float tufo = texture(ruidos, vec2(uv.x * 0.75, uv.y * 0.5 + TIME * 0.14 * corre) + fase.yx).b;
	float largos = texture(ruidos, vec2(uv.x * 0.4 + fase.x, uv.y * 0.3 + TIME * 0.16 * corre + fase.y)).g;
	float finos = texture(ruidos, vec2(uv.x * 0.5 + fase.y, uv.y * 0.4 + TIME * 0.27 * corre + fase.x)).r;
	float borda = smoothstep(0.0, 0.4, UV.x) * smoothstep(1.0, 0.6, UV.x) * smoothstep(0.0, 0.3, UV.y) * smoothstep(1.0, 0.5, UV.y);
	float cheio = tufo * 0.42 + largos * 0.36 + finos * 0.22;
	ALBEDO = cor * mix(0.86, 1.12, tufo);
	ALPHA = claro * borda * smoothstep(0.22, 0.86, cheio) * 0.72;
}
