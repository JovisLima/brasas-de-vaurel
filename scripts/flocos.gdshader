// Neve e cinza que caem, num MultiMesh só (scripts/tempo.gd), no mesmo jeito da chuva.gdshader: o lugar de cada floco é preso
// ao mundo e dá a volta na caixa em volta de `centro`; nada roda na CPU. A neve é um tufo macio de beira irregular que
// recebe a luz da cena; a cinza é uma lasca escura que gira, e algumas ainda trazem brasa na beira.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, diffuse_lambert_wrap, specular_disabled, skip_vertex_transform;

uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;  // vfx_ruidos: B nuvem
uniform vec3 centro = vec3(0.0);
uniform vec3 caixa = vec3(46.0, 15.0, 38.0);
uniform vec3 vento = vec3(2.6, -2.4, 1.1);   // m/s
uniform float balanca = 0.55;                // m
uniform vec2 tamanho = vec2(0.09, 0.2);      // m
uniform vec3 cor : source_color = vec3(0.93, 0.96, 1.0);
uniform vec3 brasa : source_color = vec3(1.0, 0.36, 0.06);
uniform float cinza = 0.0;                   // 0 neve, 1 cinza
uniform float forca = 1.0;
varying vec4 v_i;  // sorteios e alfa
varying float v_quente;

vec3 sorteio(float n) {
	return fract(sin(vec3(n * 12.9898, n * 78.233, n * 37.719) + vec3(0.7, 2.3, 5.1)) * vec3(43758.5453, 22578.1459, 19642.3490));
}

void vertex() {
	vec3 s = sorteio(float(INSTANCE_ID) * 0.137 + 1.0);
	vec3 s2 = sorteio(float(INSTANCE_ID) * 0.071 + 9.0);
	vec3 vel = vento * mix(vec3(0.6, 0.7, 0.6), vec3(1.35, 1.25, 1.35), s2);
	vec3 canto = centro - caixa * 0.5;
	vec3 p = canto + mod(s * caixa + vel * TIME - canto, caixa);
	float f = TIME * mix(0.9, 2.1, s2.y) + s.x * 40.0;
	p += vec3(sin(f), 0.25 * sin(f * 1.7), cos(f * 0.83)) * balanca * mix(0.4, 1.0, s2.z);
	float dist = length(CAMERA_POSITION_WORLD - p);
	float tam = mix(tamanho.x, tamanho.y, s2.x * s2.x);
	float a = TIME * mix(-1.8, 1.8, s.z) + s.y * 6.28;
	vec2 q = VERTEX.xy;
	// a cinza vira de lado enquanto cai: ora folha, ora risco
	q.x *= mix(1.0, 0.25 + 0.75 * abs(sin(f * 1.3)), cinza);
	q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
	float claro = mix(0.6, 1.0, s2.z) * smoothstep(3.0, 7.0, dist) * step(s.x, forca);
	vec2 beira = abs(p.xz - centro.xz) / (caixa.xz * 0.5);
	claro *= 1.0 - smoothstep(0.75, 1.0, max(beira.x, beira.y));
	v_i = vec4(s.x, s.y, s2.z, claro);
	v_quente = cinza * step(0.86, s2.y) * (0.55 + 0.45 * sin(TIME * 7.0 + s.y * 30.0));
	vec4 v = VIEW_MATRIX * vec4(p, 1.0);
	VERTEX = v.xyz + vec3(q * tam, 0.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 0.8, 0.0, 0.0)).xyz + vec3(q.x, q.y, 0.6));
}

void fragment() {
	vec2 d = UV * 2.0 - 1.0;
	float n = texture(ruidos, d * 0.17 + v_i.xy * 5.0).b;
	float r = length(d * mix(vec2(1.0), vec2(1.0, 1.45), cinza));
	float neve = 1.0 - smoothstep(0.25, 0.95, r + (n - 0.5) * 0.9);
	float lasca = 1.0 - smoothstep(0.52, 0.62, r + (n - 0.5) * 1.1);
	float tem = mix(neve, lasca, cinza);
	float beira = lasca * smoothstep(0.28, 0.6, r + (n - 0.5) * 1.1);
	ALBEDO = cor * mix(0.82, 1.1, n);
	EMISSION = cor * 0.1 * (1.0 - cinza) + brasa * v_quente * (0.25 + 1.6 * beira);
	ALPHA = clamp(tem * v_i.w * mix(0.85, 0.95, cinza), 0.0, 1.0);
}
